# Constat de simulation de l'étape (S) de B79 : lecture (#667, #650)

> *Rédigé par l'agent actuary-approfondi (IA), le 02/01/2027.* Relevé lu : `2027-01-02-tests-attendus-faibles-constat-releve.md` (« le relevé »). Règle appliquée : en-tête des quatre scripts et spécification du 01/01/2027, § 8 et 19, non retouchés. Aucune relance.

**Statuts.** **[S]** constat de simulation, lu dans le relevé ; **[C]** recalcul de ce jour sur les sorties du passage, fait après coup ; **[E]** résultat exact ; **[M]** constat de mesure. Un ± est une erreur de Monte-Carlo (EMC), un écart type, due au nombre de jeux.

## 0. Conclusions

1. **Le passage est valable, et tous les critères sont tenus.** Aucun arrêt, aucun « ECART », aucun « ECART ADMIS », aucune valeur « A CONSIGNER ».
2. **Seul le X² a changé dans le constat de portefeuilles** : les 21 autres lignes sont identiques au relevé du 31/12/2026.
3. **#667** : formés sur des âges regroupés, X² et G² rejettent une table juste dans 4,13 à 5,40 % des cas. Sur les mêmes jeux, le X² par cellule en rejette jusqu'à 60,73 %.
4. **#650** : la loi retenue des suites rejette une table juste dans 1,14 à 2,95 % des cas. Aucune p des signes n'est rendue.
5. **Les chiffres du § 3 peuvent entrer dans la documentation.** Ceux de la spécification et de ses annotations n'y entrent pas.
6. **« Au plus 6 % » n'est pas « au plus 5 % »** : la documentation dit « proche de 5 % dans les cas simulés », jamais « garanti ».

## 1. Verdict par critère

**Validité du passage : tenue.** Les 48 journaux portent le même commit, `4b635884`, et « fichiers modifiés ou non suivis : 0 ». Le relevé est égal aux journaux, hors chemins et lignes d'avancement. J'ai recalculé les taux des 47 cas écrits par lots à partir des fichiers : ils redonnent ceux du relevé, à l'arrondi du dernier chiffre près, avec l'effectif prévu et une seule version du script par cas [C]. Le quarante-huitième journal, `niveau_tests_suivi`, n'écrit pas de lots ; il est lu tel quel.

### 1.1 Niveau de X² et de G² regroupés (règle 2) : tenu, 32 sur 32

Rejets d'une table juste au seuil de 5 %, en % [S].

| Cas | Jeux | X² regroupé | G² regroupé | Au plus | Verdict |
|---|---|---|---|---|---|
| `taille_ordinaire_150` | 20 000 | 5,15 ± 0,16 | 5,20 ± 0,16 | 6,00 | tenu |
| `taille_ordinaire_500` | 10 000 | 5,23 ± 0,22 | 4,99 ± 0,22 | 6,00 | tenu |
| `taille_ordinaire_1000` | 6 000 | 4,95 ± 0,28 | 4,95 ± 0,28 | 6,61 | tenu |
| `taille_ordinaire_5000` | 3 000 | 4,60 ± 0,38 | 4,47 ± 0,38 | 6,87 | tenu |
| `taille_rentiers_150` | 20 000 | 5,33 ± 0,16 | 4,92 ± 0,15 | 6,00 | tenu |
| `taille_rentiers_500` | 10 000 | 4,88 ± 0,22 | 4,92 ± 0,22 | 6,00 | tenu |
| `taille_rentiers_1000` | 6 000 | 5,40 ± 0,29 | 5,22 ± 0,29 | 6,61 | tenu |
| `taille_rentiers_5000` | 3 000 | 4,53 ± 0,38 | 4,13 ± 0,36 | 6,87 | tenu |
| `fine_ordinaire_2_ind` | 10 000 | 4,69 ± 0,21 | 4,59 ± 0,21 | 6,00 | tenu |
| `fine_ordinaire_2_pos` | 10 000 | 5,06 ± 0,22 | 4,93 ± 0,22 | 6,00 | tenu |
| `fine_rentiers_2_ind` | 10 000 | 5,30 ± 0,22 | 5,32 ± 0,22 | 6,00 | tenu |
| `fine_rentiers_2_pos` | 10 000 | 5,20 ± 0,22 | 5,11 ± 0,22 | 6,00 | tenu |
| `fine_ordinaire_6_ind` | 10 000 | 5,08 ± 0,22 | 5,30 ± 0,22 | 6,00 | tenu |
| `fine_ordinaire_6_pos` | 10 000 | 4,84 ± 0,21 | 4,69 ± 0,21 | 6,00 | tenu |
| `fine_rentiers_6_ind` | 10 000 | 5,21 ± 0,22 | 5,31 ± 0,22 | 6,00 | tenu |
| `fine_rentiers_6_pos` | 10 000 | 4,86 ± 0,22 | 4,91 ± 0,22 | 6,00 | tenu |

