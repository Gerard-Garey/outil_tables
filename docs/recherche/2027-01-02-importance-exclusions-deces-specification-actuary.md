# Spécification de #640 : `importance_exclusions`, temps postérieur au décès

> *Rédigé par l'agent actuary-approfondi (IA), le 2 janvier 2027, avant tout code ; rapport versé tel quel par la session principale. Les fichiers cités sous `/tmp/` étaient propres à la session et ne sont pas conservés.*

**Décision du mainteneur, 02/01/2027** (§ 5) : (a), mettre la personne à part.

Base : `f2f8619b`, R 4.3.3. Rien n'est écrit dans le dépôt. Copie, prototype (`proto/`, appliqué par `patch.py`) et scripts : `/tmp/claude-0/s/078305995142/scratchpad/spec640/`. Le dépôt a avancé à `407e9ab1` pendant la mission, par une autre session ; je n'ai pas relu ces changements.

## 0. Conclusion

- **Défaut confirmé dans les deux unités.** Le titre de l'issue est exact. La phrase du corps « En unité tête, la garde existe » ne l'est qu'en partie.
- **Recommandation** : rendre indéterminée toute tête dont les lignes, conservées ou exclues, se contredisent sur le décès. La règle est la même dans les deux unités, sans troncature, avec l'état déjà existant `tete_indeterminee_apres_reintegration`.
- **Prototype** : 0 écart sur 4 828 ensembles face à un calcul naïf indépendant, contre 2 211 pour le code actuel. Les étapes de R8, R9, R10, R28 et R29 sont identiques (`identical()`).
- **Préalables** : une annotation de l'ADR 0016 et l'accord du mainteneur sur une question (§ 5).

## 1. Ce qui est vrai aujourd'hui (vérifié : `cas.R lib`)

Cas **T1** : décès de A le 01/03/2021, B en cours sans segment ; exclusions `segment_manquant` et `tete_observee_apres_deces`. C'est le cas de l'issue.
Cas **C1** : A porte le décès et `annee_naissance_incoherente` ; B, en cours, porte `segment_manquant` ; E est conservé et clos par un rachat le 01/07/2020.

Jours retirés, ensemble `segment_manquant`, niveau A :

| Configuration | T1 | C1 |
|---|---|---|
| Décès, `id_tete` déclaré (unité tête) | indéterminé, 1 tête sur 1 : la garde de #630 joue | **914 j**, 0 indéterminée, dont 671 à partir du décès |
| Rachat, `id_tete` déclaré (unité contrat) | **1 096 j**, `produite`, dont 671 ; têtes `NA` | **1 096 j**, dont 671 ; têtes `NA` |
| Décès ou rachat, sans `id_tete` | 1 096 j | 1 096 j ; aucun lien entre contrats, donc rien de détectable |

- **Transitions** : le catalogue n'en a que deux, décès et rachat.
- **Trou de même nature, non signalé dans l'issue** : en unité tête, un contrat dupliqué dont la ligne de décès n'est pas mesurable et dont l'autre ligne l'est donne aussi 914 j.
- **Effet sur le SMR des lignes exclues** (jeu J, § 4) : 0,856 aujourd'hui, 2,000 une fois la tête contradictoire ôtée. L'effet peut être fort sur un petit jeu. Ni les taux ni la table finale ne changent.

## 2. Solutions

| | (A) Tête indéterminée (recommandée) | (B) Troncature au décès | (C) Limite écrite seulement |
|---|---|---|---|
| Définition | Premier décès daté s_d lu sur **toutes** les lignes de la tête. Si s_d < borne et qu'une ligne montre la tête observée après s_d, toutes ses lignes sortent du retrait, dans tout ensemble | Chaque ligne est coupée à s_d, puis censurée | État actuel, déjà documenté |
| T1 rachat / C1 tête | indéterminé / indéterminé | 425 j / 243 j (calcul à la main, non exécuté) | 1 096 / 914 |
| Décomptes de têtes | Renseignés dès que `id_tete` est déclaré | À redéfinir (têtes tronquées), donc colonne ou état nouveau | `NA` sous le rachat |
| Statuts | Textes seuls ; aucun état nouveau | Statuts de D_e et E_e à réécrire | Inchangés |
| Comparateurs 1 et 2 | Calculés hors têtes indéterminées | Si le décès est sur une ligne non mesurable, l'exposition court jusqu'au décès sans que le décès soit compté | Attendus gonflés |
| Critères de l'issue | Remplis | (1) rempli | (1) **non rempli** |
| Coût | 0,09 s sur 1,47 million de lignes (4 % exclues) | Comparable (hypothèse) | Nul |

