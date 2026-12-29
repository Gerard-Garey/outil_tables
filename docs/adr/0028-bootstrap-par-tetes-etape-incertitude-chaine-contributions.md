---
status: accepted
date: 2026-12-26
---

# Bootstrap par têtes de la table finale (E2.14) : étape `incertitude` du module `fermeture`, qui reçoit en argument la chaîne de l'orchestration ; expositions resommées par têtes dans `exposition` ; admissions fermées

**Résumé.** (1) Une étape facultative `incertitude`, avant `marge`, tire les têtes avec remise et rend des intervalles par âge sur la table avant marge ; `x$table` ne change pas. (2) Trois lieux : la **chaîne** qui refait la table est le corps de boucle de `construire_table()`, en une seule copie, dans l'orchestration ; la **fonction d'étape** est dans `fermeture` et reçoit la chaîne en argument ; la **somme pondérée** est dans `exposition`, faite par la fonction qui somme la construction. (3) Une réplication ne rend que la table, sous un **plan de réplication** qui neutralise les restitutions. (4) Le seam « fenêtres » rend, sur demande, un objet `contributions_exposition`, hors de l'objet résultat. (5) Les admissions sont fermées : recettes, pondération, `par_annee`, méthodes. (6) La matrice des réplications n'entre pas dans l'objet ; la voie de #531 est réservée. (7) `VERSION_FICHE` reste 8 ; R34 et R35 sont créées, R1 à R33 inchangées.

*Proposé par `architect-approfondi` le 26/12/2026, à l'étape (0″) de `claude/bootstrap` (B75, PR brouillon #645, tête `61448f6`), sur Fable (consultation 2/3 de la branche ; `docs/agents/routage.md`, § 4.1, cas 3). **La décision revient au mainteneur** (étape P) : points à trancher en fin d'ADR. Aucun code de #643 ni de #644 n'est écrit avant ; #642 et #641 n'en dépendent pas.*

*Examen de fond d'`actuary-approfondi`, 26/12/2026, sur `d787fc5` : **validé avec corrections**, C1 à C8, intégrées au corps le même jour. C1 (point 3.6) : question F, tranchée (M1245).*

***Statut : proposé (26/12/2026) ; accepté le même jour (M1240 à M1245), voir « Acceptation » ci-dessous.***

***Acceptation du 26/12/2026 (M1240 à M1245).*** *Accepté par le mainteneur dans l'état de `5271ff2`, avec les annotations des ADR 0005, 0007, 0009, 0016, 0024 et 0027 : réponses aux questionnaires de la session (*rapportées*), toutes conformes aux recommandations. **A** : M1240 ; **B** : M1241 ; **C** : M1242 ; **D** : M1243 ; **E** : M1244 ; **F** : M1245. Consignée par `architect` (Opus, sans Fable). Seules les mentions d'attente du corps sont levées ; aucune règle ne change. Le cas laissé ouvert à l'acceptation, le refus `qx_unique_un_avant_fin` **sans fermeture** (point 3.6 ; #646), est **tranché le même jour** : refus (M1246).*

***Correction de cohérence du 26/12/2026, après l'acceptation*** *(étape (3a-1) de #643 ; avis d'`actuary-approfondi` du même jour, consigné par `architect`, sans décision nouvelle du mainteneur). Le point 5.1 disait des unités hors population : « les ajouter ne change pas les intervalles ». C'est inexact sous la recette des lignes, et contredisait le point 5.3, qui ne change pas. Phrase remplacée au point 5.1, écart ajouté à « Écarts et précisions » ; les règles acceptées sont inchangées.*

*Sources : spécification d'`actuary-approfondi`, `docs/recherche/2026-12-26-b75-specification-643-644-actuary.md` (« la spécification »), qui **fait foi sur le fond** : formules, domaines, textes des refus, des avertissements et du statut ne sont pas recopiés ici ; plan de B75 (`docs/feuille-de-route.md`, § 1.78) et sa relecture sous Fable (C1 à C14) ; décisions M1233, M1235 et M1237 ; issues #643, #644, #531 (spécification, commentaire 7625842360). Noms de fonctions, d'arguments et de constantes **indicatifs** ; le nom de l'étape, ceux de ses paramètres et les codes de la spécification sont fixés. Renvois au code relevés à `61448f6` ; le nom de l'objet fait foi.*

*Mesures propres à cet ADR (R 4.3.3, copie `git archive 61448f6`, hors plateforme de référence ; scripts au bloc-notes de la session, non versés) :*
- ***G, graphe des modules.** `tests/controles/graphe_modules.R` sur une copie de `R/` où `fermeture` gagne une fonction qui appelle son argument `rejouer`, et l'orchestration une chaîne passée dans cet argument : « OK », quatre arêtes de plus, toutes autorisées (`construire_table` → `brut`, `exposition`, `fermeture` ; `fermeture` → `outils`), aucune de `fermeture` vers `construire_table`. Si l'argument porte le nom de la fonction de l'orchestration : « ECHEC : appel interdit fermeture -> construire_table ». Appel direct par le nom : même échec.*
- ***F, flux.** Sous un seul `sous_graine()`, les cinq premiers tirages sont `identical()` pour 5 et pour 8 réplications ; ils le restent si la chaîne appelle elle-même `sous_graine()` entre deux tirages ; un tirage nu dans la chaîne les décale dès la deuxième réplication ; l'état du générateur de l'appelant est restauré.*
- ***P, plan de réplication.** Six plans : R10 (SMR, sans étape `brut`), R16 (LAML), R18 et R20 (variantes Kannisto K1 et K2, deux ω′), R19 (Kannisto K2), R21 (table unique en l_x). Sous le plan du point 3.2 — un seul estimateur brut, ni variante de méthode, ni ω′, ni effet de structure déclaré, ni étape après la chaîne —, `x$table` est `identical()` à celle du plan entier. Même constat sur R25 à R29, face au plan sans étape aval (`actuary`, examen de fond).*
- ***O, ordre.** Après permutation des lignes, l'ordre des unités des observations change sous la recette des lignes (R31), et ne change pas sous les stocks (R30), où les observations sont triées par identifiant. Sur l'entrée de R30, quatre permutations des lignes, identifiants entiers puis texte accentué : observations (hors numéro de ligne), exposition et `x$table` `identical()` (`actuary`, examen de fond).*
- ***U, q^U arrondi à 1** (sur `d787fc5`). Plan composé d'`actuary` (LAML de R16, fermeture de R20, table unique de R21), 3 000 têtes, 150 tirages ordinaires : 94 tables, 54 refus, **2 erreurs de programmation** ; avec un prototype du refus du point 3.6 : 94, 54 et 2 refus `qx_unique_un_avant_fin`. Sous une fermeture, sur 20 000 couples de tables tirés au hasard, 6 755 ont q^U = 1 avant la fin, toujours au plus petit des deux âges de fin de table. Sans fermeture, `construire_table()` **admet** aujourd'hui une table unique à q^U = 1 à 80 ans, avant son dernier âge de 90 ans (référence artificielle).*