- X² : de 4,53 à 5,40 %. G² : de 4,13 à 5,32 %.
- Chaque mesure augmentée de deux EMC reste sous 6 % ; la plus haute est 5,98 %, X² de `taille_rentiers_1000` [C]. Cela vaut cas par cas, non pour les 32 réunis.
- Sous `positionnee` à six segments, 590 jeux (ordinaire) et 690 (rentiers) ont été remplacés, un segment n'ayant aucun décès. Le niveau vaut donc pour les portefeuilles que le moteur accepte.

### 1.2 Puissance (règle 3 ; M1339) : tenu, 2 sur 2

Écarts alternés, cumul par âge, 5 000 jeux [S].

| Portefeuille | X² par cellule | X² regroupé | Écart apparié | Au moins | Verdict |
|---|---|---|---|---|---|
| ordinaire | 38,28 % | 53,36 % | +15,08 ± 0,73 points | −2 | tenu |
| rentiers | 54,12 % | 54,16 % | +0,04 ± 0,65 point | −2 | tenu |

Chez les rentiers, l'écart est nul à l'EMC près. Le risque de manquement fortuit, annoncé à 5 % environ, ne s'est pas réalisé.

### 1.3 Constat de portefeuilles (règle 4) : tenu

- **Les 21 lignes sans X²** : identiques, chiffre pour chiffre, au relevé du 31/12/2026 (mesure, valeur attendue, EMC, erreur de la référence, bande, lecture). Je les ai comparées entre les deux relevés, et non à la constante du script. Les lignes « descriptif » sont identiques aussi.
- **Les 5 lignes du X²**, 20 000 jeux par cas [S] :

| Cas | 31/12/2026 | Mesure | Attendue | Écart, en points | Bande | Lecture |
|---|---|---|---|---|---|---|
| `vraie` | 6,36 % | 4,86 % | 4,66 % | +0,20 | 0,63 | conforme |
| `sexe` | 7,22 % | 5,11 % | 5,12 % | −0,01 | 0,66 | conforme |
| `facteur` | 11,31 % | 14,81 % | 14,61 % | +0,20 | 1,06 | conforme |
| `disjointe` | 7,45 % | 7,95 % | 7,90 % | +0,05 | 0,81 | conforme |
| `chevauchement` | 6,21 % | 3,79 % | 3,96 % | −0,17 | 0,59 | conforme |

- **Nominal de 5 %, tolérance de 6 %, sous `vraie` et `sexe`** : tenu (4,86 ± 0,15 et 5,11 ± 0,16 %).
- L'`ECART ADMIS` du 31/12/2026 a disparu avec l'ancienne statistique. Les cinq écarts ne sont plus dispersés : khi-deux de 2,1 pour 5 degrés de liberté [C]. La réserve du 31/12/2026 tombe.

### 1.4 Niveau des trois tests, exposition fixe : tenu, 6 sur 6

Au plus 6,03 % ; 4 000 jeux [S].

| Cas | X² | Signes | Suites |
|---|---|---|---|
| `infimes` | 5,65 ± 0,37 % | 4,55 ± 0,33 % | 3,33 ± 0,28 % |
| `unique` | 5,15 ± 0,35 % | 3,50 ± 0,29 % | 3,17 ± 0,28 % |

