---
status: proposed
date: 2026-12-01
---

# Table finale `x$table` : liste nue à axes nommés, assemblée une seule fois par le module `fermeture` (`table_finale()`) dès qu'une étape productrice est au plan ; étape `fermeture`, qui ne produit pas de table construite ; deux sorties nommées (q_x et intensité) ; paramètres de fermeture par segment en vecteurs parallèles ; table évaluée de nature `finale` ; aucun champ de fiche nouveau

*Proposé par `architect-approfondi` le 01/12/2026, à l'étape (0′) de `claude/fermeture` (B46, PR #429, tête `8d43be6`), sur Fable (consultation 1/3 de la branche ; `docs/agents/routage.md`, § 4.1, rédaction d'un ADR d'architecture ; M636, D3). Numéros de ligne relevés à `8d43be6` ; le nom de l'objet fait foi (M77, (b)). Les noms de fonctions, de paramètres, de colonnes et de motifs marqués « indicatif » sont fixés par `coder` sur les spécifications ; les textes de statut et les messages sont visés par `actuary`.*

*Sources : avis de forme P-3 d'`architect-approfondi` (F-a à F-g) et son complément (point d'étape après B45) ; décisions du mainteneur du 01/12/2026, **M648** (D3 (a) révisée, D4 (a), D14 (a), D15 (a), D16 (a)), **M647** (P0 : I1 à I6, A1 à A10), M649, M650, M651 ; M630 (Q8, D8, Q1 + Q4) ; M638 (spécification P-2 d'`actuary-approfondi`, commentaires 7304053261 et 7304421933 de #236) ; lecture amont de `regulatory-approfondi` (commentaire 7305192007 de #236) ; corps des issues #430, #431, #432, #433 et #236. Les avis d'`actuary-approfondi` et de `regulatory-approfondi` sont repris tels que rendus, sans être rejugés sur le fond.*

***Statut : proposé (01/12/2026).*** *À examiner sur le fond par `actuary-approfondi`, puis à accepter par le mainteneur (point de décision P1 du § 1.49 de la feuille de route), avant tout code de #430. Les points que le mainteneur a déjà tranchés (M647, M648) sont rappelés comme tels ; ceux que le présent ADR ajoute ou précise sont repris en fin d'ADR (« Points à trancher par le mainteneur à l'acceptation »).*

## Contexte

### Ce que les décisions antérieures fixent

1. **`x$table` est réservé à la table finale** et vaut `NULL` « tant que le plan ne va pas jusqu'à l'étape `table` » (ADR 0007, points 5.1 et 6.1, et annotation du 11/11/2026, (d) ; ADR 0015, point 5.1 et annotation du 07/11/2026, (c) ; ADR 0017, « Contexte », 2, et point 1.1). L'ADR 0017, point 1.6 (b), écarte « ranger la table construite dans `x$table` » parce que « la table finale suppose la fermeture et l'étape `table` ».
2. **La table construite** est la table de l'étape productrice du plan (`lissage` ou `positionnement`), une au plus par plan, `data.frame` nu dans le `resultat` de cette étape, sélectionnée par la propriété `ETAPES$table_construite`, contrôlée par `table_construite()` et passée **en valeur** aux lecteurs (ADR 0017, points 1.1 à 1.5 et 2.2). Elle ne stocke que `qx` : « aucune colonne `mu` : deux colonnes liées par une identité seraient deux sources qui peuvent diverger » (point 1.3). Chaque producteur garde son vocabulaire d'états (point 1.4).
3. **La fermeture lit la table construite par ce seam**, jamais `etapes$lissage` (ADR 0017, points 7.1 et 7.2). Le point 7.3 laisse ouverte la question : la table fermée devient-elle, pour les lecteurs en aval, une nouvelle table construite ? « Décision du plan de `claude/fermeture` ».
4. **Table évaluée** de l'étape `coherence_regularite` : toujours la table construite, puis les tables de référence en comparaison ; colonne `nature` à deux valeurs, `construite` et `reference` (ADR 0017, point 13 ; `CONTEXT.md`).
5. **Plan sans défaut implicite**, paramètres d'étape au type de base unique et sans attribut (#23), requis quand leur condition est remplie et interdits sinon, la condition portant sur la recette ou sur la valeur d'un paramètre gouvernant de la même étape, chaîne unique (ADR 0007, points 5.1 à 5.4 ; ADR 0016, point 7.3 ; ADR 0017, points 3.2 et 3.3). Précédent des **vecteurs parallèles** plutôt qu'une liste de n-uplets : provenance de k fichiers (ADR 0016, point 8.5 (d)), ordre entre segments (ADR 0017, point 13.2).
6. **Fiche** : `version_fiche` s'incrémente à tout changement de l'ensemble des champs possibles ou des types canoniques de la fiche, au plus une fois par branche (ADR 0011, point 10 (c) ; ADR 0016, point 8.2) ; le lissage n'a ajouté aucun champ, ses paramètres vivant dans `fiche$plan` (ADR 0017, point 6, M415).
7. **Écriture des doubles non finis** par jeton (`NA`, `NaN`, `Inf`, `-Inf`), dans les deux formes de l'écrivain (ADR 0011, points 2.1 et 2.2).
8. **Rapport figé** : liste fermée `SECTIONS_RAPPORT`, aucun calcul, aucun élément de l'objet omis en silence (ADR 0012, points 2.5 et 2.6).
9. **Graphe des modules** : `fermeture` est prévu entre `prospective` et `validation` ; il peut appeler l'amont, et `validation`, `rapport` et l'orchestration peuvent l'appeler (ADR 0007, point 2.1).
10. **Cadre décidé pour la branche** (M630, Q8) : une table à une dimension (âge atteint), une transition, cadre markovien ; contrat de `x$table` **à axes nommés**, un second axe de durée et un identifiant de transition devant pouvoir s'ajouter sans rupture (ADR 0007, point 6.3) ; **deux natures nommées** de la sortie d'intensité (M630, D8) : constante par morceaux sur une grille déclarée, ou analytique.
11. **Décisions du 01/12/2026 sur la forme** (M648) : producteur unique dans le module `fermeture` ; étape `fermeture` après `positionnement`, avant `homogeneite`, sans table construite produite ; préalables `donnees`, `exposition` et une étape productrice ; liste nue à axes nommés ; quatre états ; intensité −log1p(−q), +∞ à ω ; **`x$table` remplie dès qu'une étape productrice est au plan** (D4 (a)) ; table évaluée de nature `finale`, seulement si `fermeture` est au plan (D14 (a)) ; fonction de facteur de rente unique dans `fermeture` (D15 (a)) ; observations en zone fermée dans `etapes$fermeture$resultat` (D16 (a)). Et sur le fond (M647) : A1 (les âges remplacés appartiennent à la plage de la table construite), A2 (cohérence sur toute la table finale), A3 (observations en zone fermée), A4 (provenance de ω et de m_{x_T} obligatoire, en texte libre), A5 (textes fixes par méthode), A6 (l_ω/l_{x_r}), A9 (mention du rapport).

### Ce que le code fait aujourd'hui (*vérifié* à `8d43be6`)

- `x$table` vaut `NULL`, écrit en dur : `list(table = NULL, …)` dans `construire_table()` (`R/construire_table.R:1466` ; `grep -n 'table = NULL' R/construire_table.R`).
- `ETAPES` (`R/construire_table.R:106`) compte neuf étapes — `donnees`, `exposition`, `brut`, `lissage`, `positionnement`, `homogeneite`, `coherence_regularite`, `validation`, `importance_exclusions` — sans `fermeture` ni `table` (`tablexp:::ETAPES$etape`, package installé depuis une copie `git archive HEAD`).
- Il n'existe ni `R/fermeture.R` (`ls R/`) ni dossier `app/` (`ls -d app` : absent) ; `ORDRE_MODULES` prévoit le module (`tests/controles/graphe_modules.R:47-49`). Aucun code de `R/` ne lit `x$table`, hors la section `table_finale` du rapport et l'aplatissement de l'objet (`grep -n 'x\$table\|\$table\b' R/*.R`).
- Les 17 références portent la ligne `table<TAB>NULL<TAB>0` (`grep -c -P '^table\tNULL\t0$' tests/reference/*.tsv` : 1 par fichier, 17 fichiers). Cinq plans ont une étape productrice : R10 et R13 (`positionnement`), R15, R16 et R17 (`lissage`) (ligne `etapes/@noms` de chaque `.tsv`).
- `SECTIONS_RAPPORT` (`R/rapport.R:1998`) : la section `table_finale` est de nature `non_produite`, racine `table`, texte « Table finale et comparaisons : non produites par cette version (chemin table : NULL). » (`:2398`) ; `controler_rapport()` refuse un `table` non `NULL` sous cette nature et tout élément qu'aucune racine ne couvre (`:2611-2622`, motif `rapport_objet_invalide`).
- `calculer_coherence_regularite()` (`R/validation.R:3134`) reçoit la table construite en valeur et écrit `nature = c("construite", rep("reference", …))` (`:3292`).
- `VERSION_FICHE` vaut 6 (`R/rapport.R:91`).
- **Double non fini** : `-log1p(-1)` vaut `Inf` (`identical(-log1p(-1), Inf)` : `TRUE`, R 4.3.3) ; `tablexp:::ecrire_valeurs(c(0, log(2), Inf), forme, "double")` écrit le jeton `Inf` dans les deux formes, « texte » et « empreinte » (`JETONS_NON_FINIS`, `R/rapport.R:516`) ; deux références portent déjà un jeton `Inf`, comparé comme une position de structure : `etapes/brut/resultat/kaplan_meier_sauts/variance_log_survie_cellule` de R6 (ligne 194) et de R14 (ligne 220) (`awk` sur les valeurs des `.tsv` ; `tests/reference/outils_reference.R:1546-1550`).
- **Grammaire du plan** : un plan qui porte une étape `fermeture` à six paramètres en vecteurs parallèles (deux `double` de longueur 2, un `character(0)` explicite, un `character` de longueur 2 dont un texte libre accentué marqué UTF-8) s'écrit par `ecrire_plan()` et se relit par `lire_plan()` à l'identique (`identical` : `TRUE`), sous `LC_ALL=C.UTF-8` et sous `LC_ALL=C` ; une chaîne non ASCII sans codage déclaré est refusée sous la locale C (règle existante, #417). Mesure sur une installation hors du harnais des batteries, qui a émis sous la locale C des avertissements R de conversion non examinés : à remesurer par `coder` sous le harnais.
- **Usage déclaré** (E3.8) : absent du moteur (`grep -n -i 'usage' R/construire_table.R R/rapport.R` : aucune ligne ; `grep -c -i 'best estimate' R/*.R` : 0 partout).

### Ce qui rend la décision nécessaire maintenant

B46 introduit la première table que la construction **rend** et non plus seulement des tables d'étape. Sans décision de forme : (a) chaque lecteur à venir (rapport figé, marge et comparaison E2.17, suivi d'expérience, export CSV, application) devrait savoir s'il lit une table lissée, une table positionnée ou une table fermée, et recoller lui-même la table construite et la zone fermée ; (b) la règle q ↔ intensité (M578, M630) serait appliquée par chaque lecteur ; (c) des paramètres « par segment » (P-2, Q6) entreraient dans le plan sous une forme que ni `PARAMETRES_ETAPES` ni la règle 3.3 de l'ADR 0017 ne décrivent ; (d) la spécification P-2, § 1.6, portait une contradiction (« admise sans fermeture (Q7) » contre « R1 à R17 identiques »), que D4 (a) a levée et dont l'effet sur cinq références doit être borné avant le code. Test de suppression visé : retirer une méthode de fermeture retire une valeur de `methode`, ses paramètres et sa fonction dans `R/fermeture.R`, et ne touche **aucun** lecteur de `x$table` ; retirer l'étape `fermeture` d'un plan laisse une table finale valide.

## Décision

Proposée par `architect-approfondi` le 01/12/2026, sur les décisions du mainteneur du même jour (M647, M648) ; **à accepter par le mainteneur** après l'examen d'`actuary-approfondi`. Chaque point nomme ce qui est déjà décidé (« décidé, Mxxx ») et ce que l'ADR ajoute (« proposé »).

### 1. Table finale : définition et règle de présence

1.1. **Définition.** La *table finale* d'une construction est l'objet `x$table` : la table que la construction rend pour **une transition**, sur **un axe** (l'âge atteint), dans le **cadre markovien** (M630, Q8). Par segment, elle vaut la table construite (ADR 0017, point 1) en deçà de l'âge de raccordement x_r, puis, si le plan déclare une fermeture, la zone fermée jusqu'à l'âge de fin de table ω, avec q_ω = 1. Sans fermeture, elle vaut la table construite, à ses seuls âges.

1.2. **Règle de présence** (décidé, M648, D4 (a)). `x$table` n'est pas `NULL` **si et seulement si** le plan contient une étape productrice, c'est-à-dire une étape dont `ETAPES$table_construite` n'est pas `NA`. Aucun nom d'étape productrice n'est testé. Un plan sans étape productrice (R1 à R9, R11, R12, R14) rend `x$table = NULL`, comme aujourd'hui.

1.3. **Aucune étape `table`** (proposé). L'étape `table` que nomme la liste du point 5.1 de l'ADR 0007 n'est pas créée : elle n'aurait aucun paramètre à déclarer, et D4 (a) lui retire son rôle de condition. La table finale n'est pas le produit d'une étape du plan, mais l'assemblage que l'orchestration demande une fois (point 2).

1.4. **Table finale non fermée.** Sans étape `fermeture`, la table s'arrête au dernier âge de la plage de la table construite : aucun ω, aucun q = 1 ajouté, aucune fermeture implicite. Tous ses âges sont à l'état `estimee` ; `zone_fermee` et `intensite_analytique` valent `NULL` (point 3). Le rapport figé le dit par une mention fixe (point 11.3).

1.5. **Visa.** Toute table finale nouvelle ou modifiée est soumise au mainteneur (`CLAUDE.md`, « Changements de résultats »). Un changement de table construite reste soumis au même visa (M308, M413).

1.6. **Options écartées.** (a) *`x$table` `NULL` sans fermeture* (seconde lecture de P-2, § 1.6) : écartée par D4 (a) ; les lecteurs en aval auraient deux objets à lire selon le plan (table construite ou table finale), et une table positionnée sur une référence complète, qui n'appelle aucune fermeture, ne serait jamais « finale ». (b) *Étape `table` au plan* : une étape sans paramètre, que chaque plan existant devrait ajouter pour obtenir ce que D4 (a) donne déjà. (c) *Table finale dans `etapes$fermeture$resultat`* : `x$table` lui est réservé depuis l'ADR 0007, point 6.1, et un plan sans fermeture n'aurait pas de table finale.

### 2. Producteur unique : `table_finale()`, module `fermeture`

2.1. **Une seule fonction assemble la table finale** (décidé, M648, D3 (a) ; nom indicatif `table_finale()`), interne au module `fermeture` (`R/fermeture.R`, nouveau). Elle reçoit la table construite et sa plage (valeur de `table_construite()`), le `resultat` de l'étape `fermeture` ou `NULL`, le code de transition (`etapes$donnees$parametres$transition`, celui de `fiche$transition_code`) et la segmentation. Elle rend l'objet du point 3 : assemblage des lignes, états (point 4), `etat_construite`, intensité (point 5), `sorties`, `zone_fermee`, `intensite_analytique`. Fonction pure : ni aléa, ni lecture de l'objet hors de ses arguments. Le module `fermeture` porte ainsi la fin de la chaîne de la table : méthodes de fermeture, assemblage de la table finale, facteur de rente (point 10).

2.2. **Un seul appel, par l'orchestration, dès que la table est déterminée** (proposé ; précise F-a). `construire_table()` appelle `table_finale()` une fois : juste après l'étape `fermeture` si elle est au plan, sinon juste après l'étape productrice. La valeur est rangée dans `x$table` à l'assemblage de l'objet, à la place du `NULL` écrit en dur, et passée **en valeur** aux lecteurs qui s'exécutent ensuite (point 9). L'avis de forme écrivait « après la boucle des étapes » : D14 (a) demande que `coherence_regularite`, qui s'exécute dans la boucle, reçoive la table finale ; l'appel est donc avancé, sans autre changement. Aucune colonne n'est ajoutée à `ETAPES` pour cela : il n'existe qu'une étape de fermeture, et son nom n'est connu que de l'orchestration, où le `switch` des étapes le porte déjà.

2.3. **Contrôle du contrat par l'orchestration** (décidé, M648, D3 (a)), sur le modèle de `table_construite()` (`R/construire_table.R:1241`) : une fonction de `R/construire_table.R` (nom indicatif `controler_table_finale()`) vérifie l'objet rendu avant tout lecteur, et toute violation est une **erreur de programmation** (`stop()`, jamais `refuser()`). Invariants contrôlés : (i) liste nue, seul attribut `names`, six noms dans l'ordre du point 3.1 ; (ii) `axes` et `cles` conformes au point 3.2 ; (iii) `valeurs` : `data.frame` nu, colonnes et types du point 3.3, au moins une ligne, aucun `NA` hors `etat_construite` ; (iv) par table (combinaison des clés), âges croissants et contigus ; (v) `qx` fini dans [0, 1] et `intensite` `identical()` à `-log1p(-qx)` ; (vi) états du point 4, dans l'ordre des blocs, et règles de la fin de table ; (vii) lignes `estimee` `identical()` à celles de la table construite (clés, `age`, `qx`, et `etat` recopié dans `etat_construite`) ; (viii) mêmes segments, dans le même ordre, que la table construite ; (ix) `sorties`, `zone_fermee` et `intensite_analytique` cohérents avec la présence d'une fermeture.

2.4. **Aucun autre écrivain.** Aucune fonction d'étape, aucun autre module n'écrit `x$table` ni ne recompose une table finale. Critère mécanique : une seule définition de `table_finale` et un seul appel dans `R/` (`grep`).

2.5. **Options écartées.** (a) *Assemblage dans `R/construire_table.R`* : m = −log1p(−q), les états et l_ω/l_{x_r} sont des calculs de métier, contraires à l'invariant « orchestration seule ». (b) *Assemblage dans `rapport`* : le rendu ne calcule rien (ADR 0012). (c) *Assemblage par chaque producteur* (`lissage`, `positionnement`) : la règle serait écrite deux fois aujourd'hui, une fois de plus par producteur futur ; le test de suppression la condamne. (d) *Module nouveau* (`table`) : un module pour une fonction, `ORDRE_MODULES` à modifier, rien de plus à cacher. (e) *Transmettre la zone fermée hors de l'objet* (précédent des fenêtres, #38) et ne la ranger que dans `x$table` : le `resultat` de l'étape ne contiendrait pas ce qu'elle calcule, et `x$table` ne se recalculerait plus à partir de `x$etapes` (point 8.1).

### 3. Forme de `x$table`

3.1. **Liste nommée nue** (décidé, M648, D3 (a)) : ni classe, ni attribut autre que `names`, ni fonction, ni closure, ni environnement. Six éléments, toujours présents, dans cet ordre : `axes`, `cles`, `valeurs`, `sorties`, `intensite_analytique`, `zone_fermee`. Un élément sans objet vaut `NULL` et garde son nom : la structure (`table/@noms`) ne dépend ni du plan ni des données.

3.2. **`axes` et `cles`.** `axes` (`character`) nomme les colonnes de `valeurs` qui sont les dimensions de la table : `"age"` en v1. `cles` (`character`) nomme les colonnes qui identifient une table : `c("transition", <clés de segmentation du plan, dans l'ordre du champ segmentation>)`. Une « table » est l'ensemble des lignes d'une combinaison des clés. **Règle de lecture** : un lecteur lit les colonnes par leur nom, les dimensions par `axes` et les clés par `cles` ; il ne suppose ni leur nombre ni leur position. C'est ce qui rend compatibles, au sens de l'ADR 0007, point 6.3, l'ajout d'un axe de durée (un nom de plus dans `axes`, une colonne de plus) et celui d'autres transitions (des lignes de plus).

3.3. **`valeurs`** : `data.frame` nu en **format long**, une ligne par (table, âge), colonnes dans cet ordre :

| Colonne | Type | Contenu |
|---|---|---|
| `transition` | `character` | code de transition de la construction (`fiche$transition_code`), constant en v1 |
| clés de segmentation | type et classe de la table construite | segment |
| `age` | `integer` | âge atteint, entier |
| `qx` | `double`, fini, dans [0, 1] | probabilité annuelle de la transition |
| `intensite` (indicatif) | `double`, ≥ 0, `Inf` si et seulement si `qx` vaut 1 | intensité constante sur l'âge, point 5 |
| `etat` | `character` | état de l'âge dans la table finale, point 4 |
| `etat_construite` | `character`, `NA` hors de la plage de la table construite | état du producteur, recopié |

Lignes : tables dans l'ordre des segments de la table construite, âges croissants et contigus dans chaque table. Aucune autre colonne : ni bornes, ni décès, ni exposition, ni valeur construite d'un âge remplacé, qui restent dans les étapes (D16 (a)).

3.4. **`sorties`** : `data.frame` nu, une ligne par sortie restituée, qui nomme ce que le projet d'E2.27, (1), demande à chaque sortie : colonnes (indicatives) `sortie` (nom de la colonne de `valeurs`, ou `intensite_analytique`), `nature` (`probabilite_discrete`, `constante_par_morceaux` ou `analytique`), `pas` (`double`, en années : 1 en v1 ; `NA` pour une sortie analytique), `domaine` (texte), `regle` (règle nommée qui relie la sortie à l'autre) et `statut` (texte de statut au sens d'E2.20). Deux lignes toujours (`qx`, `intensite`), une troisième quand `intensite_analytique` n'est pas `NULL`. Textes fixes du module, visés par `actuary`.

3.5. **`intensite_analytique`** : `NULL`, ou `data.frame` nu en format long, une ligne par (table, paramètre) : clés, `forme` (nom de la forme, par exemple celle de Kannisto), `age_min` et `age_max` (domaine [x_r, ω) de la table), `parametre` (nom), `valeur` (`double`). Ce sont des **paramètres**, sérialisables par l'écrivain de l'objet ; la formule de la forme est un texte fixe du module, cité dans `sorties$regle`. Présent en v1 pour Kannisto seulement (#431), sur [x_r, ω) ; `NULL` sinon.

3.6. **`zone_fermee`** : `NULL` sans fermeture ; sinon `data.frame` nu, une ligne par table : clés, méthode, âge de raccordement x_r, âge de fin de table ω et sa provenance déclarée, bornes de la plage de la table construite, bornes de la plage d'ajustement (`NA` pour une méthode qui n'en a pas), bornes des âges remplacés et des âges extrapolés (`NA` pour un ensemble vide, A9), et **l_ω/l_{x_r}**, produit des (1 − q_x) de x_r à ω − 1, la masse que q_ω = 1 fait mourir en ω (A6). Cet élément rend la table **autoporteuse** : qui ne lit que `x$table` (export, application, suivi) sait ce qui est fermé, par quelle méthode et jusqu'où, sans ouvrir `etapes`. Les grandeurs propres à une méthode restent dans `etapes$fermeture$resultat` (point 8).

3.7. **Options écartées.** (a) *`data.frame` nu seul* : les axes, les clés et la nature des sorties seraient implicites, à deviner par chaque lecteur ; un `data.frame` nu ne porte pas d'attribut de métadonnées sous le contrat de l'ADR 0017, point 1.2. (b) *Classe S3 `table_finale`* : du dispatch sans lecteur qui en profite, et une classe de plus dans l'aplatissement et la lecture sans dispatch. (c) *Format large* (une colonne par segment, ou une matrice âge × segment) : deux segments d'ω différents donneraient des cases sans valeur, et l'ajout d'un axe changerait la forme. (d) *Objet `table_reference`* (colonnes `sexe`, `age`, `qx` de l'ADR 0015, point 2.2) : un segment n'est pas un sexe (ADR 0015, annotation du 07/11/2026, (c)), et l'objet ne porte ni état ni intensité ; la conversion d'une table finale en table de référence est laissée à la branche qui la consomme (« Conséquences »). (e) *Une fonction R pour l'intensité analytique* : ni sérialisable ni comparable, et un environnement capturé entrerait dans l'objet. (f) *`intensite_analytique` en format large* (une colonne par paramètre) : la forme changerait avec la méthode.

### 4. États

4.1. **Vocabulaire commun fermé** (décidé, M648 ; constante du module `fermeture`, nom indicatif `ETATS_TABLE_FINALE`) :

| État | Âges | Valeur |
|---|---|---|
| `estimee` | âges de la plage de la table construite inférieurs à x_r ; tous les âges sans fermeture | celle de la table construite, `identical()` |
| `remplacee` | x_r ≤ âge ≤ dernier âge de la plage de la table construite, âge < ω | celle de la loi de fermeture, à un âge où la table construite avait une valeur |
| `extrapolee` | dernier âge de la plage < âge < ω | celle de la loi de fermeture, au-delà de la plage |
| `fin_de_table` | ω | q_ω = 1, convention déclarée de l'outil (M406, (4e)) |

La **zone fermée** est la réunion des trois derniers états. Les âges remplacés appartiennent à la plage de la table construite, et, sous Kannisto K2, à la plage d'ajustement : ils ne sont ni « au-delà des âges estimés » ni « non estimés » (A1, M647).

4.2. **Ordre et ensembles vides.** Dans chaque table, les états se suivent dans l'ordre du tableau, chaque bloc pouvant être vide (A9) : aucun âge `estimee` si x_r est le premier âge de la plage, aucun âge `remplacee` si x_r suit le dernier âge de la plage, aucun âge `extrapolee` si ω suit immédiatement le dernier âge fermé. Avec une fermeture, exactement une ligne `fin_de_table` par table, la dernière, d'âge ω. Un âge de la table construite supérieur à ω n'entre pas dans la table finale (voir la question (a) pour `actuary`, « Conséquences »).

4.3. **`etat_construite`** recopie l'état du producteur (`ETATS_TABLE_LISSEE`, `ETATS_TABLE_POSITIONNEE`) à tout âge de la plage de la table construite, âges remplacés compris, et vaut `NA` au-delà. Le vocabulaire de chaque producteur n'est pas unifié : l'ADR 0017, point 1.4, tient.

4.4. **Option écartée** : *un seul état, produit de l'état du producteur et de l'état de fermeture* (`observee_remplacee`…) : vocabulaire combinatoire, à étendre à chaque producteur.

### 5. Deux sorties : q_x et intensité

5.1. **Une direction, une fonction.** `qx` est la grandeur première de la table finale. `intensite` en est tirée par la règle unique du moteur, m_x = −log1p(−q_x), force constante sur l'âge entier (ADR 0017, point 1.3 ; `REGLE_FORCE_LISSAGE`), appliquée par `table_finale()` seule. C'est la sortie d'intensité de nature **constante par morceaux**, de pas annuel (M630, D8).

5.2. **Valeur non finie.** `intensite` vaut `Inf` exactement là où `qx` vaut 1 : à ω, par convention, mais aussi à un âge `estimee` dont le producteur rend q = 1 (états `taux_table_egal_un` et `qx_arrondi_un` de la table positionnée, `qx_arrondi_un` de la table lissée). Le contrat ne dit donc pas « +∞ à ω seulement ».

5.3. **Écart à la lettre de l'ADR 0017, point 1.3, pour la table finale seule.** Ce point refuse une colonne `mu` à la table construite, deux colonnes liées par une identité pouvant diverger. Il tient pour la table construite. Pour la table finale, M578 et M630 demandent deux sorties restituées et nommées ; la divergence est exclue par construction : une seule direction (q vers l'intensité), une seule fonction, et l'identité `identical(intensite, -log1p(-qx))` contrôlée par l'orchestration avant tout lecteur (point 2.3 (v)).

5.4. **Intensité analytique** (#431). Sous Kannisto, la loi ajustée définit μ sur [x_r, ω) ; ses paramètres par segment vont dans `intensite_analytique`, et la règle nommée qui la relie à `qx` est q_x = 1 − exp(−(H(x + 1) − H(x))). Sur ces âges, la colonne `intensite` porte la force de cellule ΔH_x à l'aller-retour par q près, comme sous Whittaker-Henderson (b) (ADR 0017, point 1.3) ; les deux natures coexistent et sont nommées dans `sorties`.

5.5. **Écriture de +∞** (statut : *vérifié* pour l'écrivain et pour le format des références, « Contexte » ; *hypothèse à mesurer par `coder`* pour le reste). L'écrivain rend le jeton `Inf` dans ses deux formes et deux références en portent déjà un. Restent à mesurer au commit de #430 : le chemin `table/valeurs/intensite` dans une référence régénérée sur la CI, l'empreinte du résultat, le rendu du jeton par le rapport figé, et l'aller-retour d'un objet lu. La fiche ne porte aucun double non fini : la table finale n'y figure pas, et un paramètre non fini est refusé.

### 6. Étape `fermeture`

6.1. **Place et propriétés** (décidé, M648, D3 (a)). `fermeture` entre dans `ETAPES` après `positionnement` et avant `homogeneite` : c'est le seul rang que permet l'ordre des modules, le module `fermeture` précédant `validation`, qui porte `homogeneite`, `coherence_regularite`, `validation` et `importance_exclusions`. Module `fermeture`, fonction indicative `calculer_fermeture()`, `aleatoire = FALSE`, `table_construite = NA`. Préalables : `donnees` et `exposition` dans `ETAPES$prealable`, et **une étape productrice**, exigée par propriété dans `valider_plan()` (refus indicatif `fermeture_sans_table_construite`, module `construire_table`, sur le modèle de `coherence_sans_table_construite`).

6.2. **Elle ne produit pas de table construite : le point 7.3 de l'ADR 0017 est tranché** (décidé, M648). La table construite reste celle de l'étape productrice pour tous les lecteurs en aval : la validation `lissee` ou `positionnee`, la table de nature `construite` de `coherence_regularite`, le comparateur 3 de l'importance des exclusions. La règle « une seule étape productrice par plan » (ADR 0017, point 2.2) n'est pas touchée. Conséquence de fond, portée par E2.27 et E2.12 à l'étape (0″) : les tests de fidélité aux observations ne couvrent pas la zone fermée ; la cohérence est restituée sur toute la table finale (point 9).

6.3. **Entrées, par le seam existant** (ADR 0017, points 1.5, 7.1 et 7.2) : la table construite et sa plage en valeur ; la table de l'étape `exposition`, pour l'ajustement de Kannisto K2 et pour les observations en zone fermée ; la segmentation ; ses paramètres. Jamais `etapes$lissage` ni `etapes$positionnement`.

6.4. **Sortie.** `etapes$fermeture` porte `parametres`, `resultat` et `diagnostics` (ADR 0007, point 6.1) ; son `resultat` contient les valeurs de la zone fermée (point 8.1), que `table_finale()` assemble. Aucun lecteur ne lit `etapes$fermeture` : la table finale est passée en valeur.

6.5. **Matrice des recettes.** Une ligne `(recette, "fermeture", NA)` à `oui` sous chacune des trois recettes (complétude, ADR 0016, point 5.4). L'exigence propre d'une méthode (l'exposition centrale pour Kannisto K2) est un refus du module, non une ligne de matrice (précédent : ADR 0017, point 4.1).

6.6. **Options écartées.** (a) *La table fermée comme nouvelle table construite* : la validation porterait sur des âges sans observation ou ajustés par une autre loi, sous des degrés de liberté qui ne sont pas ceux du producteur ; et deux étapes productrices contrediraient D9. (b) *Kannisto K2 dans `lissage`* : le lissage n'extrapole pas (D11 de M413), et les méthodes de fermeture seraient réparties sur deux modules (Q12, tranchée par M651). (c) *Une étape par méthode* : contredit « chaque nom d'étape au plus une fois » et le module par famille.

### 7. Paramètres de l'étape et format du plan

7.1. **Aucun défaut, aucune grammaire nouvelle.** Tous les paramètres de `fermeture` sont déclarés ; aucun n'a de valeur par défaut (C5 du § 1.49). Chacun est un vecteur atomique de type de base unique, sans attribut (#23). La grammaire du texte sérialisé (`tablexp plan 1`, ADR 0011, point 6) n'est pas étendue (*vérifié*, « Contexte »).

7.2. **`methode` : une chaîne unique par plan, paramètre gouvernant** (proposé ; **point E à trancher**). `methode` (`character`, chaîne unique) prend une valeur par méthode de fermeture ; ses valeurs distinguent Kannisto K2 et Kannisto K1, pour que la fiche nomme l'estimateur retenu, comme E2.12 le demande. Les paramètres propres à une méthode sont conditionnels à sa valeur par la règle 3.3 de l'ADR 0017, inchangée, qui exige un gouvernant à chaîne unique. Tous les segments d'un plan sont donc fermés par la même méthode ; comparer des méthodes, c'est exécuter plusieurs plans. Le corps de #430 range la méthode parmi les paramètres « par segment » (lecture de Q6 de P-2) : le présent point restreint cette lecture, pour la raison donnée, et le signale.

7.3. **Paramètres par segment : vecteurs parallèles, segments désignés** (proposé ; précise F-g). Tout autre paramètre est un vecteur de longueur k, **un élément par segment déclaré**, aligné sur deux désignateurs (noms indicatifs `cle_sexe` et `cle_segment`, un par rôle de `ROLES_SEGMENTATION`) : `character` de longueur k quand le rôle figure dans le champ `segmentation` du plan, **`character(0)` explicite** sinon. Sans segmentation, k = 1 et les deux désignateurs sont vides. Les segments déclarés, sans doublon, doivent être **exactement** ceux de la table construite : un segment manquant ou un segment déclaré absent des données est un refus, jamais une valeur étendue d'un segment à l'autre. Aucun recyclage : une valeur commune se répète k fois. L'ordre reçu est conservé par la canonisation (précédent des triplets d'ordre, ADR 0017, point 13.2) ; les résultats suivent l'ordre des segments de la table construite, non celui de la déclaration.

7.4. **Paramètres communs à toutes les méthodes**, par segment (noms indicatifs) : `age_raccordement` (x_r, entier en `double`, M246), `age_fin_table` (ω, entier en `double`), `provenance_age_fin_table` (`character`, **texte libre obligatoire**, A4 : ni `NA`, ni vide, ni fait de seuls blancs ; « choix de l'entreprise » est une valeur admise ; restitué tel quel). La provenance de m_{x_T} (Coale-Kisker, #433) suit la même règle. Un texte libre du plan suit la règle des chaînes du moteur (UTF-8 ; chaîne non ASCII sans codage déclaré refusée sous la locale C, #417).

7.5. **Paramètres propres**, conditionnels à `methode`, par segment : la plage d'ajustement en deux vecteurs parallèles (borne inférieure x*, borne supérieure x_max) pour Denuit-Goderniaux et Kannisto ; l'âge pivot, x_T, m_{x_T}, sa provenance et les bornes de la fenêtre de pente pour la procédure de type Coale-Kisker. Leur liste et leurs domaines relèvent des issues #430, #431 et #433.

7.6. **Lieu des contrôles.** Ce qui ne dépend que du plan est contrôlé par `valider_plan()`, avant toute exécution, par la fonction de contrôle du module (nom indicatif `controler_parametres_fermeture()`, qui reçoit aussi la segmentation et la plage de l'étape productrice, comme `controler_parametres_coherence_regularite()`) : longueurs égales, désignateurs, entiers, ω > x_r, x_r dans les bornes permises par la plage, provenance présente. Ce qui dépend des données est un refus du module à l'exécution de l'étape : segments déclarés contre segments de la table construite, valeurs d'entrée hors du domaine de la méthode, exposition absente.

7.7. **Options écartées.** (a) *Liste imbriquée par segment* (`segments = list(list(sexe = "H", …), …)`) : hors de la forme `liste_nommee()` du plan et du type de base unique ; grammaire du texte à étendre ; forme déjà écartée par l'ADR 0016, point 8.5 (d). (b) *Vecteurs dans l'ordre des segments de la table d'exposition, sans désignateur* : cet ordre vient des données ; une permutation affecterait en silence les paramètres d'un segment à un autre, ce qu'un plan ne doit pas permettre. (c) *Désignateur unique à libellé joint* (`"H/actifs"`) : codage nouveau, ambigu dès qu'une modalité contient le séparateur. (d) *Désignateurs conditionnels au champ `segmentation`* (troisième espèce de condition dans `PARAMETRES_ETAPES`) : un mécanisme de plus pour une seule étape ; le vide explicite existe déjà (`ordre_variable`, `exclusions`). À reprendre si `ROLES_SEGMENTATION` s'étend. (e) *Valeur scalaire commune à tous les segments* : contredit Q6 et la pratique de place (x* distinct par sexe, II1291-11 v1.4, p. 15/37, *rapporté* par P-2). (f) *`methode` par segment* : il faudrait un gouvernant vectoriel et des `NA` « sans objet » dans les paramètres propres, soit une quatrième règle de présence ; extension possible plus tard, par annotation, si le besoin est établi.

### 8. Restitutions de l'étape `fermeture`

8.1. **`etapes$fermeture$resultat` porte ce que l'étape calcule**, dont les valeurs de la zone fermée par (segment, âge) — `qx` et état, élément au nom indicatif `ages_fermes` —, que `table_finale()` recopie. `x$table` se recalcule donc à partir de `x$etapes` : critère `identical(x$table, table_finale(…))` sur l'objet rendu. La redondance est assumée et bornée (quelques dizaines de lignes par segment) ; elle est gardée par ce test et par le contrôle du point 2.3.

8.2. **Restitutions communes** (P-2, § 1.1 ; #430) : ajustement par segment (plage d'ajustement et ses grandeurs, paramètres estimés, statut) ; discontinuité au raccordement (q_{x_r}/q_{x_r−1} ; rapport valeur fermée / valeur construite pour un âge remplacé) ; **observations en zone fermée** (décidé, M648, D16 (a) ; A3) : par âge hors ω, D_x, E^c_x, attendus A_x = E^c_x ΔH^f_x et O/A ; par groupe (âges remplacés, âges extrapolés à exposition positive), O, A, O/A et l'intervalle exact de Poisson, la table finale étant tenue pour fixe ; en ω, D et E^c seulement. Rien de cela n'entre dans `x$table`.

8.3. **`parametres`** : paramètres effectifs par segment, textes fixes de forme et d'adéquation de la méthode (A5), références de méthode, statuts. Ce sont des textes du moteur, jamais des champs de l'utilisateur.

8.4. **Variantes et sensibilité** (#432) : e_x, ä_x, part de la zone fermée, variantes déclarées et sensibilité à ω sont restituées dans `etapes$fermeture$resultat`, **jamais dans `x$table`**, qui ne porte qu'une table. La forme de la déclaration des variantes dans le plan n'est pas fixée ici (« Conséquences »).

### 9. Table évaluée de nature `finale`

9.1. **Règle** (décidé, M648, D14 (a) ; A2). L'étape `coherence_regularite` évalue une table de plus, de nature **`finale`**, **si et seulement si l'étape `fermeture` est au plan**. Sans fermeture, la table finale double la table construite, et rien ne change : les restitutions de R15, seule référence qui porte `coherence_regularite`, restent identiques.

9.2. **Seam.** L'orchestration passe la table finale **en valeur** à `calculer_coherence_regularite()` (argument nouveau, `NULL` sans fermeture). L'étape ne lit ni `etapes$fermeture` ni `x`. Dans `parametres$tables`, la ligne de nature `finale` suit celle de nature `construite`, avec `cle = NA`.

9.3. **Portée** (avis d'`actuary-approfondi`, P0, A2 et I3 ; forme à préciser dans sa spécification des tests de #430). La table de nature `finale` est évaluée **sur toute son étendue**, par segment, du premier âge à ω, quelle que soit la `plage_ages` de l'étape, qui continue de borner la table construite et les tables de référence : croissance des taux et des différences premières (Lignes directrices, chap. 4, II.1), ordre déclaré entre segments (II.3) aux âges communs aux deux segments ; chaque ligne porte l'état de l'âge ; aucun verdict. La régularité S_z (III.1) n'est pas étendue à la table de nature `finale`.

9.4. **Option écartée.** *Second calcul de cohérence dans `fermeture`* : deux implémentations de II.1 et II.3 (A2). *Évaluer la nature `finale` dès que `x$table` existe* (D14 (b)) : R15 changerait sans information nouvelle.

### 10. Fonction de facteur de rente

10.1. **Une seule définition, interne au module `fermeture`** (décidé, M648, D15 (a) ; #432). C'est le premier calcul de facteur de rente du package. `validation`, `rapport` et un module de comparaison situé plus haut peuvent l'appeler ; #434 la réutilise sans la copier. Elle accepte une table qui s'arrête à son dernier âge à valeur sans q = 1, la somme s'arrêtant à cet âge (convention R1, I4, M647). Critère mécanique : une seule définition dans `R/` (`grep`).

10.2. **Options écartées.** *`outils`* : sans contenu de métier. *Module de comparaison nouveau* : absent d'`ORDRE_MODULES`, il demanderait un ADR dont #432 dépendrait. Si les calculs de rente s'étoffent (`claude/marge-comparaison`), leur extraction vers un module propre sera un déplacement pur, décidé alors.

### 11. Rapport figé

11.1. **Section `etape_fermeture`** : nature `etape`, étape `fermeture`, racine `etapes/fermeture`, placée immédiatement après `etape_positionnement` (ordre d'`ETAPES`). Une construction sans fermeture y lit « non demandée par le plan » (ADR 0012, point 2.6).

11.2. **Section `table_finale`** : sa nature passe de `non_produite` à `objet`, racine `table`. La règle de présence se lit dans l'objet : `table` `NULL` donne une mention fixe (« non produite : le plan ne contient aucune étape productrice », texte indicatif) ; sinon la section restitue, sans calcul, `axes`, `cles`, `sorties`, `zone_fermee`, `intensite_analytique` et `valeurs` en entier (sa taille ne croît pas avec la base : elle n'entre pas dans `CHEMINS_STRUCTURE_SEULE`). Les comparaisons (E2.17) restent « non produites par cette version », par une mention fixe.

11.3. **Mentions fixes** (textes d'`actuary`, visés ; A9) : table non fermée (point 1.4) ; par segment fermé, la mention d'A9 lue dans `zone_fermee`, avec ses ensembles vides et les mots « plage de la table construite ». **La mention best estimate d'A9 ne peut pas être conditionnée à l'usage déclaré en B46** : le moteur ne porte pas encore cet usage (E3.8, « Contexte »). Proposition : ne pas l'écrire tant qu'E3.8 n'est pas mise en œuvre, et le dire dans la documentation (**point H à trancher**).

11.4. **Option écartée.** *Garder `table_finale` `non_produite` et ajouter une section* : deux sections pour un même chemin, et le contrôle de `controler_rapport()` sur les sections « non produites » refuserait tout objet à étape productrice.

### 12. Fiche, `VERSION_FICHE`, rejeu

12.1. **Aucun champ de fiche nouveau ; `VERSION_FICHE` reste 6** (proposé, tranché avec raison). Les paramètres de la fermeture vivent dans `fiche$plan` (plan canonique), qui suffit au rejeu ; la table finale n'est pas dans la fiche ; les textes de méthode et les paramètres effectifs sont dans `etapes$fermeture$parametres`. L'ensemble des champs possibles et les types canoniques de la fiche ne changent pas : la règle de l'ADR 0011, point 10 (c), et de l'ADR 0016, point 8.2, n'est pas déclenchée (précédent : ADR 0017, point 6, M415). Ce qui la déclencherait : un champ conditionnel de la fiche pour la fermeture (analogue de `hypotheses_brut`), que le présent ADR n'introduit pas. À confirmer par la mesure au commit de #430 (`fiche/@noms` et `fiche/version_fiche` identiques dans R1 à R17) ; si `coder` constate qu'un champ est nécessaire, il s'arrête et le signale.

12.2. **Zone fermée « marquée dans la fiche »** (projet d'E2.27, (2)). La fiche la marque par son plan : méthode, x_r et ω par segment, et plage de l'étape productrice, déterminent la zone fermée sans calcul. Si `actuary` juge à l'étape (0″) qu'E2.27 demande un champ propre, le point 12.1 est rouvert avant le code.

12.3. **Rejeu.** Signatures de `construire_table()` et de `rejouer_fiche()` inchangées. Le rejeu d'une fiche fermée est `identical` hors `execution` (C6). `fiche$empreintes$resultat` couvre `x$table`, qui entre dans l'aplatissement de l'objet.

### 13. Graphe des modules

Arêtes nouvelles, toutes conformes à `APPELS_AUTORISES` : `fermeture` → `outils`, `donnees`, `exposition` et, selon les briques réemployées, `brut`, `lissage` ou `positionnement` ; `construire_table` → `fermeture` ; `validation` → `fermeture` et `rapport` → `fermeture` ne naissent qu'avec un appel du facteur de rente. `fermeture` n'appelle ni `validation` ni `rapport`. `ORDRE_MODULES` et le tableau 2.1 de l'ADR 0007 ne changent pas.

### 14. Tests qui protègent la décision

Contrat : chaque invariant du point 2.3 violé seul lève l'erreur de programmation ; valeurs `estimee` `identical()` à la table construite ; `intensite` `identical()` à `-log1p(-qx)` ; q = 1 et `Inf` à ω ; états contigus, blocs vides compris ; `identical(x$table, table_finale(…))` sur l'objet rendu. Présence : `x$table` `NULL` sans étape productrice ; non `NULL`, tout `estimee`, `zone_fermee` et `intensite_analytique` `NULL` sans fermeture. Plan : un refus par paramètre manquant, provenance de ω comprise ; un refus par contrainte violée ; segment manquant et segment en trop refusés ; aucun recyclage ; aller-retour `lire_plan(ecrire_plan(p))` d'un plan fermé, sous `LC_ALL=C` compris ; `valider_plan(canoniser_plan(p))`. Seams : `coherence_regularite` identique sans fermeture (R15) ; table de nature `finale` présente avec fermeture. Unicité : `table_finale` et la fonction de facteur de rente définies une fois (`grep`). Graphe : `Rscript tests/controles/graphe_modules.R`. Rapport : concordance des sections `etape` avec `ETAPES$etape` ; rendu d'un objet fermé, d'un objet non fermé et d'un objet sans table. Règle des témoins (C7 du § 1.49) : un témoin positif échoue sur l'état antérieur, un témoin négatif sur la mutation qui lui est désignée.

### 15. Motifs de refus nouveaux (indicatifs ; messages visés par `actuary`)

| Motif | Module | Condition |
|---|---|---|
| `fermeture_sans_table_construite` | `construire_table` | `fermeture` au plan sans étape productrice (point 6.1) |
| motifs de forme et de domaine des paramètres | `fermeture`, levés dans `valider_plan()` | longueurs inégales, désignateur mal formé ou en doublon, ω non entier, ω ≤ x_r, x_r hors des bornes permises, provenance absente (point 7.6) |
| segments déclarés différents de ceux de la table construite | `fermeture`, à l'exécution | segment manquant ou segment déclaré absent (point 7.3) |
| refus propres aux méthodes | `fermeture` | P-2, § 1.2 à 1.4 ; issues #430, #431, #433 |

Refus existants réemployés : `parametre_manquant`, `parametre_inattendu`, `etape_prealable_manquante` ; `etape_inconnue` et `etapes_hors_ordre`, dont les messages changent (ils listent `ETAPES$etape`).

## Options écartées

Les options propres à chaque point sont dans la « Décision » (1.6, 2.5, 3.7, 4.4, 6.6, 7.7, 9.4, 10.2, 11.4). Options d'ensemble :

- **Annotations seules, sans ADR** : la table finale est un contrat partagé nouveau (« objet résultat »), lu par des branches à venir (marge et comparaison, suivi d'expérience, export, application) ; quatre ADR acceptés la renvoyaient à une étape `table` qui ne sera pas créée. Une décision de cette portée se cite par un numéro.
- **Reporter le contrat à la branche multi-transitions** (axe de durée, plusieurs transitions) : M630, Q8, demande l'inverse — fixer maintenant un contrat à axes nommés pour que ces ajouts ne le rompent pas.
- **Deux objets, `x$table` (probabilités) et `x$intensites`** : deux champs de premier niveau liés par une identité, deux sections de rapport, et la règle qui les relie écrite hors de l'un et de l'autre.

## ADR remplacés en partie ou rouverts

Le texte des ADR cités n'est pas réécrit ; les annotations datées du 01/12/2026 sont écrites dans le même passage et prennent effet à l'acceptation du présent ADR.

- **ADR 0017, point 1.6 (b)** (rouvert par D4 (a)) : « ranger la table construite dans `x$table` » reste écarté pour l'**objet** table construite, qui garde son lieu, ses colonnes propres et son contrat ; ce qui est rouvert est sa raison, « la table finale suppose la fermeture et l'étape `table` » : la table finale existe dès qu'une étape productrice est au plan, et recopie alors les colonnes communes de la table construite. **Point 1.1** : la parenthèse « `NULL` jusqu'à l'étape `table` » ne tient plus. **Point 1.3** : tenu pour la table construite ; écart assumé pour la table finale (point 5.3). **Point 7.3** : tranché (point 6.2). **Point 11.2** : remplacé (point 11.2). **Point 13** : nature `finale` ajoutée (point 9), et la `plage_ages` de l'étape ne borne pas la table de nature `finale`.
- **ADR 0007, point 5.1** : `table` sort de la liste des étapes (point 1.3) ; `fermeture` y garde sa place. **Point 6.1 et annotation du 11/11/2026, (d)** (rouverts par D4 (a)) : « `NULL` tant que le plan ne va pas jusqu'à l'étape `table` » devient la règle du point 1.2 ; la forme de `table` est celle du point 3. **Point 6.3** : appliqué — le contrat à axes nommés est ce qui rend les ajouts compatibles.
- **ADR 0015, point 5.1 et annotation du 07/11/2026, (c)** : même formule sur l'étape `table`, même remplacement ; « le passage aux colonnes de 2.2 appartient à la future étape `table` » devient sans objet (point 3.7 (d)). La règle « une table de référence n'est jamais rangée dans `table` » tient.
- **ADR 0012, point 2.6** : une section de plus (`etape_fermeture`), nature de `table_finale` changée (point 11) ; aucune règle de rendu ne change.
- **ADR 0003, point 1** : étendu, non contredit (transition ou état ; deux sorties, deux natures d'intensité ; M630).
- **ADR 0011** : aucun point remplacé ; la grammaire et les versions ne changent pas (points 7.1 et 12.1) ; annotation de constat.
- **ADR 0009, point 1.3** (« `table` (`NULL` tant que l'étape `table` n'existe pas) ») : la comparaison valeur par valeur de `table` s'applique telle quelle ; les classes de tolérance des chemins nouveaux sont à déclarer par annotation à la régénération (R1) (« Conséquences »). Non annoté dans ce passage.

Aucun invariant de `CLAUDE.md`, « Architecture », n'est touché : point d'entrée unique et signatures inchangés ; toute la logique dans le package ; orchestration seule dans `R/construire_table.R` ; graphe conforme ; R de base seul.

## Conséquences

- **Fichiers** (par B46, après acceptation, dans l'ordre du § 1.49) : `R/fermeture.R` (nouveau : `calculer_fermeture()`, `controler_parametres_fermeture()`, `table_finale()`, `ETATS_TABLE_FINALE`, textes fixes, puis facteur de rente) ; `R/construire_table.R` (`ETAPES`, `PARAMETRES_ETAPES`, `valider_plan()`, appel de l'étape, appel unique de `table_finale()`, contrôle du contrat, `x$table`) ; `R/donnees.R` (`MATRICE_RECETTES`) ; `R/validation.R` (`calculer_coherence_regularite()`, nature `finale`) ; `R/rapport.R` (`SECTIONS_RAPPORT`, mentions) ; tests ; `tests/concordance_attente.csv` ; `tests/reference/` (régénérations (R1) et (R2), sur la CI, par la session). `docs/exigences.md` (E2.27, E2.12) à l'étape (0″) ; `docs/latex/` par `docwriter` en fin de branche.
- **Contrats partagés touchés** (`docs/agents/routage.md`, § 4.2) : objet résultat lu par l'application et le rapport figé (`x$table` non `NULL`, étape nouvelle) ; format du plan (étape et paramètres nouveaux, convention des vecteurs parallèles par segment) ; critère de non-régression (chemins `table/…`, références nouvelles). Signature de `construire_table()`, catalogue des rôles, format de la fiche : inchangés.
- **Effet sur les résultats : aucun par le présent ADR**, qui ne modifie aucun code. Par B46 (*hypothèses*, à mesurer à chaque commit) :
  - R1 à R9, R11, R12 et R14 (aucune étape productrice, *vérifié*) : identiques au bit, hors l'en-tête de l'empreinte du code ;
  - R10, R13, R15, R16 et R17 : la ligne `table<TAB>NULL<TAB>0` est remplacée par les chemins `table/…` d'une table finale non fermée ; l'en-tête de l'empreinte du résultat change ; **aucune valeur de table construite, aucun verdict, aucune restitution d'étape ne change** ; tableau avant / après **visé par le mainteneur** (tables finales) ;
  - références nouvelles R18 (lissage puis Denuit-Goderniaux), R19 (Kannisto K2), R20 éventuelle (procédure de type Coale-Kisker), sous visa du mainteneur ; elles seules portent une table de nature `finale` dans `coherence_regularite` ;
  - HTML du rapport figé de toutes les constructions (une section de plus, section `table_finale` changée) : ce n'est pas une grandeur de référence (précédent : ADR 0012, annotation du 11/11/2026) ;
  - messages des refus `etape_inconnue` et `etapes_hors_ordre` ; `EMPREINTE_CODE` à chaque commit `moteur:`.
  Une valeur de table construite ou un verdict de R1 à R17 qui changerait est une régression : arrêt (point de décision P4 du § 1.49).
- **Classes de tolérance** (ADR 0009) : les chemins `double` nouveaux (`table/valeurs/qx`, `table/valeurs/intensite`, `table/zone_fermee/…`, `table/intensite_analytique/valeur`, chemins de `etapes/fermeture`) demandent une clé de `TOLERANCES`. `table/valeurs/qx` recopie le `qx` de la table construite : sa classe ne peut pas être plus stricte que celle de ce chemin. À déclarer par annotation de l'ADR 0009 à la régénération (R1), sur l'avis d'`actuary`.
- **Questions pour `actuary-approfondi`** (examen de fond du présent ADR ; elles ne relancent pas `coder`) :
  - (a) ω inférieur ou égal au dernier âge de la plage de la table construite : admis (les âges construits au-delà de ω sortent de la table finale) ou refusé ? La spécification ne refuse que ω ≤ x_r ; le contrat tient dans les deux cas (point 4.2) ;
  - (b) forme de la table de nature `finale` (point 9.3) : étendue complète, II.1 et II.3 seuls, S_z absent — confirmation, et sort des lignes de régularité (absentes ou à l'état `sans_objet`) ;
  - (c) observations en zone fermée quand l'exposition centrale n'existe pas (recette `agregats` à exposition initiale seule) ou sous `par_annee` : refus, ou état « non calculable » restitué ;
  - (d) classe de tolérance de `intensite` près de q = 1, où −log1p(−q) amplifie l'erreur relative de q ;
  - (e) `methode` unique par plan (point 7.2) : restriction acceptable en v1 ?
  - (f) états du producteur exclus de l'ajustement d'une fermeture (`interpolee`, `qx_arrondi_un`, `taux_table_egal_un` ; ADR 0017, point 7.2) ;
  - (g) « marquée dans la fiche » (point 12.2) : le plan y suffit-il ?
  - (h) textes de `sorties` (nature, règle, statut) et mention de la table non fermée.
- **Ce que l'ADR ne règle pas** : les formules, statuts et refus des méthodes (P-2 ; #430, #431, #433) ; le texte d'E2.27 et d'E2.12 (étape (0″)) ; la **déclaration des variantes** de #432 dans le plan — à fixer par annotation du présent ADR avant le code de l'étape (4), dans la même grammaire (vecteurs atomiques parallèles, aucune liste imbriquée), en pesant l'autre voie, « une variante est un autre plan » (`CONTEXT.md`, « Plan de construction ») ; la place de la **marge** par rapport à `x$table` (table finale avant ou après marge ; plan de `claude/marge-comparaison`) ; la **conversion d'une table finale en objet `table_reference`** (réemploi, suivi d'expérience) ; l'**export CSV et xlsx à en-tête** d'E3.5, que M93 a reporté « à la première branche qui produit une table finale » et qui n'est pas au périmètre de B46 (**point J à trancher**) ; l'usage déclaré (E3.8) ; l'axe de durée, les transitions multiples et le cadre semi-markovien (M630, Q2 + Q3) ; les chocs (I6).
- **Vocabulaire** : `CONTEXT.md`, « Table finale », « État d'un âge de la table finale », « Zone fermée » (corrigée, A1), « Âge de raccordement », « Plage d'ajustement », « Intensité », « Table évaluée » (nature `finale`) ; précisions de « Plan de construction », « Table construite », « Table positionnée », « Cohérence des taux », « Âge de fin de table ».

## Points à trancher par le mainteneur à l'acceptation

A. **Définition, règle de présence, absence d'étape `table`** (point 1) : D4 (a) déjà rendue ; **retrait de l'étape `table`** de la liste de l'ADR 0007 : retenu ? (Recommandation : oui.)

B. **Producteur et appel** (point 2) : `table_finale()` dans `fermeture`, appelée une fois dès que la table est déterminée (et non après la boucle), contrat contrôlé par l'orchestration : retenu ? (Recommandation : oui.)

C. **Forme** (points 3 à 5) : six éléments toujours présents ; `valeurs` en format long ; `sorties` ; `intensite_analytique` en format long de paramètres ; `zone_fermee` autoporteuse ; `Inf` là où q = 1 : retenu ? (Recommandation : oui.)

D. **Étape** (points 6 et 8) : valeurs de la zone fermée dans `etapes$fermeture$resultat` et recopiées dans `x$table`, redondance gardée par un test d'identité : retenu ? (Recommandation : oui ; l'autre voie est l'option 2.5 (e).)

E. **`methode` unique par plan** (point 7.2), ou méthode par segment (option 7.7 (f)) ? (Recommandation : unique en v1, après l'avis d'`actuary-approfondi` sur la question (e).)

F. **Paramètres par segment** (points 7.3 à 7.6) : vecteurs parallèles, désignateurs à vide explicite, segments exactement ceux de la table construite, aucun recyclage : retenu ? (Recommandation : oui.)

G. **Table évaluée de nature `finale`** (point 9) : D14 (a) déjà rendue ; étendue complète de la table, II.1 et II.3, sans S_z : retenu, sous l'avis d'`actuary-approfondi` (question (b)) ? (Recommandation : oui.)

H. **Mention best estimate d'A9** (point 11.3) : (a) omise en B46, faute d'usage déclaré dans le moteur, et écart documenté jusqu'à E3.8 ; (b) écrite sans condition ; (c) E3.8 avancée dans B46, ce qui ajoute une issue au périmètre. (Recommandation : (a), après une consultation brève de `regulatory`.)

I. **`VERSION_FICHE` reste 6** (point 12) : retenu ? (Recommandation : oui, sous la mesure du point 12.1 et la question (g).)

J. **Export CSV et xlsx à en-tête** (M93 ; E3.5) : (a) issue nouvelle, hors B46, rattachée à une branche à désigner ; (b) ajout au périmètre de B46. (Recommandation : (a) ; B46 porte déjà cinq issues.)

K. **Annotations du 01/12/2026** des ADR 0003, 0007, 0011, 0012, 0015 et 0017, écrites dans ce passage sous réserve de l'acceptation : accord ? (Recommandation : oui ; l'annotation de l'ADR 0015 n'était pas au plan du § 1.49, elle est exigée par le point 5.1 de cet ADR, que D4 (a) rouvre.)

Issues : #430, #431, #432, #433, #236 ; #434 (réemploi du facteur de rente), #417 (chaînes non ASCII), #132 (convention de versement des rentes). Décisions : M630, M636, M638, M646 à M651. Branche `claude/fermeture`, PR #429.