**Pourquoi pas (B).** Elle suppose que la date de décès est la bonne et que l'observation postérieure est fausse, sans que rien ne permette de trancher. Elle modifie aussi les données lues, alors que l'étape calcule « sur les lignes reçues telles quelles » et que l'ADR 0016 (M1222) ne désigne pas le fait erroné. Sur le jeu J, elle laisserait le SMR à 0,856.

**Variante écartée : n'ôter que la ligne qui dépasse le décès.** Le résultat dépendrait de l'ensemble, et l'unité contrat suivrait une autre règle que l'unité tête, où #630 ôte déjà la tête entière.

**Règle du « contrat muet » (ADR 0016, (b) 2) : à ne pas reprendre ici.** Elle laisserait ouvert le cas du contrat dupliqué ci-dessus. La garde actuelle (`evaluer_motifs()` avec `lignes_tete`) ne l'applique déjà pas.

**Cas limites de (A)** (vérifiés : `cas.R libp`, `plus2.R libp`) :

| Cas (base C1, sauf mention) | Décès, unité tête | Rachat + `id_tete` |
|---|---|---|
| B clos par rachat le **jour** du décès | 243 j, 0 év., 0/1 indéterminée | 425 j, 1 év., 0/1 |
| B clos par rachat le **lendemain** | indéterminé | indéterminé |
| Deux dates de décès (01/03 et 01/06/2021) | indéterminé | indéterminé |
| Deux décès à la même date | 243 j, 1 év. | 425 j, 0 év. |
| Décès antérieur à l'entrée de B, ou antérieur à la période | indéterminé | indéterminé |
| Décès à la borne (01/01/2023) | 914 j, 0/1 | 1 096 j, 0/1 |
| Décès daté avant l'entrée de sa propre ligne | non lu : 1 096 j | non lu : 1 096 j |
| Décès sans date | non lu : 914 j | non lu : 1 096 j |
| Ligne du décès sans `id_tete` | non liée : 1 096 j | non liée : 1 096 j |
| A et B de segments différents | indéterminé | indéterminé |

**Limites qui restent, à écrire dans la documentation** :
- décès sans date utilisable ;
- ligne sans identifiant de tête ;
- rôle `id_tete` non déclaré.

Une tête ôtée peut porter un décès : D_e et A baissent ensemble de façon non neutre. `tetes_indeterminees` se lit donc avec le SMR. C'est déjà le cas depuis #630.

**Références.** 39 plans. L'étape n'est produite que par **R8, R9, R10, R28 et R29**, tous sous vivant → décès en unité tête. Aucun plan sous le rachat (R5, R12) ne la produit. Aucune tête indéterminée avant ni après, `etapes` `identical()` (`refs.R`, `cmp.R`). **Aucune régénération**, à condition de ne pas toucher au texte statique du jeu `tete` ni à `ETATS_IMPORTANCE`.

**Coût.** Fonction seule :
- 0,09 s pour 1 474 055 lignes ;
- 1,0 s pour 5 millions de lignes, 4 % exclues ;
- 9,0 s si toutes les lignes sont exclues.

À 1,47 million de lignes, `construire_table()` prend 12 à 18 s. L'écart dû à la garde est noyé dans la dispersion (trois répétitions).

## 3. Spécification pour `coder-approfondi` (circuit 1)

Fichier : `R/validation.R` seul.

**3.1 Fonction interne nouvelle** `tetes_contradictoires(donnees, roles, id_tete, lignes, fin, borne)`, appelée une fois par l'étape, avec `lignes` = total des lignes exclues :
- `id_tete` `NULL` : rend `NULL` ;
- se limite aux lignes des têtes non manquantes des lignes exclues ;
- lit les dates et la cause **sans dispatch**, comme `etats_evenements_exclus()` ;
- emploie `faits_lignes_tete()` telle quelle, puis `extremes_par_groupe()` ;
- rend les têtes où `min(deces) < borne` et `max(observation) > min(deces)`.

`fin` et `borne` sont `p$fin` et `p$borne`. Le décès n'a **pas** de borne inférieure, comme pour le motif `tete_observee_apres_deces`. Cela corrige le § 9.3 de la spécification du suivi, qui écrit « dans la période effective ».

**3.2 `retrait_contrefactuel()`** : le résultat va dans `ctx$contradictoires`.
- *Unité tête* : `ti <- union(ti, intersect(tt, ctx$contradictoires))` **remplace** la ligne de #630, qu'elle contient. Les autres motifs de tête restent évalués par `evaluer_motifs()`.
- *Unité contrat, `id_tete` déclaré* : retirer de S les lignes des têtes contradictoires avant `exposition_lignes()`. Les lignes sans identifiant restent. `evaluer_motifs()` n'est toujours pas appelée.
- *Unité contrat, sans `id_tete`* : inchangé.