Signes et suites : identiques au premier passage, contrôle du script. À exposition fixe, le niveau du X² est d'au plus 5 % [E] ; les 5,65 % sont donc une fluctuation, d'environ deux EMC.

### 1.5 Suites et signes après ajustement (#650 ; § 19) : tenu, 10 sur 10

Table juste, 10 000 jeux, p exacte de la loi retenue, au plus 5,44 % [S].

| Cas | Suites, p exacte, % | p asymptotique, %, sans critère | Verdict |
|---|---|---|---|
| `niveau_glm_sans` | 2,40 ± 0,15 | 2,50 | tenu |
| `niveau_glm_avec` | 2,03 ± 0,14 | 3,30 | tenu |
| `niveau_glm_rentiers` | 2,13 ± 0,14 | 2,91 | tenu |
| `niveau_brass_sans` | 2,95 ± 0,17 | 3,11 | tenu |
| `niveau_brass_avec` | 2,19 ± 0,15 | 3,89 | tenu |
| `niveau_brass_rentiers` | 2,57 ± 0,16 | 3,72 | tenu |
| `niveau_poisson_sans` | 1,99 ± 0,14 | 2,12 | tenu |
| `niveau_poisson_avec` | 1,49 ± 0,12 | 2,59 | tenu |
| `niveau_poisson_rentiers` | 1,82 ± 0,13 | 2,69 | tenu |
| `niveau_laml_avec` | 1,14 ± 0,11 | 2,22 | tenu |

Aucune p des signes n'est rendue, dans aucun des 144 000 jeux du script. Aucun ajustement n'a dû être remplacé.

### 1.6 Concordance avec la spécification (règle 5) : 145 sur 145

- Aucun écart n'atteint trois erreurs types. Rien à consigner.
- Cinq dépassent deux erreurs types, pour six ou sept attendus par le hasard [C]. Les deux plus forts : Wilcoxon, `taille_ordinaire_150`, 5,16 contre 4,4 % ; X² regroupé, `taille_rentiers_150`, 5,33 contre 4,6 %. Le passage y est plus haut que la spécification : c'est lui qui se cite.

## 2. Ce que l'on peut conclure, et ce que l'on ne peut pas

**On peut conclure** [S]
- Dans les cas simulés, le regroupement ramène X² et G² près de 5 %. Réunis, les 16 cas donnent 5,08 ± 0,06 % pour X² et 5,00 ± 0,06 % pour G² [C].
- Le X² regroupé voit les écarts alternés au moins aussi bien que le X² par cellule, à deux points près. Sur le portefeuille ordinaire, il voit mieux les quatre écarts essayés : de +4,76 à +15,08 points, sur les mêmes jeux.
- Après ajustement, la loi d'avant #650 rejette une table juste dans 58,60 à 65,33 % des cas (suites) et 99,97 à 100 % (signes) avec 30 cellules infimes sur 70. La loi retenue des suites reste sous 3 %.
- Sans cellule infime, la loi retenue des suites ne perd pas de puissance : 0,30 point d'écart au plus avec la loi d'avant.
- L'outil complet, par `suivre_experience()`, rend les taux que prévoit un calcul du X² refait sans lui.

**On ne peut pas conclure**
- **Que le niveau est d'au plus 5 % sous le modèle de survie.** Un petit excès reste possible, surtout chez les rentiers : 5,15 ± 0,08 % sur leurs huit cas réunis [C]. L'énoncé exact ne vaut qu'à exposition fixe.
- **Que le seuil de 10 est le meilleur.** Le passage n'a mesuré que lui. Le choix repose sur la spécification, § 3.
- **Que ces taux se transposent.** Une loi de mortalité, deux portefeuilles, deux ans de suivi, six segments au plus, un contrat par tête, aucun délai de déclaration. Ni montants, ni agrégats sans année.
- **Que les grands portefeuilles sont aussi bien établis** : 3 000 jeux seulement à 5 000 décès, EMC de 0,38 point.
- **Que Wilcoxon tient son niveau** : 3,93 à 6,38 % sur le cumul, mais jusqu'à 20,58 % sur des cellules fines de rentiers. Sa limite écrite reste nécessaire.
- **Que les signes ne sont pas touchés** : 6,02 et 7,02 % chez les rentiers à six segments. Les suites, elles, ne dépassent 5 % dans aucun cas.
- **Qu'une p des suites qui ne signale rien valide la forme de l'ajustement** : 13,23 à 37,33 % de rejets seulement sur des écarts alternés de 20 %, et 1,82 et 2,10 % sur une pente ou un niveau, que l'ajustement absorbe.