## Contexte

E2.14 demande, pour les tables lissées et positionnées, un bootstrap par têtes sous graine, à nombre de réplications paramétré. Rien n'existe : aucune table finale ne porte d'intervalle (spécification de #531, *rapporté*). La v1 le requiert (rang 17, M367).

**Ce qui est acquis.**
- Multiplier chaque morceau d'exposition et chaque événement par le nombre de tirages de sa tête, resommer, puis refaire la table donne la même issue que construire sur la base où les têtes tirées sont dupliquées : 472 réplications, neuf plans, 472 issues identiques, table ou refus au même motif (*rapporté*, relecture sous Fable). Les données ne sont donc pas relues.
- Cette équivalence vaut pour la table et pour les refus de la chaîne, mesurée sous la recette des lignes à un contrat par tête ; les stocks, plusieurs contrats par tête, le rachat, `combinaison_qx` et `population_regroupee` restent à tester (critère 2 de #643). Elle ne vaut ni pour le nombre de cellules, ni pour les diagnostics, ni pour les refus des étapes `donnees` et `exposition` qui dépendent de la base entière.
- Sans identifiant de tête, le tirage se fait par contrats, avec un avertissement (M1235).

**Ce qui rend la décision nécessaire.**
- La chaîne existe en une seule copie, dans le corps de `construire_table()` (`R/construire_table.R`), qu'aucun module ne peut appeler (ADR 0007, point 2.1). Un calcul ne peut pas vivre dans l'orchestration (point 3.1).
- Une étape placée entre `table_unique` et `marge`, toutes deux du module `fermeture`, doit être de ce module, sinon l'ordre des étapes cesse de suivre celui des modules (point 5.1 ; refus `etapes_hors_ordre`).
- L'objet `fenetres_exposition` ne porte ni les morceaux, ni les cellules, ni la tête ; sous les stocks, les observations du seam n'ont plus d'identifiant (`fenetres_stocks_successifs()`).
- L'ADR 0005 laissait ouverte « la place du bootstrap comme étape ou comme option de l'étape taux bruts ».

## Décision

Proposée par `architect-approfondi`, **acceptée par le mainteneur le 26/12/2026** (M1240 à M1245 ; points A à F en fin d'ADR).

### 1. Une étape du plan

1.1. **Étape facultative `incertitude`**, ajoutée à `ETAPES` **après `table_unique` et avant `marge`** (rang 8 de 14 ; `marge` passe au rang 9) : module `fermeture`, fonction `calculer_incertitude()`, `aleatoire = TRUE`, `table_construite = NA`, préalables `donnees` et `exposition`. Une étape productrice est exigée par `valider_plan()` (refus `incertitude_sans_table_finale`, sur le modèle de `marge_sans_table_finale`).

1.2. **Deux paramètres sans défaut**, `replications` et `niveau`, de type `double` ; domaines : spécification, § 5. Le module de l'étape les contrôle, sur appel de `valider_plan()`. La graine est celle du plan, requise par la règle existante (`graine_manquante`).

1.3. **L'étape porte sur la table avant marge et ne la modifie pas.** Elle reçoit `x$table` en valeur, comme `marge`, avec les valeurs énumérées au point 2.2. Avec l'étape, `x$table` et le triplet de chaque autre étape sont identiques à ceux du plan sans elle ; la fiche diffère par le plan, la graine et les avertissements.

### 2. Trois lieux

2.1. **La chaîne, dans `R/construire_table.R`.** Le corps de la boucle de `construire_table()` devient une fonction (`executer_etape()` : un nom d'étape et un état, rend l'état suivant), **en une seule copie**. La construction l'appelle pour chaque étape du plan. Une réplication l'appelle pour les seules étapes de la chaîne (point 3.1), à partir d'un état fait des étapes `donnees` et `exposition` de la construction, où la table d'exposition est remplacée par la table resommée. L'orchestration ne calcule toujours rien (ADR 0007, point 3.1).

2.2. **La fonction d'étape, dans `fermeture`.** Elle reçoit la chaîne **en argument de type fonction** (`rejouer` : un vecteur de poids, un par unité tirée ; rend la table avant marge de la réplication, ou lève une condition). Elle tire, appelle, compte les refus et calcule les intervalles. C'est un seam à deux adapters : la chaîne réelle, et un substitut dans les tests, qui impose le nombre de refus. Elle ne voit ni les morceaux, ni la table d'exposition. Elle reçoit en valeur, de l'orchestration : la table avant marge, `replications`, `niveau`, la graine, `unite_tiree`, le nombre d'unités de la population tirée, celui des unités à plusieurs observations, la méthode et le critère de lissage, et les événements de chaque table lissée (`etapes$lissage$resultat$segments` ; NULL sous un positionnement).

2.3. **La somme pondérée, dans `exposition`.** Une seule fonction (`sommer_contributions(contributions, poids = NULL)`) forme les colonnes additives de la table d'exposition. La construction l'appelle sans poids, la chaîne avec. Aucune autre ligne ne somme.

2.4. **Aucune arête nouvelle hors du tableau de l'ADR 0007** (mesure G). L'argument fonction ne porte le nom d'aucun symbole de premier niveau du package : sinon le contrôle échoue, à raison. L'ADR 0007 prévoyait le cas (point 2.3, « limite connue » : l'arête est attribuée à qui passe l'argument).

### 3. Ce qu'une réplication calcule

3.1. **Étapes de la chaîne** : `brut` si `lissage` est au plan ; `lissage` ou `positionnement` ; `fermeture` si elle est au plan ; `table_unique` sous une voie de combinaison ; avec les appels de `table_construite()`, de `table_finale()` et de `controler_table_finale()` que porte le corps de boucle. La chaîne rend la table avant marge.

3.2. **Plan de réplication.** Une seule fonction de l'orchestration le dérive du plan canonique, en donnant aux paramètres de restitution leur **valeur neutre déjà admise au plan**, lue dans une constante fermée :

| Étape | Paramètre | Valeur de réplication |
|---|---|---|
| `brut` | `estimateurs` | le seul estimateur que lit la méthode de lissage (`ESTIMATEUR_LISSAGE`, module `lissage`) |
| `fermeture` | `variante_methode` | `aucune` ; les paramètres `variante_*` sont retirés (ADR 0017, règle 3.3) |
| `fermeture` | `variantes_age_fin_table` | `numeric(0)` |
| `table_unique` | `effet_structure` | `aucune` ; les paramètres `structure_*` sont retirés |
| `table_unique` | étape entière | omise sous `population_regroupee`, où elle ne détermine pas la table |

Complétude testée dans `tests/` : chaque paramètre de `PARAMETRES_ETAPES` des étapes de la chaîne est classé « détermine la table (états compris) », « restitution neutralisée » ou « restitution calculée puis jetée ». Un paramètre ajouté fait échouer le test tant qu'il n'est pas classé. Le `niveau` du lissage et celui du positionnement sont de la première classe : ils fixent `etat_construite`, par l'état `qx_arrondi_un`.

Invariant testé sur chaque plan de référence à table finale admis sous l'étape : la chaîne, appelée à poids tous égaux à 1 à partir des étapes `donnees` et `exposition` de la construction, rend une table `identical()` à la table avant marge. Le test passe par la chaîne, non par `construire_table()` sur un plan réduit : sous `population_regroupee`, l'étape `donnees` dépend de `table_unique`, et le plan réduit est refusé (`sexe_manquant`, mesuré sur R22).

3.3. **Ne sont donc pas rejoués** : les variantes de la fermeture, l'effet de structure déclaré, Kaplan-Meier, la table unique sous la population regroupée, et toute étape hors de la chaîne. **Restent calculées puis jetées** les restitutions qui n'ont pas de valeur neutre au plan : sensibilité de base de la fermeture (`ages_sensibilite`, `taux_techniques`, `convention_paiement`), observations en zone fermée, intervalles des taux bruts, effet de structure sur le portefeuille observé. Condition : aucune ne lève de `refus_tablexp`. **Établi par `actuary` le 26/12/2026.** Trois restitutions contiennent un refus, inatteignable quand la table est admise : la série non tronquée de Kannisto (q_t croissant, première valeur contrôlée, q_t ≤ 1 − e⁻¹), la survie de la loi de Kannisto (au moins e^−(ω − x_r)) et les décomptes entiers (total des événements tirés inférieur à 2³¹). Constat : environ 2 300 réplications, dont 1 700 à poids extrêmes, aucune condition levée par les restitutions surveillées. `coder` garde un test à poids extrêmes ; `audit` le vérifie.

3.4. **Une réplication ne rend que la table.** Ses diagnostics et ses avertissements ne sont ni restitués ni comparés. Le bootstrap est conditionnel à l'étape `donnees` (contrôles, exclusions, grille) et à la structure de cellules de la construction.

3.5. **Mêmes lignes.** La table d'une réplication utile a les lignes (clés, âge) de la table avant marge ; sinon, erreur de programmation et arrêt. Constaté sur 422 réplications de la relecture (*rapporté*).

3.6. **Réplication refusée.** Seule une condition de classe `refus_tablexp` levée par l'appel de la chaîne est comptée, par module et motif. Toute autre erreur arrête la construction ; elle cite le rang de la réplication. Aucun tirage ne remplace une réplication refusée.

**Cas connu à fermer avant (3b) — question F, acceptée (M1245) : issue #646.** Sous `combinaison_lx`, avec des âges de fin de table différents selon le sexe, q^U peut s'arrondir à 1 avant le dernier âge, au plus petit des deux âges de fin ; `controler_table_finale()` lève aujourd'hui une erreur de programmation (invariant (vi) ; mesure U : 2 tirages ordinaires sur 150 à 3 000 têtes, construction d'origine admise). Une étape facultative arrêterait donc une construction admise.
- **Règle** : `combiner_tables_sexe()` le refuse nommément, `qx_unique_un_avant_fin`, module `fermeture`. C'est là que vivent la règle unique de la combinaison (ADR 0022, point 1.5) et les deux refus voisins, `lx_unique_nul_avant_fin` et `arrondi_lx_nul_avant_fin` ; `controler_table_finale()` reste une garde de programmation (ADR 0007, point 6.4). Seul `arrondi = "aucun"` est concerné : sous `unite`, `arrondi_lx_nul_avant_fin` refuse déjà.
- **Effet** : sous une fermeture, aucune construction admise ne change, le cas échouait déjà. **Sans fermeture**, le même q^U = 1 est admis aujourd'hui (mesure U), alors que le statut restitué de l'intensité dit qu'il est refusé. Le refus posé sans condition rend le statut vrai, mais refuse cette construction. Portée, condition exacte et textes : ADR 0022, annotation du 26/12/2026, et spécification d'`actuary` (`docs/recherche/2026-12-26-b75-specification-646-actuary.md`, `ff7671e`) ; refus décidé dans les deux cas (M1246).
- **Réserve sur l'accord, levée** (26/12/2026, M1246) : la question F posée au mainteneur disait « aucune construction admise aujourd'hui ne change ». C'est inexact sans fermeture. Informé de ce cas après l'avis d'`actuary`, le mainteneur a décidé le **refus**, comme sous une fermeture (ADR 0022, annotation du 26/12/2026).

### 4. Le seam : objet `contributions_exposition`

4.1. **Rendu sur demande seulement.** `calculer_exposition()` reçoit un argument logique, vrai si l'étape `incertitude` est au plan. Sinon rien n'est formé : ni le temps ni la mémoire de pointe ne changent. Le seam « cellules » n'en rend pas (agrégats refusés, point 7.1).

4.2. **Contenu.**

| Élément | Forme | Contenu |
|---|---|---|
| `tete` | `integer`, un par observation du seam | rang de la tête dans l'ordre de première apparition (ADR 0027, point 14.2) |
| `unite_tiree` | chaîne | `tete` ou `contrat` (point 4.4) |
| `unites` | `integer`, longueur n | rangs `tete` de la population tirée, croissants (point 5) |
| `morceaux` | vecteurs parallèles, un rang par morceau exposé | `observation`, `cellule` (ligne de la table d'exposition), et les termes sommés par la construction : jours, jours rapportés à la longueur de la cellule |
| `evenements` | un rang par événement de la transition | `observation`, `cellule`, les deux compléments de l'exposition initiale |
| `sorties_concurrentes` | un rang par sortie concurrente | `observation`, `cellule` |
| `cellules` | `integer` | nombre de lignes de la table d'exposition |

Les vecteurs sont ceux de la construction, sans copie et dans son ordre. Les colonnes pondérées par les montants n'y sont pas (point 7.2).

4.3. **`tete`** garde la forme de l'ADR 0027, point 14.2 : une seule fonction, à partir de l'identifiant de tête de chaque observation (`unite` sous l'unité tête ; `id_tete` sous l'unité contrat quand il est déclaré ; le rang de l'observation sinon). Sous les stocks, le bras existant de la recette rend cet identifiant avec les observations qu'il forme. Aucun branchement nouveau sur la recette (ADR 0016, point 4.1).

4.4. **`unite_tiree` est une propriété de la recette validée**, formée par `deduire_recette()`, seul lieu qui lit les rôles : `tete` si `id_tete` est déclaré, `contrat` sinon (précédent : `montants_par_tete`, ADR 0027, point 2.1). Aucun module ne la redéduit des colonnes.

4.5. **Hors de l'objet.** L'orchestration garde l'objet jusqu'à l'étape `incertitude`, puis le libère (précédent #38). Il n'entre ni dans `etapes`, ni dans `observations`, ni dans la fiche. Coût : environ 133 Mo de morceaux à 10⁶ têtes (*rapporté*, plan).

4.6. **Identité à poids 1.** Sans poids, ou à poids tous égaux à 1, la table d'exposition est `identical()` à celle d'aujourd'hui, décomptes `integer` compris. D'où des contributions au grain du morceau : les regrouper par tête et par cellule changerait l'ordre des sommes.

### 5. Population et ordre

5.1. **Population tirée** : les unités dont au moins une observation porte un morceau exposé, un événement ou une sortie concurrente ; n est leur nombre. Une ligne hors période, une tête sans fenêtre sous les stocks ou une tête non exposée n'en font pas partie : les ajouter ne change ni la population tirée, ni n. Les intervalles sont inchangés tant que l'ordre des unités tirées (point 5.3) l'est aussi : toujours sous les stocks, et toujours pour une unité nouvelle. Sous la recette des lignes, une ligne hors période d'une tête déjà observée, reçue avant la première ligne de cette tête, peut avancer son rang : les poids tirés vont alors à d'autres têtes, et les intervalles changent dans la limite de l'erreur Monte-Carlo, sans que leur loi change. Si n < 2 : refus `incertitude_unites_insuffisantes`.

5.2. **Une unité est tirée d'un bloc** : toutes ses observations et tous ses segments, sans stratification. L'unité tirée est distincte de l'unité de fusion (ADR 0027, point 14.3). Aucun code ne suppose contiguës les lignes d'une tête.

5.3. **Ordre** : rangs croissants, donc l'ordre de première apparition parmi les observations du seam. Sous la recette des lignes, il suit l'ordre des lignes reçues : les intervalles en dépendent, à la différence des étapes déterministes. Sous les stocks, les observations sont triées par identifiant : l'ordre ne dépend pas de celui des lignes (mesure O). Les deux cas sont testés.

### 6. Flux de la graine

6.1. **Un seul `sous_graine(graine du plan)`** pour l'étape. À chaque réplication, dans l'ordre : `tabulate(sample.int(n, n, replace = TRUE), n)`, puis l'appel de la chaîne. Flux propre à l'étape, comme `homogeneite` et `validation` (M294).

6.2. **Préfixe stable** : les B premières réplications sont les mêmes si B augmente (mesure F ; testé).

6.3. **La chaîne ne consomme pas le flux.** Aucune de ses étapes n'est aléatoire. Une étape future qui tirerait le ferait sous `sous_graine()` (ADR 0007, point 8.1), qui restaure l'état en sortie (mesure F). Invariant testé : l'état du générateur est le même avant et après l'appel de la chaîne.

6.4. **Séquentiel, en R pur.** Ni `parallel`, ni code compilé : l'ADR 0008 n'est pas touché.

### 7. Admissions fermées

7.1. **Recettes** (`MATRICE_RECETTES`) : trois lignes. `oui` sous les lignes et sous les stocks ; `non` sous les agrégats, qui n'ont pas de tête (`incertitude_agregats`).

7.2. **Pondération** (`ADMISSION_PONDERATION`) : une ligne d'étape à `non` (`incertitude_ponderee`). Le bootstrap pondéré reste hors v1 (ADR 0027, point 14.3).

7.3. **`par_annee = TRUE`** : refus propre `incertitude_par_annee`, dans `valider_plan()`. Le positionnement par SMR admet `par_annee` et rend une table ; le refus ne peut donc pas être laissé aux étapes productrices.

7.4. **Méthodes** : constante `ADMISSION_INCERTITUDE` du module `fermeture`, format long, une ligne par valeur de `METHODES_LISSAGE`, `CRITERES_LISSAGE`, `METHODES_POSITIONNEMENT`, `METHODES_FERMETURE` et `VOIES_TABLE_UNIQUE` (quatorze lignes). Complétude testée dans `tests/` (précédent : ADR 0027, point 3.4) : une méthode ajoutée fait échouer le test tant que sa ligne n'est pas écrite. Valeur proposée par la spécification, § 7 : `oui` partout, `combinaison_qx` et `population_regroupee` sous réserve que le test d'équivalence passe. Aucune construction ne levant alors `incertitude_methode_non_admise`, le refus est éprouvé par injection d'une table modifiée (précédent : `ponderation_etape_non_admise`).

« oui » signifie que l'équivalence avec la base tirée est testée, non que la couverture est établie. Une couverture n'a été mesurée que pour `wh_quadratique`, `wh_poisson` sous LAML, `smr`, `denuit_goderniaux` et `kannisto_k1` (spécification, § 3.2). Pour `brass`, `glm_reference`, `kannisto_k2`, `coale_kisker` et la table unique, aucune ne l'est, et la documentation le dit. `combinaison_lx` suppose fermé le cas du point 3.6.

***Mention du 29/12/2026, après le constat de #648 (B76)*** : la liste ci-dessus est dépassée. S'y ajoutent `wh_poisson` à paramètre de lissage déclaré (λ = 1e6 et 1e10), `kannisto_k2` et `coale_kisker` ; `denuit_goderniaux` et `kannisto_k1` sont désormais mesurées par le moteur lui-même. Les quatre fermetures le sont après le lissage quadratique, sous deux lois vraies. `brass`, `glm_reference` et les trois voies de la table unique ne sont toujours pas mesurées.

« Mesurée » ne veut pas dire « atteinte » : ce sont des constats de simulation, propres aux scénarios essayés, et **aucune couverture n'est garantie**. Contre la loi vraie, l'intervalle est souvent sous son niveau aux âges fermés. Source : `docs/recherche/2026-12-29-b76-constat-couverture-actuary.md`, § 4 et 6 ; relevé `b4d1bbb`.

7.5. Chaque refus **atteignable** est éprouvé par `construire_table()` et par `rejouer_fiche()` ; `incertitude_methode_non_admise` l'est par injection (point 7.4).

### 8. Règle des réplications refusées et minimum de réplications

Option recommandée par la spécification (§ 4.2 et § 5 ; D1 à D3), **décidée par le mainteneur le 26/12/2026** (M1241 à M1243).

8.1. **D1.** k réplications refusées sur B. Si **4k ≤ B** : intervalles sur les B − k réplications utiles, avec l'avertissement `incertitude_replications_refusees` dès que k > 0. Comparaison sur entiers ; le niveau n'entre pas dans le seuil.

8.2. **D2.** Si **4k > B** : bornes, erreurs types et leurs erreurs Monte-Carlo à `NA`, état `non_produite`, avertissement `incertitude_sans_bornes`. La construction n'est pas refusée, et `x$table` ne change pas. Grain : la table entière.

8.3. **D3.** `replications` entier de 200 à 100 000, avec au moins 10 réplications au-delà de chaque borne : 200 au niveau 0,90, **400 à 0,95**, 2 000 à 0,99. La documentation conseille 1 000.

8.4. La règle est une fonction déterministe de B, de k et du niveau, écrite une fois dans `fermeture` et testée de part et d'autre de son seuil par le substitut du point 2.2.

### 9. Contenu de l'objet

9.1. **`etapes$incertitude`**, triplet ordinaire ; contenu et types : spécification, § 6.
- `parametres` : `replications`, `niveau`, `unite_tiree`, `type_intervalle`, `type_quantile`, `regle_refus`, `statuts`.
- `resultat$valeurs` : une ligne par ligne de la table avant marge (clés, `age`, `etat`, `qx`), deux bornes, quatre erreurs types et erreurs Monte-Carlo, `etat_incertitude`.
- `resultat$replications` : une ligne (demandées, utiles, refusées, part refusée et ses bornes).
- `resultat$refus` : `module`, `motif`, `nombre` ; zéro ligne admise.
- `diagnostics` : quatre entiers.

Précision à la spécification, § 2 : si un q_x utile vaut 0 ou 1 à un âge à dispersion non nulle, l'erreur type de ln m_x et son erreur Monte-Carlo sont `NA`, et l'état est `ln_intensite_infinie` (remplace `intensite_infinie`). La mention de `sans_dispersion` devient « aucune dispersion entre réplications : valeur fixée par le plan, par la table de référence ou par l'arrondi déclaré ».

9.2. **q_x seul.** Espérances et rentes demandent la fonctionnelle de #531.

9.3. **L'étape ne modifie aucun autre résultat ; elle n'en lit que les valeurs énumérées au point 2.2.** Elle entre dans l'empreinte du résultat comme toute étape.

### 10. Fiche, rejeu, version

10.1. **Aucun champ de fiche nouveau ; `VERSION_FICHE` reste 8.** Les paramètres vivent dans `fiche$plan` ; `graine` et `generateur` existent ; l'unité tirée se lit par les rôles et par l'avertissement. La règle de l'ADR 0011, point 10 (c), n'est pas déclenchée (précédent : ADR 0024, point 12.1). À confirmer au commit de (3b) : `fiche/@noms` identique. Si `coder` constate qu'un champ est nécessaire, il s'arrête.

10.2. **Format du plan** : une étape et deux `double` ; aucune extension de grammaire attendue (*hypothèse*, à mesurer par un aller-retour).

10.3. **`rejouer_fiche()`** est inchangée : elle rejoue le bootstrap entier, pour une durée égale à celle de la construction.

### 11. Voie réservée à #531

11.1. **Dans B75**, la matrice des réplications utiles reste locale à la fonction d'étape. Elle n'est ni rendue, ni dans l'objet, ni dans la fiche.

11.2. **Voie réservée** : la fonction d'étape rendra, hors de l'objet (cinquième élément, comme `fenetres`), la matrice des q_x des réplications utiles (lignes de `valeurs` × réplications utiles), leurs rangs et l'état. L'orchestration la passera en valeur à `calculer_marge()`, puis la libérera. Chaque réplication y reste entière : une rente se calcule réplication par réplication. Taille : 1,8 Mo pour 1 000 réplications et 222 âges, 178 Mo au maximum de 100 000 (*calculé*).

11.3. **Conditions que #531 reprend** : refus si l'état est `non_produite` ; l'intervalle hérite de la condition d'acceptation du plan. C'est pour cette lecture que l'étape précède `marge`.

11.4. #531 code cette voie dans sa branche, avec une annotation du présent ADR et de l'ADR 0024.

### 12. Références et tolérances

12.1. **Deux créations, sur la CI, après visa** ; R1 à R33 inchangées, aucune régénération.
- **R34** : entrée de R30 (stocks à plusieurs contrats par tête), positionnement par SMR de R10, niveau 0,90, 200 réplications.
- **R35** : plan de R18 (lissage quadratique, fermeture), niveau 0,95, 400 réplications, environ 18 refus (*rapporté*).

12.2. **Conditions** : réplications au moins égales au minimum du point 8.3, donc à revoir si D3 change ; aucun paramètre de lissage choisi par optimisation ; références **produites deux fois sur la CI et comparées avant le visa**, les décomptes de réplications étant comparés exactement ; durée ajoutée à la batterie mesurée (environ 2 min, *hypothèse*).

12.3. **Classes de tolérance** (spécification, § 6), clés préfixées `incertitude/` : `optimisation` (1e-3) pour `qx`, les bornes, les erreurs types et leurs erreurs Monte-Carlo ; 1e-14 pour la part refusée, son erreur et les deux masses ; 1e-12 pour sa borne supérieure ; exacte pour `replications` et `niveau`. Aucune clé pour les entiers. Déclaration par annotation de l'ADR 0009 à l'étape (R).

### 13. Invariants à tester, en plus des critères des issues

(i) poids égaux à 1 : exposition et table `identical()` ; (ii) plan de réplication : la chaîne à poids 1 rend la table avant marge, `identical()`, dans les termes du point 3.2 ; (iii) complétude des points 3.2 et 7.4, de la matrice et de l'admission sous pondération ; (iv) préfixe stable, et générateur inchangé par la chaîne ; (v) lignes permutées : intervalles différents sous les lignes, `identical()` sous les stocks ; (vi) erreur ordinaire dans la chaîne : arrêt ; refus d'une variante de fermeture : réplication utile ; (vii) sans l'étape : empreinte du résultat de R1 à R33 identique à chacun des commits (3a-1), (3a-2) et (3b) ; (viii) poids extrêmes : aucune condition venue des restitutions, aucune erreur ordinaire de la chaîne ; (ix) q_x = 0 dans une partie des réplications, et q̃ = 0 dans la table de référence (point 9.1).

## Options écartées

- **Un module `incertitude`.** Une étape de ce module entre deux étapes de `fermeture` romprait l'ordre des modules (ADR 0007, point 5.1). Il faudrait amender la liste des modules de `CLAUDE.md` et `ORDRE_MODULES`, pour une fonction d'étape qui ne ferait qu'appeler la chaîne.
- **La fonction d'étape dans l'orchestration.** Le tirage et les quantiles sont un calcul (ADR 0007, point 3.1).
- **Une seconde copie de la chaîne dans `fermeture`.** Deux aiguillages à tenir d'accord ; toute méthode nouvelle serait à brancher deux fois.
- **Un argument « table seule » dans chaque fonction d'étape.** Un branchement dans quatre modules, et un second chemin que les références n'exercent pas. Le plan de réplication n'ajoute aucune ligne aux modules de la chaîne.
- **Construire sur la base réellement tirée.** L'équivalence est mesurée ; relire et contrôler les données à chaque réplication coûterait plusieurs fois la chaîne.
- **`tete` et les contributions dans `fenetres_exposition`** (lettre de l'ADR 0027, point 14.2). Cet objet sert Kaplan-Meier, qui n'est pas dans la chaîne ; il est libéré après `brut`, les contributions cinq étapes plus tard ; et former `tete` sans l'étape changerait le temps de toute construction.
- **Contributions regroupées par tête et par cellule.** L'identité à poids 1 serait perdue (point 4.6).
- **Ordre canonique des unités, par identifiant.** L'ADR 0027, point 14.2, est accepté ; sans identifiant, seul l'ordre des lignes existe.
- **Tirer tous les poids d'avance, ou une graine par réplication.** B × n entiers en mémoire dans un cas ; une famille de graines à consigner dans l'autre, sans gain.
- **La matrice des réplications dans l'objet.** Jusqu'à 178 Mo dans l'empreinte et les références ; elle se retrouve par rejeu.
- **Régénérer une réplication par son rang** (voie de #531). Il faudrait rejouer le flux jusqu'à ce rang, puis la chaîne, pour ce que la fonction d'étape tient déjà.
- **Une option de l'étape `brut`** (ADR 0005). L'incertitude porte sur la table finale, après fermeture et table unique.
- **Tirage stratifié par segment.** Une tête peut porter plusieurs segments ; l'unité est tirée d'un bloc.
- **Refuser sans identifiant de tête.** Écarté par le mainteneur (M1235).

## Écarts et précisions

- **À la spécification, § 7, point 2.** « Elle ne rejoue ni la sensibilité de la fermeture, ni l'effet de structure » est tenu pour les variantes et pour la structure déclarée. La sensibilité de base et l'effet de structure sur le portefeuille observé restent calculés, puis jetés (point 3.3). Le motif de la spécification, le refus d'une variante compté à tort, est servi. **Écart accepté** par `actuary` à l'examen de fond.
- **À la spécification, § 7, point 6, § 2 et § 6.** Valeurs lues par l'étape (points 2.2 et 9.3) ; état `ln_intensite_infinie` et mention de `sans_dispersion` (point 9.1). La spécification porte deux notes datées.
- **À la spécification, § 2 et § 8.** « Lignes permutées : intervalles différents » ne vaut que sous la recette des lignes (point 5.3, mesure O).
- **À la spécification, § 2 et § 8.** « Une ligne hors période ne change pas les intervalles » ne vaut qu'à ordre inchangé des unités tirées (point 5.1, corrigé le 26/12/2026 ; mesure de `coder`, confirmée par `actuary`). Ranger les unités par leur première observation contributrice ne suffirait pas : sous l'unité tête, l'ordre des observations vient déjà de la première ligne reçue de chaque tête.
- **À l'ADR 0027, point 14.2.** `tete` change de porteur : `contributions_exposition`, non `fenetres_exposition`. Forme, formation et exclusions inchangées. Annotation du même jour, acceptée (M1240).
- **À l'ADR 0007.** Aucun point n'est rouvert : tableau 2.1 et point 5.1 intacts ; le point 2.3 reçoit son premier emploi.

## ADR annotés

Annotations proposées le 26/12/2026, **acceptées le même jour** avec l'ADR (M1240) : ADR 0005 (place du bootstrap), 0007 (points 2.3, 3.1, 5.1, 5.2, 6.3, 8.1), 0009 (R34, R35, classes), 0016 (matrice, seam, propriété de la recette ; et #642), 0024 (rang de `marge`, branche de #531), 0027 (points 14.2 et 14.3). L'ADR 0011 n'est pas annoté : le contrat de la graine est fixé depuis le 06/11/2026 (#61), et aucun champ ni type canonique ne change. L'ADR 0012 le sera à l'étape (4), pour la section du rapport figé, et l'ADR 0022 l'est depuis le 26/12/2026 pour #646 (M1246).

## Conséquences

- **Code** : `R/construire_table.R` (`ETAPES`, `PARAMETRES_ETAPES`, corps de boucle extrait, chaîne, plan de réplication, refus de `valider_plan()`) ; `R/fermeture.R` (fonction d'étape, contrôles, admission, règle des refus) ; `R/exposition.R` (somme unique, `contributions_exposition`, `tete`) ; `R/donnees.R` (trois lignes de matrice, une ligne d'admission, propriété `unite_tiree`) ; `R/rapport.R` en (4). `CLAUDE.md` ne change pas : aucun module nouveau.
- **Ordre des commits** : (3a-1) seam et somme unique ; (3a-2) corps de boucle extrait ; (3b) étape. Les deux premiers ne changent aucun résultat. Avant (3b), un commit propre (#646, M1245) pour `qx_unique_un_avant_fin`, selon l'annotation de l'ADR 0022 du 26/12/2026 (points 1.5 et 13 ; M1246).
- **Contrats partagés** : format du plan (une étape) ; objet résultat (`etapes$incertitude`) ; `MATRICE_RECETTES` (48 → 51 lignes) ; `ADMISSION_PONDERATION` ; `TOLERANCES` ; recette validée ; signature de `calculer_exposition()`.
- **Effet sur les résultats** : aucun attendu sur R1 à R33 (à mesurer à chaque commit). L'étape ne fait refuser aucune construction admise aujourd'hui ; le refus de la question F, commit distinct, n'en refuse que sans fermeture (point 3.6 ; M1246). Une table finale ne change jamais du fait de l'étape.
- **Coût** : environ 40 ms par réplication à 10⁵ têtes, 230 ms sous LAML (*rapporté*) ; temps et mémoire à 10⁵ et 10⁶ têtes à consigner au commit de (3b).
- **Branches suivantes** : `claude/bootstrap-suites` lit les réplications (#531) ; `claude/lissage-suite` écrit une ligne d'admission par méthode nouvelle.
- **Ce que l'ADR ne règle pas** : les formules, les textes et le statut (spécification) ; la section du rapport figé et le constat de couverture (#644) ; la marge par quantile (#531) ; le bootstrap pondéré, celui des projections et celui des p-valeurs (#231, #241) ; le calcul sous `parallel`.

## Points tranchés par le mainteneur (étape P, 26/12/2026)

Réponse (a) à chacun, conforme à la recommandation (*rapporté*).

- **A — accepté, M1240.** Accepter l'ADR et ses annotations : étape `incertitude` dans `fermeture`, chaîne dans l'orchestration, somme dans `exposition`. (a) **oui** (recommandé) ; (b) un module `incertitude`, avec la liste des modules de `CLAUDE.md` à amender.
- **B. D1 — (a), M1241** (point 8.1) : seuil des réplications refusées. (a) **un quart** (recommandé) ; (b) 10 % ; (c) 50 %.
- **C. D2 — (a), M1242** (point 8.2) : au-delà du seuil. (a) **table rendue sans intervalle, avec avertissement** (recommandé) ; (b) construction refusée.
- **D. D3 — (a), M1243** (point 8.3) : minimum au niveau 0,95. (a) **400 exigées, 1 000 conseillées** (recommandé) ; (b) 1 000 exigées.
- **E. D4 — (a), M1244** : corriger les critères 2, 6 et 8 de #643 (spécification, § 9, textes précisés à l'examen de fond). (a) **oui** (recommandé) ; (b) non.
- **F. Table unique dont q^U s'arrondit à 1 avant la fin — (a), M1245**, #646 ; cas sans fermeture : refus aussi, M1246 (point 3.6) : l'erreur de programmation devient le refus nommé `qx_unique_un_avant_fin`. (a) **issue nouvelle, ajoutée à B75, commit propre avant (3b)** (recommandé) ; (b) rattachement à #643 ; (c) rien : une construction admise peut alors s'arrêter sur cette erreur à cause de l'étape facultative.

À savoir : sous le lissage quadratique de 20 à 90 ans, une base modeste peut ne recevoir aucun intervalle (à 12 000 têtes, la construction de R15 est elle-même refusée ; *rapporté*) ; l'intervalle ne couvre ni le biais de lissage, ni le choix de la loi de fermeture (spécification, § 3.2).

Issues : #643, #644 ; #531, #642, #646. Décisions M1233, M1235, M1237, M1240 à M1246. ADR 0005, 0007, 0009, 0011, 0012, 0016, 0017, 0024, 0027. Branche `claude/bootstrap` (B75), PR #645.

## Annotation du 27/12/2026 — points 2.2, 8.2, 10.1, 12.1 et 12.2, « Conséquences » : constat de mise en œuvre (#643, #644)

*Rédigée par `architect` (Opus, sans Fable) le 27/12/2026, après l'étape (4) de `claude/bootstrap` (B75, PR brouillon #645), sur `148535c`. Constat, sans règle nouvelle ni décision du mainteneur. Rien de ce qui précède n'est réécrit.*

**(a) Point 2.2.** L'étape reçoit le critère de lissage, non la méthode de lissage : seul le complément du statut sous LAML en a besoin (*lu*, `calculer_incertitude()` ; écart accepté par `actuary`, *rapporté*).

**(b) Point 8.2, sans intervalle (4k > B).** En plus des grandeurs citées, `masse_min` et `masse_max` sont à `NA`. L'avertissement `incertitude_peu_evenements`, qui décrit l'intervalle, n'est pas émis. `incertitude_unite_contrat` reste émis, avec un texte propre : la part refusée est mesurée sous l'hypothèse de contrats indépendants (*lus*, `bilan_replications()` et `calculer_incertitude()`).

**(c) Point 10.1, confirmé** : `VERSION_FICHE` reste 8, noms de la fiche inchangés (*rapporté*, message de `f4f2c8e`).

**(d) Points 12.1 et 12.2.** R35 compte **17** réplications refusées sur 400, non environ 18, sous la graine de R18 (test de `tests/test_reproductibilite.R`, `c57b1ef` ; nombre confirmé par `actuary`, *rapporté*) ; le seuil est à 100. Durée de cette batterie hors CI : 8 min 19 s, puis 11 min 05 s, soit 2 min 46 s de plus (*rapporté*, même message). R34 et R35 ne sont pas créées : comparaison des deux productions de la CI, puis visa du mainteneur, à venir. ***Mention du même jour*** : productions identiques, visa donné (**M1249**) ; ADR 0009, annotation du 27/12/2026, (d).

**(e) « Conséquences », coût par réplication** sous le lissage quadratique, après réécriture de la somme : **44 ms** à 10⁵ têtes, **594 ms** à 10⁶ (*rapporté*, message de `f4f2c8e`). Le plan (`docs/feuille-de-route.md`, § 1.78) donnait environ 40 ms à 10⁵ têtes et, à 10⁶, 190 à 345 ms pour la seule resommation, la chaîne n'étant pas mesurée : les deux nombres à 10⁶ têtes n'ont pas le même objet.

**Effet sur les résultats** : aucun par la présente annotation.

Issues : #643, #644. Commits `f4f2c8e`, `8b7c2e9`, `c57b1ef`.

## Annotation du 28 décembre 2026 — points 1.3, 9.2 et 11 : la voie réservée à #531 est ouverte (marge par quantile ; ADR 0024 ; M1261 à M1265)

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 28/12/2026, étape (0″) de `claude/bootstrap-suites` (B76, PR brouillon #649), sur `89d0e29`, **avant tout code**. **Statut : acceptée le 28/12/2026 (M1268)** par le mainteneur (*rapporté*), proposée le même jour ; examinée par `actuary-approfondi`, sur `412e422` : fidèle, aucune correction. Fond : `docs/recherche/2026-12-28-b76-specification-531-648-actuary.md`. Rien de ce qui précède n'est réécrit.*

**(a) Point 11.2 — transmission.**
- **Sur demande.** `calculer_incertitude()` reçoit un argument logique, vrai si le plan déclare une marge par quantile (précédent : l'argument `contributions` de `calculer_exposition()`, point 4.1). Sinon, rien de plus n'est formé ni gardé.
- **Contenu.** Elle rend alors un cinquième élément, `repliques` : la matrice `double` des q_x des réplications utiles, sans noms de dimensions, une ligne par ligne de la table avant marge et dans son ordre, une colonne par réplication utile ; `NULL` si aucun intervalle n'est produit.
- **Trajet.** `executer_etape()` la range dans l'état, sous un élément de même nom ajouté à `etat_vide()`, la passe en valeur à `calculer_marge()` avec le bilan `resultat$replications`, puis la libère. `incertitude` et `marge` se suivent : rien d'autre ne s'exécute pendant qu'elle est gardée.
- **Hors de l'objet, de la fiche et des empreintes** (point 11.1 inchangé).
- **Contrôle de forme** par `calculer_marge()` : autant de lignes que la table, autant de colonnes que `bilan$utiles` ; sinon, erreur de programmation.

**(b) Point 11.2 — les rangs ne sont pas transmis.** Ils servaient à désigner une réplication entière, lecture écartée (M1261). Le bilan porte les décomptes.

**(c) Point 11.3 — condition reprise.** Sans intervalle, `marge` refuse (`marge_quantile_sans_intervalle`). La règle « intervalle produit » s'écrit une fois, dans un prédicat du module `fermeture` lu par les deux étapes. La part de la loi bootstrap couverte est restituée en version unilatérale, de p(1 − f) à p(1 − f) + f.

**(d) Point 1.3 — inchangé.** `marge` lit la matrice ; `incertitude` ne lit rien de `marge`. `etapes$incertitude` est `identical()` avec et sans la marge par quantile (testé).

**(e) Point 9.2 — inchangé.** L'étape `incertitude` ne rend que des q_x ; la rente et son quantile sont dans `etapes$marge$resultat$quantile`.

**Coût** : la matrice existe déjà dans la fonction d'étape ; en garder les colonnes utiles en fait une copie, de 1,8 Mo pour 1 000 réplications et 222 âges (*calculé*, point 11.2). Rente par réplication : 0,05 ms (*rapporté*).

***Mention du 29/12/2026, après le code (`80b33f2`, `07eef50`)*** : la transmission est réalisée comme décrit en (a) (*lu*, `calculer_incertitude()`, `executer_etape()`, `calculer_marge()`).
- **(c)** : le prédicat unique est `intervalle_produit()`, qui lit les décomptes du bilan. L'état que le point 11.2 prévoyait de transmettre **ne l'est pas à part** : `calculer_marge()` le déduit du bilan.
- **Hypothèse vérifiée** : R1 à R35 `identical()` avant et après, hors exécution et empreinte du code (*rapporté*, messages des deux commits ; mesure refaite par `audit`).

**Effet sur les résultats** : aucun sur R1 à R35 (*hypothèse*, à mesurer).

Issue : #531. Décisions M1261 à M1265. ADR 0024. Branche `claude/bootstrap-suites` (B76), PR #649.