**3.3 Décomptes** (integer). En unité contrat avec `id_tete` déclaré :
- `tetes_touchees` : têtes distinctes non manquantes de S ;
- `tetes_indeterminees` : celles qui sont contradictoires ;
- `lignes_indeterminees` : lignes de S de ces têtes ;
- ensemble vide : 0. Sans `id_tete` : `NA`. Ensemble non mesurable : `NA`, comme aujourd'hui.

**3.4 État.** `tete_indeterminee_apres_reintegration` si S est non vide et si `lignes_indeterminees == length(S)`. Cette formule unique vaut pour les deux unités. Elle s'applique aux retraits, au comparateur 1 et au comparateur 2. Un ensemble qui garde une ligne sans tête reste `produite`.

**3.5 Textes de statut**
- **Jeu `contrat`**, texte statique modifiable (aucune référence ne le porte) :
  - `retraits/evenements_exposition` : remplacer « unité contrat : E(S) par additivité » par « unité contrat : E(S) par additivité, lignes indéterminées ôtées ».
  - `retraits/tetes_indeterminees` : « garde de réintégration : têtes dont une ligne, conservée ou exclue, déclare un décès daté au plus tard à la fin effective de la période, et dont une autre ligne montre l'observation après ce décès ; leurs lignes sont retirées entièrement des retraits, sans troncature ; tetes_touchees : têtes distinctes des lignes de S ; lignes_indeterminees : lignes de S des têtes indéterminées ; une ligne sans identifiant de tête n'est ni comptée ni contrôlée ; un décès sans date utilisable n'est pas lu ; NA si id_tete n'est pas déclaré : aucune garde ».
- **Jeu `tete`**, texte statique **inchangé**. Le complément de #630 est remplacé. Il est ajouté si l'unité est la tête et si `ctx$contradictoires` est non vide : « ; compte aussi les têtes touchées dont une ligne, conservée ou exclue, déclare un décès daté au plus tard à la fin effective de la période, et dont une autre ligne montre l'observation après ce décès (têtes écartées par la règle d'exclusion « tete_observee_apres_deces » comprises) ». `statuts_importance()` reçoit cette information au lieu de `lignes_exclues`.

**3.6 Inchangés** : motifs et refus de l'étape `donnees` (M1222), `evenements_declares`, classes des motifs, colonnes, `ETATS_IMPORTANCE`, `VERSION_FICHE`, mention fixe du rapport. Commentaires de `retrait_contrefactuel()` à mettre à jour (« sans garde », nombre d'extractions).

## 4. Tests et critères d'acceptation

**Jeu J** (`plus2.R`) : naissances au 01/01/1960, entrées au 01/01/2019, période 2020–2022, `ev` = événement étudié.

| Ligne | Tête | Cause | Sortie | Défaut |
|---|---|---|---|---|
| A | T1 | décès | 01/03/2021 | année de naissance 1961 |
| B | T1 | en cours | | sans segment |
| C | T2 | en cours | | aucun |
| F | T4 | `ev` | 01/07/2020 | aucun |
| G | T3 | `ev` | 01/10/2020 | sans segment |