**Portée de la confirmation.** Les deux scripts nouveaux emploient d'autres graines que la spécification : leur accord avec elle est une confirmation indépendante. Le constat de portefeuilles et le niveau des trois tests rejouent les graines du 31/12/2026 : l'identité des lignes sans X² prouve que rien d'autre n'a changé, elle ne confirme pas leurs valeurs une seconde fois.

**Code mesuré.** Le passage porte sur `4b635884`. #663 a modifié `R/validation.R` depuis. Sur 200 portefeuilles d'essai (`vraie` et `sexe`, 100 chacun), les deux versions du code impriment les mêmes mesures [M, machine de session, `eeea91c7`]. À refaire si la suite de #663 touche encore le calcul.

## 3. Pour `docwriter`, étape (4)

**Règles communes**
- Statut : « constat de simulation ». EMC citée. Mention d'exception : « exception à E3.4, décisions M1318 et M1338 du mainteneur ». Source : le relevé du 02/01/2027, commit `4b635884`.
- Les tableaux gardent les deux décimales du relevé, sauf `tab:puissance-suivi`, en points entiers comme aujourd'hui. Dans une phrase, une décimale suffit.
- Ne reprendre **aucun taux** des § 2 à 6, 16 à 18 de la spécification. En particulier, « 5 987 jeux sur 6 000 » (§ 17) n'est pas dans le relevé : écrire sans chiffre que, sous `smr`, un petit portefeuille n'a souvent ni p de X² ni p de G².
- Les valeurs [C] du présent avis ne vont pas dans la documentation.

### 3.1 `tab:constat-suivi` et sa section (`sec:suivi-constats`)

**Cinq lignes à remplacer** ; les 21 autres ne bougent pas :

```
% cas vraie
rejets du $X^2$ & 4,86 & 4,66 & 0,15 & 0,63 & conforme \\
% cas sexe
rejets du $X^2$ & 5,11 & 5,12 & 0,16 & 0,66 & conforme \\
% cas facteur
rejets du $X^2$ & 14,81 & 14,61 & 0,25 & 1,06 & conforme \\
% cas disjointe
rejets du $X^2$ & 7,95 & 7,90 & 0,19 & 0,81 & conforme \\
% cas chevauchement
rejets du $X^2$ & 3,79 & 3,96 & 0,14 & 0,59 & conforme \\
```

**Passages à changer**

| Passage | Devient |
|---|---|
| « 25 sont conformes et une est un écart admis » | « toutes sont conformes » |
| « … la probabilité qu'une au moins des 26 comparaisons sorte de sa bande serait d'au plus 7,0 % » | les 21 lignes sans X² rejouent les tirages du premier passage ; pour les cinq du X², au plus 1,4 % (inégalité de Boole, approximation normale) |
| « Ce qui était connu avant le passage » | second passage, mêmes portefeuilles et mêmes graines que le 31/12/2026 ; seul le X² change, formé sur des âges regroupés ; ses valeurs attendues ont été refaites avant le passage ; sous une table vraie, il est jugé à 6 % |
| « Exécution » | passage du 02/01/2027, commit `4b635884`, même plage de graines, relevé du 02/01/2027 ; citer le premier passage (`a431a9d`) comme source des 21 lignes, retrouvées identiques |
| « Table vraie », dernière phrase (« Le X² le dépasse… ») | « Le X² en est proche : 4,9 % et, avec une table par sexe, 5,1 %. » |
| « Table estimée, périodes disjointes » : « les signes dépassent aussi le seuil » | « les signes (7,6 %) et le X² (8,0 %) dépassent aussi le seuil » |
| « seuls les signes et les suites, sous une table vraie, sont en outre jugés sur le seuil de 5 % » | ajouter : « le X² l'est à 6 % » |
| « Limites du constat » : « Le X², en particulier, rejette bien plus souvent une table juste sur des rentiers » | retirer la phrase ; renvoyer à `tab:khi2-niveau-suivi` pour un autre portefeuille |
| « Limites du constat » : « Entre le commit mesuré et la version décrite ici… » | refaire à partir de `4b635884`, sur l'état final de `R/validation.R` ; revoir aussi la phrase sur la table de génération (#663) |

**À retirer** : tout le paragraphe « L'écart admis », avec les 10 100 portefeuilles, les 602 rejets, et la réserve sur la dispersion des cinq écarts.

### 3.2 `tab:khi2-niveau-suivi` et son texte (`sec:suivi-khi2-niveau`)

Colonnes : portefeuille ; décès attendus ; jeux ; X² par cellule (non rendu) ; X² regroupé (rendu) ; signes ; suites. La colonne « X², témoin » disparaît. EMC : au plus 0,57 point.

```
ordinaire & 153 & 20\,000 & 6,26~\% & 5,15~\% & 3,65~\% & 3,45~\% \\
ordinaire & 511 & 10\,000 & 5,47~\% & 5,23~\% & 3,20~\% & 3,61~\% \\
ordinaire & 1\,022 & 6\,000 & 5,85~\% & 4,95~\% & 3,92~\% & 3,53~\% \\
ordinaire & 5\,107 & 3\,000 & 4,40~\% & 4,60~\% & 3,13~\% & 3,60~\% \\
rentiers & 147 & 20\,000 & 15,04~\% & 5,33~\% & 3,84~\% & 3,27~\% \\
rentiers & 501 & 10\,000 & 13,18~\% & 4,88~\% & 3,76~\% & 3,45~\% \\
rentiers & 1\,001 & 6\,000 & 13,30~\% & 5,40~\% & 3,78~\% & 3,47~\% \\
rentiers & 5\,006 & 3\,000 & 11,07~\% & 4,53~\% & 3,70~\% & 3,90~\% \\
```

- **Légende** : « hors du moteur » devient « portefeuilles simulés par le script ; statistiques, regroupement et p calculés par les fonctions du moteur ; 499 réplications ».
- **« Par l'outil lui-même… »** : 6,4 et 7,2 % deviennent **4,9 %** et **5,1 %** (EMC 0,2 point).
- **Titre du premier paragraphe** : « Le X² rejette trop souvent une table juste… » devient « Formé sur les cellules, le X² rejetterait trop souvent… ». Le calcul pour une cellule d'une seule tête reste : c'est la raison du regroupement.
- **À ajouter** : la règle de regroupement (10 décès attendus au moins par groupe, de l'âge le plus élevé au plus bas, par séquence), et ce qu'elle garantit : niveau exact à exposition fixe, car les groupes ne dépendent que des attendus ; proche de 5 % sous le modèle de survie, par constat de simulation. Le seuil est une convention du projet, sans source.
- **À retirer** : les phrases sur le témoin ; « L'excès dépend du portefeuille : ces valeurs ne se transposent pas », à remplacer par « Ces valeurs valent pour ces portefeuilles » ; la « Conséquence » (« Si un seul âge, à très faible attendu, fait l'essentiel de la statistique… »), car un groupe a au moins 10 décès attendus, sauf si toute la table en a moins.

### 3.3 « Niveau réel de X² » (`sec:validation-monte-carlo`)

Tableau nouveau : rejets d'une table juste au seuil de 5 %, en % ; cellules croisant l'âge, deux années et 2 ou 6 segments ; environ 150 décès attendus ; 10 000 jeux ; 499 réplications ; EMC d'au plus 0,50 point. Colonnes : relation ; portefeuille ; segments ; cellules ; X² par cellule ; X² regroupé ; G² par cellule ; G² regroupé ; Wilcoxon ; signes ; suites.