| Test | Attendu (ensemble `segment_manquant`, niveau A) |
|---|---|
| T1, rachat | état indéterminé ; têtes 1/1, ligne 1 ; valeurs et SMR `NA` ; exposition conservée toujours 1 096 j |
| T1 inverse (A sans segment, B par la règle de tête), rachat | indéterminé (aujourd'hui 425 j) |
| C1, décès puis rachat | indéterminé, 1/1/1 |
| C1 + F (rachat 01/04/2020, sans segment), deux transitions | indéterminé, `lignes_indeterminees` = 2 |
| **J, rachat** | touchées 2, indéterminée 1, ligne 1 ; **274 j, 1 év. ; A = 274/548 = 0,5 ; SMR = 2** (avant : 1 370 j, A = 640/548, SMR = 0,85625) |
| **J, décès**, table q = 0,01 | mêmes retraits et comparateur 1 ; comparateur 2 : A = (274/366)·(−ln 0,99) = 0,007524021923 |
| J, rachat, G sans `id_tete` (segment renseigné) | `id_tete_manquant` : 0/0/0, 274 j, `produite` ; `segment_manquant` : indéterminé ; `total` : 1/1/1, 274 j, `produite` |
| J, rachat, délai 700 (décès après la borne) | `total` : 2/0/0, 670 j, 1 év. |
| Contrat dupliqué, décès sur la ligne non mesurable, unité tête | `contrat_duplique` : indéterminé, 1/1/1 |
| Cas limites du § 2 | valeurs du tableau |
| Rachat sans `id_tete` | 1 096 j, trois `NA` ; T2 existant inchangé |
| Aucune ligne exclue, rachat | 0/0/0, `produite` |
| Statuts | jeu `contrat` : texte 3.5 ; jeu `tete` : complété sur T5 et C1, identique à la constante sans contradiction |
| Calcul naïf (repris d'`oracle.R`, graine fixe, environ 100 jeux) | 0 écart, deux transitions, délais 0 et 30 |

**Tests existants à modifier** :
- `test_deces_masque.R`, « #630 importance_exclusions sous le rachat » : seul échec sous le prototype ;
- `test_importance_exclusions.R`, « #630 statut de la garde » : littéral du complément.

T5, la garde limitée, la condition 2 et #380 (c1) doivent rester verts sans modification.

**Critères** :
1. Aucun jour postérieur à un décès daté lisible et lié à la tête n'est compté.
2. Trois batteries vertes.
3. R1 à R39 sans écart.
4. Taux, table finale et étape `validation` identiques.
5. Tableau avant / après dans le commit : T1, C1, J.
6. Mutants tués : `>` remplacé par `>=` ; `borne` par `fin` ; lecture des seules lignes exclues ; retour à la seule règle de #630 ; comparateur 2 non gardé.

**Concordance.** Une fonction nouvelle fait échouer `concordance_doc_moteur.R --strict` (vérifié : catalogue `fonctions-validation`, un seul échec sur 1 022). Il faut donc un commit `docs:` minimal aussitôt (exception de la règle 9).

**Surface documentaire** :
- section `sec:importance-exclusions` : garde, les deux limites #640, encadré Portée, Statuts, Vérifications, extractions ;
- catalogue : `retrait_contrefactuel()`, `statuts_importance()` et la fonction nouvelle.

**ADR.** Une **annotation datée de l'ADR 0016** est requise avant le code. L'annotation du 25/12/2026, (e), fixe « garde en unité tête seule », « décomptes `NA` » et « aucune garde en unité contrat ». Aucun nouvel ADR, aucun autre ADR touché à ma lecture. La définition de `CONTEXT.md` reste juste.

## 5. Question pour le mainteneur

« Quand les lignes d'une personne se contredisent (un contrat la dit décédée, un autre la montre encore présente ensuite), que doit faire la mesure du poids des exclusions ? »
- **(a) Recommandé** : mettre cette personne à part, ne compter aucun de ses jours et afficher combien de personnes sont dans ce cas. Sous le rachat, les colonnes de têtes, vides aujourd'hui, seraient remplies.
- **(b)** Couper son exposition à la date de décès déclarée, ce qui suppose que cette date est la bonne.
- **(c)** Ne rien changer et fermer l'issue : la limite est déjà écrite.

Aucun visa de table finale ni de verdict n'est en jeu. Si (a) est retenue, `actuary` valide le tableau avant / après.

---

## Retour

- **Statut** : `complet` pour la spécification ; le code attend la réponse au § 5 et l'annotation de l'ADR 0016.
- **Résultat** : solution (A), pertinente et proportionnée.
- **Preuves**
  - *Vérifiées* :
    - `cas.R`, `plus2.R`, avant et après.
    - `oracle.R 1000` : « ensembles 4828 | attendus indetermines 1314 | ecarts a l'oracle 2211 » (actuel), « 0 » (prototype). C'est un constat de simulation ; l'oracle partage la définition de la règle, mais pas son code.
    - Les 21 fichiers de tests unitaires qui citent l'étape ou en dépendent, sur 79 entrées du dossier : 3 821 tests et 1 échec attendu, puis 700 tests et 0 échec.
    - `etapes` des cinq références `identical()`.
    - Durées : `duree.R`, `d2.R`.
  - *Statut du résultat* : par construction, une tête gardée n'a aucune observation attestée après son premier décès lisible antérieur à la borne. Le critère (1) est donc exact, aux limites du § 2 près.
  - *Hypothèses* : valeurs de la troncature (425 j, 243 j, SMR de J), calculées à la main ; coût de (B).
  - *Non vérifié* :
    - fréquence de ces contradictions dans une base réelle ;
    - batteries `test_unitaires.R` et `test_reproductibilite.R` complètes sous le prototype ;
    - textes de statut du § 3.5, non prototypés ;
    - références sur la plateforme de la CI.
- **Informations manquantes** : aucune. Aucune source externe n'était nécessaire ; la règle est un choix de l'outil, non une prescription de texte.
- **Décisions non résolues** : § 5, par le mainteneur ; annotation de l'ADR 0016, par `architect`.
- **Critères déclenchés** : changement de résultat (étape hors taux et table finale) ; évolution d'une annotation d'ADR acceptée. Aucun désaccord avec `audit` ou `regulatory`.
- **Prochaine action recommandée** : poser la question du § 5, faire annoter l'ADR 0016, puis lancer `coder-approfondi` sur les § 3 et 4. #666 touche le même fichier : faire les deux l'une après l'autre.