```
\code{independante} & ordinaire & 2 & 207 & 8,30 & 4,69 & 6,10 & 4,59 & 5,13 & 4,25 & 4,19 \\
\code{independante} & ordinaire & 6 & 590 & 16,96 & 5,08 & 11,33 & 5,30 & 5,43 & 4,45 & 4,26 \\
\code{independante} & rentiers & 2 & 171 & 30,50 & 5,30 & 12,66 & 5,32 & 7,61 & 4,93 & 3,62 \\
\code{independante} & rentiers & 6 & 441 & 53,71 & 5,21 & 28,61 & 5,31 & 8,26 & 6,02 & 3,19 \\
\code{positionnee} & ordinaire & 2 & 207 & 8,40 & 5,06 & 6,34 & 4,93 & 5,41 & 3,71 & 4,06 \\
\code{positionnee} & ordinaire & 6 & 590 & 16,53 & 4,84 & 12,86 & 4,69 & 5,95 & 3,82 & 3,84 \\
\code{positionnee} & rentiers & 2 & 171 & 33,20 & 5,20 & 12,33 & 5,11 & 12,80 & 5,04 & 3,27 \\
\code{positionnee} & rentiers & 6 & 441 & 60,73 & 4,86 & 40,30 & 4,91 & 20,58 & 7,02 & 2,83 \\
```

- **Note du tableau** : sous `positionnee` à six segments, 590 et 690 jeux ont été remplacés, un segment n'ayant aucun décès, ce que l'outil refuse.
- **À dire** : formés sur les cellules, X² et G² rejettent une table juste jusqu'à 60,7 et 40,3 % des cas ; regroupés, entre 4,6 et 5,3 %. C'est la raison du regroupement. Wilcoxon n'est pas regroupé : il va jusqu'à 20,6 %.
- **À corriger** : « Les signes et les suites ne sont pas touchés » devient « Les suites ne sont pas touchées ; les signes dépassent un peu 5 % quand presque toutes les cellules sont infimes (6,0 et 7,0 % chez les rentiers à six segments) ».
- **À retirer** : les taux 8,4, 29,7, 8,3, 33,5, 6,3 et 12,7 % ; « La statistique n'est pas corrigée dans cet état du code, et les statuts… ne portent pas cette limite » ; le conseil de lire la p du X² avec les cellules. Le même tableau remplace « bien plus faiblement que X² » pour Wilcoxon.

### 3.4 `tab:puissance-suivi` et ses renvois

Colonne « X² » : X² regroupé. 5 000 jeux ; EMC d'au plus 0,71 point.

```
Force multipliée par 1,1 à tous les âges & ordinaire & 26~\% & 28~\% & 7~\% \\
Force qui s'écarte de 2~\% de plus par an d'âge, égale à celle de la table à 65~ans & ordinaire & 99~\% & 29~\% & 60~\% \\
Écarts qui se compensent~: force multipliée, puis divisée, par 1,2, en alternant tous les cinq ans d'âge & ordinaire & 53~\% & 2~\% & 14~\% \\
Les mêmes écarts & rentiers & 54~\% & 3~\% & 15~\% \\
Force multipliée par 1,8 à partir de 88~ans & ordinaire & 38~\% & 6~\% & 5~\% \\
```

- **« Pourquoi le garder »** devient : « C'est le seul des trois tests qui voit bien des écarts qui se compensent : 53 et 54 % des jeux, contre 2 à 3 % pour les signes et 14 à 15 % pour les suites. » Retirer la comparaison de 54 à 13,8 % et « La correction de cet excès… est prévue ».
- On peut ajouter : sur les mêmes jeux, le regroupement fait gagner 15,1 points au X² sur le portefeuille ordinaire (erreur type 0,7) et n'en coûte aucun chez les rentiers (+0,04 ; 0,65).
- **« Une grande valeur de p n'établit pas… »** : « que dans 7 % des jeux » reste ; « que dans 15 % » devient « que dans 14 à 15 % ».

### 3.5 « Trois tests, un même jeu de décès »

- 11,6 et 19,6 % deviennent **11,2 %** sur chacun des deux portefeuilles (relevé : 11,18 et 11,19 % ; 10 000 jeux ; EMC 0,32 point), avec environ 150 décès attendus et un seuil de 5 %.
- Retirer « le X² peut la porter au-delà » : la valeur est sous les 15 % de l'inégalité de Boole. Dire que cette borne reste exacte à exposition fixe seulement.

### 3.6 `tab:lois-usuelles-suivi`

- **Garder** signes et suites, sans changement. **Retirer** les deux colonnes X², et « khi-deux (X²) » dans la légende.
- Source inchangée : 2 000 jeux. Ces lignes ne viennent pas du présent relevé ; elles restent couvertes par M1318.

### 3.7 « Niveau des trois tests » (`sec:suivi-verifications`)

« 3,2 à 5,8 % de rejets » devient « **3,2 à 5,7 %** » (relevé : 3,17 à 5,65 %), EMC d'au plus 0,4 point. 4 000 jeux et 499 réplications inchangés.

### 3.8 Tableau nouveau : signes et suites après ajustement (#650)

Place : section des tests de la validation, avec renvoi depuis le positionnement et le lissage. Rejets au seuil de 5 %, en %. Colonnes : mortalité réelle ; ajustement ; scénario ; signes, loi d'avant (une chance sur deux) ; suites, loi d'avant (ordres équiprobables) ; suites, loi retenue, p exacte ; suites, loi retenue, p asymptotique.

*Table juste*, 10 000 jeux, EMC d'au plus 0,49 point (0,17 pour la p exacte retenue) :

```
table juste & GLM avec référence & sans & 0,06 & 2,41 & 2,40 & 2,50 \\
table juste & GLM avec référence & avec & 99,97 & 62,38 & 2,03 & 3,30 \\
table juste & GLM avec référence & rentiers & 0,23 & 2,13 & 2,13 & 2,91 \\
table juste & Brass & sans & 0,12 & 2,98 & 2,95 & 3,11 \\
table juste & Brass & avec & 100,00 & 65,33 & 2,19 & 3,89 \\
table juste & Brass & rentiers & 0,34 & 2,59 & 2,57 & 3,72 \\
table juste & lissage, $\lambda$ déclaré & sans & 0,11 & 1,99 & 1,99 & 2,12 \\
table juste & lissage, $\lambda$ déclaré & avec & 99,99 & 60,09 & 1,49 & 2,59 \\
table juste & lissage, $\lambda$ déclaré & rentiers & 0,17 & 1,78 & 1,82 & 2,69 \\
table juste & lissage, $\lambda$ choisi (LAML) & avec & 99,97 & 58,60 & 1,14 & 2,22 \\
```

*Table fausse*, 4 000 jeux, EMC d'au plus 0,77 point :

```
écarts alternés & GLM avec référence & sans & 0,03 & 33,15 & 33,10 & 33,92 \\
écarts alternés & GLM avec référence & avec & 100,00 & 93,53 & 27,77 & 32,48 \\
écarts alternés & GLM avec référence & rentiers & 0,35 & 13,25 & 13,23 & 16,15 \\
écarts alternés & Brass & sans & 0,20 & 30,05 & 29,75 & 30,93 \\
écarts alternés & Brass & avec & 100,00 & 91,88 & 25,97 & 31,10 \\
écarts alternés & lissage, $\lambda$ déclaré & sans & 0,03 & 37,35 & 37,33 & 37,90 \\
écarts alternés & lissage, $\lambda$ déclaré & avec & 100,00 & 94,42 & 31,18 & 36,65 \\
niveau (absorbé) & GLM avec référence & avec & 100,00 & 60,80 & 2,10 & 3,15 \\
pente (absorbée) & GLM avec référence & avec & 99,95 & 62,58 & 1,82 & 3,67 \\
$\times$~1,3 de 60 à 69~ans & GLM avec référence & avec & 100,00 & 78,22 & 6,15 & 11,58 \\
$\times$~1,5 dès 80~ans & GLM avec référence & avec & 99,98 & 83,62 & 13,65 & 15,53 \\
```

**À dire avec le tableau**
- Scénarios. *Sans* : 40 âges, de 50 à 89 ans, tous au-dessus de 0,5 décès attendu. *Avec* : les mêmes et 30 âges infimes, de 20 à 49 ans. *Rentiers* : portefeuille simulé tête par tête, environ 500 décès. Écarts alternés : × 1,2 puis ÷ 1,2, tous les cinq ans d'âge ; niveau : × 1,1 ; pente : 2 % de plus par an d'âge.
- « Lissage » : Whittaker-Henderson de Poisson. Le lissage quadratique n'est pas dans le relevé : aucun taux à en donner.
- **Signes** : plus aucune p. L'ajustement rend presque nulle la somme des écarts ; le nombre de signes positifs varie alors peu. L'outil rend ce nombre et son espérance.
- **Suites** : au plus 3,0 % de rejets d'une table juste. La p exacte n'a pas de niveau démontré : elle est « inférieure à alpha dans les constats de simulation du projet ».
- **Niveau et pente** : ces deux lignes (2,10 et 1,82 %) sont des niveaux, non une puissance manquante. L'ajustement absorbe l'écart, la table ajustée est juste.
- **Puissance limitée** sur les écarts de forme : 13,2 à 37,3 % sur les écarts alternés.
- Reprendre aussi, sans chiffre, les points de la fin du § 18 : probabilité d'un signe positif prise sachant que l'écart n'est pas nul ; à degré de liberté nul, espérance affichée à côté de zéro positif.

### 3.9 Autres passages devenus faux, vus en lisant

- `sec:validation-statistiques` : « Aucun seuil sur les attendus n'est appliqué ni affiché » (M360), contredit par le seuil de 10 (M1331, M1332).
- Deux passages qui donnent #650 comme un défaut ouvert, au § « cellules retenues d'attendu nul ou infime » et à sa reprise (« le test des signes rejette à tort une table juste ») : la p des signes n'est plus rendue.
- « l'étape `validation` rend les deux, sauf sous les relations sans réplication, où seules les premières existent (issue #650) » : les suites y suivent maintenant la loi retenue, les signes n'y ont plus de p.
- « la table `tests` garde ses **treize** lignes » : elle en a **quatorze** [M].
- Paragraphe des régénérations : « les p du X² qu'elles figent sont celles de la méthode actuelle, dont la correction obligera à les régénérer ».

## 4. « Exemple calculé » (B = 99)

Calcul refait ici sur le jeu écrit à la main de `tests/unitaires/test_suivi.R`, par `suivre_experience()`, et recoupé par un calcul séparé [M]. Rien à lancer.

| Groupe | Décès observés | Attendus | Terme |
|---|---|---|---|
| Femmes, 60 et 70 ans réunis | 6 | 18,69 | 8,61 |
| Hommes, 60 ans | 8 | 10,54 | 0,61 |
| Hommes, 70 ans | 10 | 11,16 | 0,12 |
| **X²** | | | **9,34** |

- Les femmes de 70 ans n'ont que 8,43 décès attendus, moins de 10 : elles rejoignent celles de 60 ans. Chaque âge des hommes forme un groupe.
- **Espérance à exposition fixe : 3**, le nombre de groupes, au lieu de 4.
- **p = 0,01**, erreur de Monte-Carlo **0,010** : la plus petite valeur possible avec B = 99, aucune réplication n'atteignant 9,34. Elle dépend de la graine du test (22 710 301).
- Signes et suites inchangés : p = 0,14 (erreur 0,051) et 0,25 (0,043) ; 1,84 positif attendu.

**Texte à écrire**, à la place de « X² = 10,93 pour une espérance de 4, dont 8,43 pour les femmes de 70 ans : p = 0,03, erreur de Monte-Carlo 0,017 » :

> Les femmes de 70 ans, avec 8,43 décès attendus, sont réunies à celles de 60 ans : le X² porte sur trois groupes. X² = 9,34 pour une espérance de 3, dont 8,61 pour les femmes : p = 0,01, la plus petite valeur possible avec B = 99, erreur de Monte-Carlo 0,010.

Le tableau `tab:exemple-ages-suivi` ne change pas.
