---
status: accepted
date: 2026-10-17
---

# Références de non-régression : un fichier texte aplati par plan de référence (une ligne par vecteur, doubles en `%.17g`, structure contrôlée à part), tolérance déclarée par grandeur, produites par le workflow `references.yml` sur la plateforme de référence et commitées par la seule session principale après visa

*Statut : `proposed`, en attente de la décision du mainteneur sur les points de la liste « Points soumis au mainteneur » en fin d'ADR. Rédigé par `architect-approfondi` sur Fable (`docs/agents/routage.md`, § 4.1.3 : ADR d'architecture ; première des trois consultations Fable de la branche `claude/taux-bruts-non-regression`, § 5.2), d'après l'avis de tolérance d'`actuary` (issue #14, commentaire 6235182191, partie B) et la décision M50 (Q6). Il fixe le contrat partagé « critère de non-régression » (`docs/agents/routage.md`, § 4.2).*

## Contexte

**Règles déjà posées.**

- `CLAUDE.md`, « Changements de résultats et reproductibilité », et E4.7 : les références de non-régression sont produites **sur la CI seule** (workflow de régénération, `ubuntu`, R 4.3.3, BLAS et LAPACK de référence monothread, plateforme consignée dans le message du commit de référence), **jamais sur un poste**, régénérées **après visa** par la **session principale** (jamais par un agent ni un workflow), et comparées **valeur par valeur, à tolérance, structure contrôlée à part**. Tout changement d'un résultat passe par le tableau avant / après et le visa.
- ADR 0005, point 8 : un plan de référence par méthode de la v1.
- ADR 0007 : `execution` est hors de toute comparaison (point 6.1) ; représentation textuelle canonique des données, doubles en `%.17g`, chaînes UTF-8 échappées, `NA` distingué de la chaîne « NA » (point 9.3) ; la batterie `tests/test_reproductibilite.R` compare « aux références de non-régression à partir de la deuxième branche » (point 11.1) ; le format de sérialisation de la fiche est **reporté** à la branche `claude/fiche-rapport`, avec des contraintes (point 12.2 : texte lisible, aller-retour identique, aucune évaluation de code à l'import, R de base, versionné).
- ADR 0008, point 8 : invariants du workflow de régénération (`workflow_dispatch` seul, `permissions: contents: read`, aucun secret, même `image@empreinte` et même script de plateforme en mode strict que « Tests (R 4.3.3) », checkout jetable, artefact avec les références, leurs MD5 et l'identifiant de plateforme, commit par la session principale après visa) ; le fichier du workflow entre sur `main` par un **correctif rapide** avant son premier déclenchement ; les modes du workflow, la tolérance et le format sont « réglés à la deuxième branche ». Annotation du 16/10/2026 (M47) : l'identifiant de plateforme de référence (image épinglée suivie de la bascule `update-alternatives` vers `libblas3` et `liblapack3` 3.10.0-2ubuntu1, R 4.3.3, BLAS et LAPACK Netlib 3.10.0, monothread) ; la réserve sur la `libm` de la glibc (variantes d'`exp`, `log` et `pow` selon le processeur, modèle qui varie d'une exécution à l'autre) reste **ouverte, non mesurée**.
- Décision M50 (Q6, 17/10/2026) : l'entrée des références est un jeu **tiré par `simuler_portefeuille()` à graine fixée**, son empreinte des données étant la **première grandeur de référence** ; les jeux simulés versionnés sous `inst/extdata/` sont renvoyés à `claude/simulateur-formes`.
- Issue #17 : périmètre et critères d'acceptation ; issue #14 (critère) : « un plan sans étape `brut` donne un objet `identical` (hors `execution`) à celui de `f9ab269` », mesuré ponctuellement par `coder`, `audit` et `actuary` (message du commit `125f3a3` : 6, 9 et 6 plans, toutes les comparaisons `TRUE`) et dont la **comparaison permanente est renvoyée aux références** (avis d'`actuary` sur #14, Q1 ; `tests/test_reproductibilite.R`, l. 195-196).

**Avis de tolérance d'`actuary`** (#14, commentaire 6235182191, partie B), repris tel quel au point 3 : égalité exacte si `identical` ; sinon deux valeurs finies non nulles de même signe avec |a − b| ≤ tol · max(|a|, |b|) ; nombre de lignes, clés et position des `NA` : structure, exacte ; empreinte des données **comparée en premier** ; entiers, chaînes, états, codes, plan, rôles, hypothèses : exacte ; `exposition_centrale`, compléments, `exposition_initiale`, `taux` : **1e-14** ; bornes, `probabilite` et ses bornes : **1e-12** ; `fiche$versions`, `fiche$plateforme`, `execution` : hors comparaison, écrits en en-tête ; la comparaison imprime l'**écart relatif maximal observé par grandeur** ; plans R1 à R6 ; jeu recommandé (Gompertz-Makeham A = 2e-4, B = 2,5e-5, c = 1,1, facteurs H 1 et F 0,6, rachat constant 0,05 ; n = 10^5, p_H = 0,5, âges 20 à 75, origine 2005-01-01, période 2015-01-01 → 2024-12-31, graine 20261016).

**État du dépôt** (branche `claude/taux-bruts-non-regression` à `3c8f21b`, *vérifié*) : `tests/reference/` n'existe pas ; `.github/workflows/` ne contient que `ci.yml` ; `tests/test_reproductibilite.R` compare par `identical()` deux exécutions d'un même commit (même processus, autre processus, rejeu de la fiche) et vérifie l'invariance du plan sans `brut` pour R1 et R4 (l. 195-214), sans aucune comparaison à un état antérieur ; `tests/controles/identite_batteries.R` contrôle déjà que toutes les valeurs `image:` et `TABLEXP_IMAGE:` de **tous** les fichiers `.github/workflows/*.yml` forment une chaîne unique (contrôle 3, l. 156-166), mais ne lit pas les blocs `run: |` multilignes (limite déclarée en en-tête) ; `tests/harnais.R` offre `proche(a, b, rel, abs)` avec la règle |a − b| ≤ abs + rel · |b|, qui n'est pas la règle symétrique d'`actuary` ; `R/rapport.R` porte `colonne_canonique()` (type canonique et octets d'une colonne, ADR 0007, point 9.3) et `empreinte_donnees()`.

**Mesures de la session** (17/10/2026, R 4.3.3 (2024-02-29), Linux x86_64, conteneur de la session cloud — BLAS 3.12.0, **hors plateforme de référence** ; package installé depuis `3c8f21b` dans une bibliothèque temporaire ; scripts du bloc-notes de la session, `structure.R`, `plans.R`, `rt.R`) :

- objet retourné pour R1 : champs `table` (`NULL`), `etapes` (`donnees`, `exposition`, `brut`), `avertissements`, `fiche` (27 champs, `hypotheses_brut` en dernier), `execution` ; `fiche$versions` = `tablexp 0.0.0.9000`, `R version 4.3.3 (2024-02-29)` ; `fiche$plateforme` = `sysname`, `release`, `machine`, `blas`, `lapack` ; `execution` = `debut` (`POSIXct`), `duree_secondes`, `session` (R, plateforme, système, locale, paquets attachés) ;
- **tables de lignes** de l'étape `donnees` : `lignes_conservees` (100 000 × 7, qui porte l'attribut `simulation` hérité du jeu simulé), `numeros_conserves` (100 000), `lignes_exclues` (liste vide), `observations` (100 000 × 8 ; × 9 sous R5), `observation_des_lignes` (100 000) ; toutes de types `integer`, `Date` et `character` ; `object.size` de l'objet R1 : 10,7 Mo ; MD5 de la représentation canonique d'`observations` (100 000 × 8, par `colonne_canonique()`) : 0,39 s ;
- **hors ces tables, hors `execution`, `fiche$versions` et `fiche$plateforme`** : R1 167 vecteurs / 5 241 valeurs ; R2 164 / 2 578 ; R3 167 / 5 249 ; R4 155 / 34 544 (1 490 cellules) ; R5 167 / 5 241 ; aucun facteur ; aucun attribut hors `names`, `class`, `row.names` ; les doubles de R4 écrits en `%.17g` pèsent 290 476 octets ;
- simulation (n = 10^5, graine 20261016) : 0,21 s ; construction R1 à R5 : 1,0 à 1,8 s chacune ; R1 : 149 cellules, 4 228 décès ; R2 : 75 cellules, 4 086 ; R3 : 149, 4 228 ; R4 : 1 490, 4 228 ; R5 (en cours → racheté, unité `contrat`) : 149 cellules, 25 312 rachats ;
- **empreinte des données** du jeu (graine 20261016, n = 10^5) : `f3519cc1b73ab0d1fcc6ad89dc6d595c`, identique pour les cinq plans (mêmes rôles, mêmes données) ;
- **aller-retour `%.17g`** sur les 19 370 doubles des tables `poisson` et `exposition` de R4 : `NA` appariés, valeurs finies identiques au bit près (`TRUE`, `TRUE`) ;
- **ancrage** : `git diff --stat f9ab269 3c8f21b -- R/donnees.R R/exposition.R R/simulation.R R/outils.R` est **vide** ; les seuls fichiers de `R/` modifiés depuis `f9ab269` sont `R/brut.R` (créé), `R/construire_table.R` et `R/rapport.R` (commit `125f3a3`).

**Ce qui rend la décision nécessaire maintenant.** Les premières références doivent naître dans cette branche, après #14, #15 et #16, sur la plateforme de référence fixée par l'ADR 0008 ; le code qui les produit, les compare et les protège (workflow, batterie, témoins, contrôle d'identité) doit être écrit avant. Le critère de non-régression est un **contrat partagé** : toute branche ultérieure qui change un résultat sera jugée contre lui.

## Décision

Proposée par `architect-approfondi` le 17/10/2026 ; les points 3.3 et 3.4 reprennent l'avis d'`actuary` ; le point 4.1 reprend M50 (Q6) ; la décision du mainteneur est attendue sur la liste en fin d'ADR.

### 1. Ce qu'est une référence : périmètre des grandeurs

1.1. **Une référence est l'aplatissement de l'objet `construction`** retourné par `construire_table()` pour **un plan de référence** (point 4) sur **le jeu d'entrée de référence** (point 4.1), **moins** trois champs : `execution` (ADR 0007, point 6.1 : hors de toute comparaison), `fiche$versions` et `fiche$plateforme` (métadonnées, écrites dans l'en-tête du fichier, point 2.2, et jamais comparées). `fiche$version_fiche` reste comparé (c'est un contrat, pas une métadonnée).

1.2. **Les tables de lignes de l'étape `donnees` sont résumées, non recopiées** : `etapes/donnees/resultat/lignes_conservees`, `numeros_conserves`, `lignes_exclues`, `observations` et `observation_des_lignes` (liste fermée `RESUMES_PAR_EMPREINTE`, constante de l'outillage) sont remplacées chacune par **deux grandeurs** : le **nombre de lignes** (entier, exact) et l'**empreinte MD5** (chaîne, exacte) de leur représentation canonique — colonnes dans l'ordre de la table, chacune écrite par `tablexp:::colonne_canonique()` (ADR 0007, point 9.3 ; `:::` admis dans `tests/`, ADR 0007, point 11.3), précédée de la ligne `#<nom><TAB><type>`, dans un fichier temporaire passé à `tools::md5sum()` ; pour une liste (`lignes_exclues`), l'empreinte porte sur ses éléments dans l'ordre, chacun traité comme ci-dessus, précédé de son nom. Les attributs autres que `names`, `class` et `row.names` de ces tables (l'attribut `simulation` hérité du jeu, mesuré) **n'entrent pas** dans l'empreinte : l'entrée est identifiée par `fiche/empreintes/donnees`. Raisons : 100 000 lignes par table et par plan (mesuré) feraient des fichiers de plusieurs dizaines de mégaoctets par plan, inutilisables en revue ; ces tables ne contiennent que des entiers, des dates et des chaînes (mesuré), donc **aucune arithmétique flottante** : l'égalité attendue est exacte, et un résumé exact (MD5) ne perd aucune information de non-régression ; en cas d'écart, la table « avant » se **reconstitue sur n'importe quelle machine** en rejouant le plan sur le commit de référence, puisque ces grandeurs ne dépendent pas de la plateforme (*hypothèse* : aucune dépendance à la locale n'y subsiste ; l'ordre des lignes est celui de l'entrée). Le coût est de 0,4 s par table de 100 000 × 8 (mesuré).

1.3. **Tout le reste est comparé valeur par valeur** : `etapes/<étape>/parametres`, `resultat` (hors 1.2) et `diagnostics` de chaque étape, `avertissements`, `fiche` (hors 1.1), `table` (`NULL` tant que l'étape `table` n'existe pas). Cela inclut `fiche/plan` et `fiche/roles` : **le plan de référence est lui-même une grandeur**, et une modification du plan ou de sa représentation est détectée comme un écart exact.

1.4. **Première grandeur** : `fiche/empreintes/donnees` (M50, Q6) ; son rôle dans la comparaison est fixé au point 3.2.

### 2. Format et emplacement des fichiers

2.1. **Un fichier texte par plan**, `tests/reference/<identifiant>.tsv` (`R1.tsv` … `R6.tsv`), UTF-8, lignes terminées par LF, **aucun CR**, écrit octet par octet (`writeBin`, comme la représentation canonique de l'ADR 0007). `tests/` est hors du package installé (`.Rbuildignore`, ADR 0007, point 1.1). Aucun format binaire (voir « Options écartées »).

2.2. **En-tête** : des lignes `# <clé> : <valeur>` au début du fichier, **hors comparaison** : `tablexp reference 1` (version du format, première ligne), identifiant et description du plan, **identifiant de plateforme** (bloc du point 5 de l'ADR 0008 tel que l'écrit `tests/controles/plateforme.R`), `fiche$versions` et `fiche$plateforme` de l'objet, commit calculé (`GITHUB_SHA`), identifiant et adresse de l'exécution (`GITHUB_RUN_ID`), mode du workflow (point 5.2), date UTC, et, en rappel lisible, l'empreinte des données. Hors de la CI (exécution locale de l'outillage pour un essai), les champs de la CI valent `(hors CI)`.

2.3. **Corps : une ligne par vecteur atomique**, de la forme `chemin<TAB>type<TAB>longueur<TAB>valeur_1<TAB>…<TAB>valeur_n`, dans l'ordre de parcours de l'objet (parcours en profondeur, éléments dans l'ordre de la liste) :

- **chemin** : noms joints par `/` (`etapes/brut/resultat/poisson/taux`) ; un élément sans nom s'écrit `[i]` ;
- **structure explicitée par des lignes `@`** : pour chaque liste, `chemin/@noms` (type `character`, les noms dans l'ordre ; longueur 0 pour une liste vide ou sans noms) ; pour chaque `data.frame`, `chemin/@colonnes` (noms des colonnes dans l'ordre) et `chemin/@lignes` (entier, nombre de lignes) ; pour l'objet lui-même, `@classe` (`construction`) ; un `NULL` s'écrit `chemin<TAB>NULL<TAB>0` ; une table résumée (point 1.2) s'écrit `chemin/@lignes` et `chemin/@empreinte` ;
- **types** : `double`, `integer`, `logical`, `character`, `Date`, `factor`, `NULL` ; **valeurs** selon les règles de l'ADR 0007, point 9.3, réutilisées par `tablexp:::colonne_canonique()` : double `sprintf("%.17g", x + 0)` (`NA`, `NaN`, `Inf`, `-Inf`), entier `%d`, logique `TRUE` / `FALSE` / `NA`, date `%Y-%m-%d`, chaîne entre guillemets droits avec les cinq échappements `\\`, `\n`, `\r`, `\t`, `\"` (`NA` sans guillemets), facteur converti en chaînes sous le type `factor` ; la tabulation est le séparateur parce que les chaînes l'échappent ;
- **refus d'écriture** : toute autre classe (`POSIXct`, `difftime`, …) et tout attribut autre que `names`, `class` et `row.names` sur un élément comparé (hors 1.2) **font échouer l'écriture**, avec le chemin fautif ; rien n'est converti ni ignoré en silence. Une grandeur nouvelle d'une classe nouvelle appelle donc une décision (extension du format, version 2) et non un ajustement.

2.4. **Aller-retour** : lire un fichier redonne, pour chaque chemin, un vecteur du même type et des mêmes valeurs au bit près (`%.17g`, mesuré sur 19 370 doubles) ; le lecteur est en R de base, **sans évaluation de code** (`readLines`, `strsplit` sur la tabulation, `as.numeric`, `as.integer`, `as.Date`, désechappement des chaînes ; ni `source()`, ni `eval(parse())`, ni `dget()` ; ADR 0007, point 12.2 (c)).

2.5. **Ce format n'est pas le format de sérialisation de la fiche** (ADR 0007, point 12, reporté à `claude/fiche-rapport`) : c'est un artefact de test, lu et écrit par l'outillage de `tests/reference/`, dont les contraintes (texte lisible, aller-retour exact, aucune évaluation de code, R de base, versionné) sont celles du point 12.2. Quand la branche `fiche-rapport` fixera le format de la fiche, elle dira si les deux convergent (l'écrivain de valeurs pourrait alors passer dans `rapport` et l'outillage l'appeler) ; le présent ADR ne l'impose pas.

2.6. **Outillage, sous `tests/reference/`**, en R de base, sourcé par la batterie et par le workflow (`CLAUDE.md`, « Workflows », principe 7 : tout contrôle mécanique est un script) : `outils_reference.R` — `plans_reference()` (point 4.3), `jeu_reference()` (point 4.1), `aplatir_construction(x)` (points 1 et 2.3), `ecrire_reference(lignes, fichier, entete)`, `lire_reference(fichier)`, `comparer_references(reference, obtenu, tolerances)` (point 3), `TOLERANCES` (point 3.4), `RESUMES_PAR_EMPREINTE` (point 1.2) ; `produire_references.R` — script du workflow (point 5.3), exécutable aussi sur le poste, en mode relevé, pour essai (ses fichiers ne sont alors **jamais** commités : `CLAUDE.md`) ; `comparer_references.R` — ligne de commande `Rscript tests/reference/comparer_references.R <ancien.tsv> <nouveau.tsv>` qui imprime le tableau avant / après de deux fichiers (point 3.5), ce qui sert à rédiger le tableau d'une régénération. Les noms de fichiers sont indicatifs (`coder` peut regrouper les deux scripts) ; les fonctions et leurs rôles sont le contrat.

### 3. Règle de comparaison, tolérances, impression, témoins

3.1. **Structure, exacte, d'abord** : l'ensemble des chemins, avec le type et la longueur de chacun, doit être identique entre la référence et l'objet obtenu ; un chemin **manquant**, **en trop**, de **type** ou de **longueur** différents est un **écart structurel**, imprimé un par ligne (`chemin : manquant | en trop | type a au lieu de b | longueur n au lieu de m`) et fait échouer la comparaison du plan. Les lignes `@` (noms, colonnes, nombre de lignes, classe) sont comparées exactement comme des grandeurs. La position des `NA`, `NaN`, `Inf` relève de la structure : positions différentes = écart structurel sur ce chemin.

3.2. **Entrée, en premier** : `fiche/empreintes/donnees` est comparée avant tout le reste. Si elle diffère, le plan est en échec « **entrée différente** » (les deux empreintes imprimées) ; la comparaison des autres grandeurs **se poursuit et s'imprime** sous la mention « entrée différente : écarts non interprétables comme un tableau avant / après », parce qu'une entrée différente explique tout écart aval sans qu'aucun ne mesure un changement de méthode. Les deux causes possibles sont nommées dans la sortie : le simulateur a changé pour cette graine (point 4.2), ou la plateforme a produit un tirage différent (hypothèse de l'ADR 0008 sur la `libm`).

3.3. **Valeurs** (règle d'`actuary`) : deux vecteurs de même chemin sont égaux si `identical()` ; sinon, élément par élément, deux valeurs finies, non nulles, de même signe sont égales à la tolérance `tol` de la grandeur si |a − b| ≤ tol · max(|a|, |b|) ; tout autre cas (zéro contre non nul, signes opposés, non fini contre fini) est un écart. Cette règle, **symétrique et relative**, est celle des références ; `proche()` du harnais (|a − b| ≤ abs + rel · |b|) reste celle des tests unitaires, où « b » est un attendu.

3.4. **Classes de tolérance, déclarées par grandeur** (table `TOLERANCES`, clé : dernier segment du chemin ; avis d'`actuary`) :

| Classe | Grandeurs | Justification (`actuary`) |
|---|---|---|
| **exacte** | toute grandeur de type `integer`, `logical`, `character`, `Date`, `factor`, `NULL` et les lignes `@` ; et les doubles à valeur entière ou déclarée : `exposition_jours`, `cellules`, `niveau`, `delai_declaration`, `tolerance_effectif`, `version_fiche`, `graine` | entiers, chaînes, paramètres : aucun bruit possible |
| **1e-14** | `exposition_centrale`, `complement_initial_cellule`, `complement_initial_fenetre`, `exposition_initiale`, `taux` | arithmétique IEEE de base, ordre des opérations fixé par le code ; plus petit changement significatif mesuré 5,8e-7 (un jour dans la cellule la plus exposée, n = 10^5) |
| **1e-12** | `borne_inf_exacte`, `borne_sup_exacte`, `borne_inf_asymptotique`, `borne_sup_asymptotique`, `probabilite`, `probabilite_borne_inf_exacte`, `probabilite_borne_sup_exacte`, `probabilite_borne_inf_asymptotique`, `probabilite_borne_sup_asymptotique` | fonctions spéciales (`qgamma`, `qbeta` itératifs ; `exp`, `log` de la `libm`, variante selon le processeur : hypothèse non mesurée) ; plus petit changement significatif 7,3e-3 (un événement de plus) |

Règle de complétude : **une grandeur de type `double` dont le nom n'est dans aucune classe est un échec** (« grandeur sans tolérance déclarée : <chemin> »), jamais une comparaison exacte par défaut ni une tolérance devinée : chaque grandeur nouvelle du moteur reçoit sa classe d'`actuary` avant d'entrer dans une référence (c'est une ligne de la surface d'impact du commit qui la crée). Les grandeurs de Kaplan-Meier (R6, #15) sont classées par `actuary` dans la spécification de #15, avant la création. Une modification de `TOLERANCES` est annotée dans le présent ADR, datée, avec l'avis d'`actuary`.

3.5. **Impression**, pour chaque plan, dans la batterie comme dans le workflow : (a) une ligne de bilan : nombre de grandeurs comparées, nombre identiques au bit près, nombre à écart non nul sous tolérance, nombre en écart, écarts structurels ; (b) **l'écart relatif maximal observé par classe de tolérance** (trois lignes, toujours imprimées, même nulles : c'est la mesure qui confirmera ou réfutera l'hypothèse de bruit nul sur la plateforme de référence) ; (c) **une ligne par grandeur dont l'écart n'est pas nul**, sous tolérance ou non : `chemin`, longueur, écart relatif maximal, position, **avant** et **après** en `%.17g`, tolérance, verdict. Les lignes (c) en verdict « écart » et les écarts structurels sont **la matière du tableau avant / après** (`CONTEXT.md`) : la session principale les recopie dans le commit avec, pour chaque ligne, l'explication ; une ligne inexpliquée est une régression (`CLAUDE.md`). `comparer_references.R` (point 2.6) produit la même impression à partir de deux fichiers.

3.6. **Témoins d'échec** dans `tests/test_reproductibilite.R`, sur des copies temporaires d'une référence (jamais sur `tests/reference/`) : une valeur altérée au-delà de sa tolérance → échec, la même altérée juste en dessous → succès (borne de la classe) ; une grandeur retirée → écart structurel « manquant » ; une grandeur ajoutée → « en trop » ; un type changé ; l'empreinte des données altérée → « entrée différente » ; un double de nom inconnu → « sans tolérance déclarée » ; l'aller-retour `lire(ecrire(aplatir(x)))` redonne des valeurs `identical` ; un objet portant un attribut inattendu ou une classe `POSIXct` → refus d'écriture. Chaque témoin est un test qui doit **échouer** pour passer.

3.7. **Plan de référence sans fichier** : tant qu'un plan de `plans_reference()` n'a pas son fichier sous `tests/reference/`, la batterie l'enregistre en **échec attendu** renvoyant à l'issue de création (`#17` pour R1 à R6), par `echec_attendu()` du harnais ; le commit de référence retire la marque, ce que le harnais impose (succès inattendu). La batterie reste verte entre l'écriture de l'outillage et la création. Inversement, un fichier de `tests/reference/` dont l'identifiant n'est dans `plans_reference()` est un **échec** (référence orpheline).

3.8. **Exécution de la comparaison dans la batterie** : `tests/test_reproductibilite.R` tire le jeu une fois, exécute chaque plan de référence, aplatit, compare au fichier et enregistre un `verifier()` par plan (plus les témoins). Le jeu de l'étape « taux bruts » de la batterie (n = 10^4 aujourd'hui) peut rester distinct ; la comparaison aux références emploie `jeu_reference()`.

### 4. Entrée et plans de référence

4.1. **Jeu d'entrée de référence** (M50, Q6 (a)), défini une seule fois dans `jeu_reference()` : `simuler_portefeuille()` avec la loi vraie Gompertz-Makeham (A = 2e-4, B = 2,5e-5, c = 1,1 ; facteurs H 1, F 0,6), rachat constant 0,05 (facteurs H 1, F 1), portefeuille `uniforme`, n = 10^5, proportion d'hommes 0,5, âges 20 à 75, origine 2005-01-01, période 2015-01-01 → 2024-12-31, **graine 20261016** ; rôles `id_contrat`, `id_tete`, `sexe`, `date_naissance`, `date_entree`, `date_sortie`, `cause_sortie`. Empreinte des données attendue, **mesurée hors plateforme de référence** : `f3519cc1b73ab0d1fcc6ad89dc6d595c` ; *hypothèse* à trancher par la première exécution du workflow : le tirage est identique sur la plateforme de référence (le générateur est entier, l'inversion est du code de R ; une dépendance à la `libm` dans la transformation des tirages en dates n'est pas exclue). Si l'empreinte diffère, c'est un point de décision du mainteneur (jeu versionné, M50 Q6 (b), avancé ?), **pas** un ajustement de la valeur attendue.

4.2. **Le simulateur est ainsi figé pour cette graine** : toute modification de `simuler_portefeuille()` qui change le jeu tiré change l'empreinte, met **toutes** les références en « entrée différente » (point 3.2) et constitue un **changement de l'entrée de référence** : régénération de tous les plans en mode `regeneration` (point 5.2), tableau avant / après des grandeurs agrégées (par `comparer_references.R` sur les anciens et nouveaux fichiers), visa d'`actuary`, et mention dans le commit que l'entrée a changé. Le simulateur ne peut donc plus évoluer en silence, ce qui est voulu (`CLAUDE.md`, « Données »).

4.3. **Plans de référence**, constante `plans_reference()` (identifiant, description, plan), tous sur la transition vivant → décédé sauf R5, période et délai du jeu sauf mention, `etapes$donnees$exclusions = character(0)` :

| Id | Description | Segmentation | Délai | Convention | `par_annee` | `estimateurs` | `niveau` |
|---|---|---|---|---|---|---|---|
| R1 | décès, référence principale | `sexe` | 0 | `plus_fine` (→ `dernier_anniversaire`) | `FALSE` | `poisson`, `binomial` | 0,95 |
| R2 | sans segmentation, délai, niveau 0,99 | aucune | 90 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,99 |
| R3 | convention forcée | `sexe` | 0 | `age_atteint_annee` | `FALSE` | `poisson`, `binomial` | 0,95 |
| R4 | par année (surface) | `sexe` | 0 | `plus_fine` | `TRUE` | `poisson` | 0,95 |
| R5 | en cours → racheté, unité `contrat` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 |
| R6 | Kaplan-Meier (#15) | à fixer par la spécification de #15 | | | | `kaplan_meier` (+ autres si la spécification le veut) | |

Un plan par méthode présente (ADR 0005, point 8) : les méthodes ultérieures (lissage, positionnement, fermeture, validation) ajoutent des plans par création (point 5.2). **Un identifiant n'est jamais réemployé** : un plan modifié reçoit un nouvel identifiant et l'ancien fichier est retiré dans le même commit (de toute façon, `fiche/plan` étant une grandeur, un plan modifié sous le même identifiant est détecté comme écart exact, point 1.3).

### 5. Workflow `references.yml` : modes, artefact, commit

5.1. **Invariants** (ADR 0008, point 8, repris) : `on: workflow_dispatch` **seul** ; `permissions: contents: read` ; aucun secret ; un job unique sous `container:` avec **la même chaîne `image@empreinte`**, **la même étape « BLAS et LAPACK de référence »** (bascule M47, octet pour octet) et **la même étape `Rscript tests/controles/plateforme.R --exiger`** que le job « Tests (R 4.3.3) », avant tout calcul ; `env` `TABLEXP_IMAGE`, `OPENBLAS_NUM_THREADS: "1"`, `OMP_NUM_THREADS: "1"` ; `defaults.run.shell: bash` ; `actions/checkout` et `actions/upload-artifact` épinglés par les **mêmes SHA** que `ci.yml` ; `persist-credentials: false` ; `timeout-minutes` ; aucun `continue-on-error`. Le job ne commite rien, ne pousse rien, ne crée aucune issue (`CLAUDE.md`, « Workflows », principe 2).

5.2. **Trois modes**, saisis à l'appel (`inputs.mode`, choix), avec `inputs.plans` (identifiants séparés par des virgules, ou `tous`) et `inputs.motif` (texte requis : issue et raison). Le script **produit toujours tous les plans** (sept secondes de calcul, mesuré) et **compare toujours chaque fichier produit au fichier commité** s'il existe ; **le mode fixe ce qui est admis**, et tout le reste fait échouer le job :

| Mode | Plans de `inputs.plans` | Autres plans | Condition propre |
|---|---|---|---|
| `creation` | aucun fichier commité ne doit exister | fichier commité présent et comparaison **réussie** | — |
| `regeneration` | écarts admis (c'est l'objet du visa) | comparaison **réussie** | — |
| `bascule` | `tous` obligatoire ; écarts admis sur tous | — | l'identifiant de plateforme de l'exécution **diffère** de celui des en-têtes commités (sinon ce n'est pas une bascule) ; ADR 0008, point 9 : annotation datée et constantes de `plateforme.R` mises à jour dans la même PR |

Ainsi, une création ne peut pas modifier une référence existante en silence, une régénération ciblée ne peut pas emporter un plan non visé, et une bascule se déclare. Le job en échec **publie quand même l'artefact** (`if: ${{ !cancelled() }}` sur l'étape de publication) pour que l'écart soit lisible.

5.3. **Étapes du job** : checkout jetable → bascule BLAS et LAPACK → plateforme en mode strict (sortie copiée dans `plateforme.txt`) → `Rscript tests/reference/produire_references.R --mode <mode> --plans <plans> --sortie <dossier>` (installe l'arbre de travail dans une bibliothèque temporaire comme les batteries, tire le jeu, exécute les plans, écrit `<dossier>/references/<id>.tsv` avec en-tête, compare, écrit `ecarts.txt` (impression du point 3.5) et le résumé du job (`$GITHUB_STEP_SUMMARY`), applique les règles du mode, sort avec un code non nul en cas d'échec) → `md5sum references/*.tsv > MD5SUMS` → `execution.txt` (`GITHUB_SHA`, `GITHUB_RUN_ID`, adresse `https://github.com/<dépôt>/actions/runs/<id>`, mode, plans, motif, date UTC) → publication de l'artefact `references-<run_id>` (`references/`, `MD5SUMS`, `plateforme.txt`, `execution.txt`, `ecarts.txt`), rétention 90 jours.

5.4. **Entrée sur `main`** : le fichier `.github/workflows/references.yml` entre sur `main` par un **correctif rapide** (branche temporaire partie de `main`, PR directe, domaine `repo:` seul, résultats identiques, aucune documentation de fond ; ADR 0008, point 8), **avant** le premier déclenchement, puis `main` est fusionnée dans la branche de travail. Déclenché sur `main` à ce stade, le workflow échoue faute de `tests/reference/` : c'est attendu et dit dans l'en-tête du fichier ; il se déclenche **sur la branche de travail** (`workflow_dispatch` prend la référence choisie). Préalable R1 de la feuille de route (ruleset appliqué) : avant cette fusion.

5.5. **Commit des références, par la session principale seule**, après visa (`actuary` pour les taux bruts ; mainteneur dès qu'une table finale ou un verdict change) : téléchargement de l'artefact (`*.blob.core.windows.net` autorisé depuis la session cloud), `md5sum -c MD5SUMS`, copie des fichiers sous `tests/reference/` **sans modification** (le critère « MD5 des fichiers commités égaux à ceux de l'artefact » se vérifie par `md5sum` sur l'arbre commité), retrait des marques d'échec attendu (point 3.7), commit `tests:` dont le message contient : mode, plans, identifiant et adresse de l'exécution, commit calculé, **identifiant de plateforme** (bloc de `plateforme.txt`, `CLAUDE.md`), MD5 par fichier, **tableau avant / après** (ou « création : aucune valeur existante changée »), visa (qui, quand), et, pour la création, la preuve d'ancrage du point 8. La CI de la PR doit ensuite être verte : la batterie compare l'objet recalculé aux fichiers sur la plateforme de référence. **Aucun fichier de `tests/reference/` ne provient d'un poste**, ni d'une édition manuelle : un fichier sans artefact d'origine est invalide, et la revue finale vérifie l'appariement MD5 ↔ artefact cité.

### 6. Extension de `tests/controles/identite_batteries.R`

6.1. Le contrôle 3 (chaîne `image@empreinte` et `TABLEXP_IMAGE` uniques sur tous les `.github/workflows/*.yml`) couvre déjà `references.yml` dès qu'il existe (*vérifié* : glob sur le dossier, l. 156). Le script est **étendu** d'un contrôle 4, « workflow de régénération » : `references.yml` existe ; son déclencheur est `workflow_dispatch` seul ; `permissions: contents: read` ; son job déclare `container:` et les deux variables de fils à `"1"` ; **le bloc `run: |` de l'étape « BLAS et LAPACK de référence » est identique, ligne pour ligne, à celui du job `tests:` de `ci.yml`** (la plateforme de référence est l'image **suivie de la bascule**, M47) ; une étape `Rscript tests/controles/plateforme.R --exiger` précède l'étape de production ; les SHA d'`actions/checkout` et d'`actions/upload-artifact` sont ceux de `ci.yml` ; aucun `continue-on-error`. Pour cela, le script apprend à lire un bloc `run: |` multiligne (limite déclarée en en-tête, levée) ; témoins sur des copies altérées (bascule modifiée, `on: push` ajouté, étape de plateforme retirée). Le contrôle reste dans l'étape « Identité des batteries et de l'image » du job « Tests (R 4.3.3) » et dans le job « Contrôles du dépôt » s'il y est déjà appelé (aucun R requis pour le lire ? non : il est en R ; il reste dans le job de tests).

### 7. `fiche$versions`, `fiche$plateforme`, `execution`

7.1. `execution` **n'est jamais écrit** dans une référence (il change à chaque exécution, ADR 0007, point 6.1). `fiche$versions` et `fiche$plateforme` sont **écrits dans l'en-tête**, hors comparaison, aux côtés de l'identifiant de plateforme du script, qui fait foi (ADR 0008, point 5) : ils documentent d'où vient la référence sans jamais la faire échouer (une montée de version de `tablexp` n'est pas un changement de résultat). Un changement de **l'identifiant de plateforme** entre l'en-tête commité et l'exécution courante est, lui, une bascule (point 5.2) : le workflow le détecte ; la batterie, elle, ne lit pas l'en-tête (la plateforme de la batterie est garantie par `plateforme.R --exiger` en amont dans le même job).

### 8. Ancrage à `f9ab269` et comparaison permanente « plan sans `brut` »

8.1. Le critère de #14 (« un plan sans étape `brut` donne un objet `identical` hors `execution` à celui de `f9ab269` ») devient **permanent par transitivité**, en trois pièces : (i) **ancrage** : à la création, la session cite dans le commit de référence la sortie **vide** de `git diff --stat f9ab269 <commit calculé> -- R/donnees.R R/exposition.R R/simulation.R R/outils.R` (vide à `3c8f21b`, mesuré) : les grandeurs des étapes `donnees` et `exposition` et le jeu tiré sont, **par construction du code**, ceux que `f9ab269` produit sur la même plateforme ; pour `R/rapport.R` et `R/construire_table.R`, modifiés par `125f3a3`, l'ancrage repose sur les mesures `identical()` de ce commit (trois agents, 21 plans) et sur la revue finale d'`audit` du diff, limité aux ajouts conditionnels à l'étape `brut` ; (ii) **invariance** : la batterie garde les tests « plan sans `brut` = plan avec `brut` moins ses ajouts » (R1, R4 ; `tests/test_reproductibilite.R`, l. 195-214), qui lient un plan sans `brut` aux références ; (iii) **références** : dès leur création, R1 à R5 figent les grandeurs de `donnees` et d'`exposition` sous les conventions `dernier_anniversaire` et `age_atteint_annee`, avec et sans `par_annee`, délai 0 et 90, avec et sans segmentation, unité tête et contrat. Toute modification ultérieure d'`exposition` ou de `donnees` qui change une valeur est détectée par (iii), et son effet sur un plan sans `brut` l'est par (ii). La mesure ponctuelle de `125f3a3` n'a plus à être refaite. **Limite** : la couverture est celle des plans ; une recette ou une convention absente des plans (par exemple les formes « agrégats » et « stocks successifs », à venir) n'est protégée qu'à partir du plan qui l'introduira.

### 9. Règles durables

9.1. **Ajouter une grandeur à l'objet résultat** (champ, colonne, diagnostic) est compatible pour les lecteurs (ADR 0007, point 6.3) mais **visible par la non-régression** : écart structurel « en trop », batterie en échec, régénération en mode `regeneration` du ou des plans concernés avec un tableau avant / après dont les lignes nouvelles sont marquées « création » et expliquées ; si la grandeur est un double, sa classe de tolérance est déclarée dans le même commit (point 3.4). Retirer ou renommer une grandeur : idem, plus la règle du contrat partagé « objet résultat ».

9.2. **Changer le format** (point 2.3 : nouveau type, nouvelle ligne `@`, autre échappement) incrémente la version de la première ligne (`tablexp reference 2`) et régénère tous les plans ; une annotation datée le consigne.

9.3. **Tolérances** : toute modification de `TOLERANCES` est annotée ici, datée, avec l'avis d'`actuary` ; élargir une tolérance pour « faire passer » un écart est interdit sans tableau avant / après et visa (c'est un changement de résultat déguisé).

9.4. **Un fichier de `tests/reference/` ne change que par un commit de la session principale citant une exécution du workflow et un visa** ; agents et workflows ne l'écrivent jamais (`CLAUDE.md`).

## Options écartées

- **`saveRDS()` / `serialize()` des objets** : binaire illisible en revue, en-tête portant la version de R (ADR 0007, mesuré), aucune tolérance par grandeur possible sans tout relire, `git diff` muet ; `identical()` sur un RDS serait de plus faux au premier bit de `libm` différent.
- **`dput()` / `dget()`** : évaluation de code à la lecture (ADR 0007, point 12.2 (c)), représentation des doubles non garantie à 17 chiffres.
- **Un fichier CSV par table et un fichier clé-valeur pour le reste** : deux formats, deux lecteurs, et la structure (noms, ordre des colonnes, classe) dispersée ; le format aplati n'a qu'un lecteur et porte la structure dans les lignes `@`. Son seul coût est la lisibilité d'une ligne longue, compensée par l'impression par grandeur (point 3.5), qui est la vraie interface de revue.
- **Une ligne par valeur (`chemin[i]<TAB>valeur`)** : plus lisible dans `git diff`, mais le chemin répété pèse trois à quatre fois la valeur (environ 70 octets contre 22 mesurés) : R4 passerait d'environ 0,3 à plus d'un mégaoctet par régénération ; le tableau avant / après vient de l'impression, pas du diff.
- **Recopier les tables de lignes** (point 1.2) : des dizaines de mégaoctets par plan, pour des entiers, dates et chaînes exacts, reconstituables partout ; le résumé par empreinte perd la lisibilité de l'écart mais pas sa détection.
- **Exclure les tables de lignes sans résumé** : une permutation ou une fusion de têtes différente sans effet sur l'exposition passerait inaperçue ; le résumé coûte 0,4 s par table.
- **`all.equal()`** : tolérance unique de 1,5e-8 par défaut, qui cache tout écart de méthode à cet ordre et ne distingue pas les classes d'`actuary` ; verdict textuel non structuré.
- **Une tolérance unique pour tous les doubles** (1e-12 partout) : simple, mais elle laisserait passer sur `taux` et `exposition_centrale` un bruit cent fois supérieur à celui que l'arithmétique de base peut produire ; deux classes nommées rendent chaque écart interprétable (où est le bruit, où est la méthode).
- **Tolérance par défaut pour un double non déclaré** (exacte ou 1e-12) : une grandeur nouvelle entrerait sans jugement d'`actuary` ; l'échec « sans tolérance déclarée » force la décision.
- **Comparaison par `identical()` seule** : contraire à `CLAUDE.md` (« à tolérance ») ; fragile à la `libm` entre exécuteurs (ADR 0008, hypothèse ouverte) ; et surtout sans tableau avant / après.
- **Références produites par le job « Tests (R 4.3.3) » à chaque exécution** (artefact de chaque PR comparé à `main`) : ce serait une régénération sans visa ; les références sont des faits commités, datés, visés.
- **Références gardées en artefact seulement, non versionnées** : rétention limitée, aucune trace dans l'historique, aucune revue possible dans une PR.
- **Jeu d'entrée versionné sous `inst/extdata/`** : décision M50 (Q6 (b)), renvoyée à `claude/simulateur-formes` ; le jeu tiré à graine fixée a le même effet de gel (point 4.2) tant que le simulateur est figé, et l'empreinte en première grandeur détecte tout glissement.
- **Un workflow par mode** (trois fichiers) : trois copies de la plateforme à tenir identiques ; un fichier à trois modes et des règles mécaniques par mode (point 5.2) suffit.
- **Ancrage à `f9ab269` par exécution du workflow sur `f9ab269`** : ce commit n'a ni le workflow ni l'outillage ; il faudrait greffer l'outillage sur une branche temporaire partie de `f9ab269`, pour prouver ce que le diff vide des modules producteurs prouve déjà (point 8).
- **Un test « plan sans `brut` identique à `f9ab269` » codé en dur dans la batterie** (valeurs de `f9ab269` recopiées) : c'est une référence de non-régression sous un autre nom, hors du circuit visa et plateforme ; les références R1 à R5 la remplacent (point 8).
- **Écriture des valeurs par `format(digits = 17)` ou `as.character()`** : `as.character` arrondit à 15 chiffres (ADR 0007, mesuré) ; `%.17g` fait l'aller-retour (mesuré ici sur 19 370 doubles).
- **JSON ou YAML** : aucun lecteur en R de base (ADR 0002 ; ADR 0007, « Options écartées »).

## Conséquences

- **Fichiers** : `.github/workflows/references.yml` (commit `repo:`, correctif rapide, point 5.4) ; `tests/reference/outils_reference.R`, `produire_references.R`, `comparer_references.R` (commits `tests:`, `coder`) ; `tests/test_reproductibilite.R` (comparaison, échecs attendus `#17`, témoins ; en-tête mis à jour) ; `tests/controles/identite_batteries.R` (contrôle 4, lecture des blocs `run: |`, témoins) ; `tests/reference/R1.tsv` à `R6.tsv` (commit `tests:` de la session principale, point 5.5) ; `CONTEXT.md` (`architect`, commit distinct) : « Référence de non-régression », « Grandeur de référence », « Classe de tolérance », « Plan de référence », « Entrée de référence » ; `README.md` (session, `docs:`) : commande de déclenchement du workflow et de téléchargement de l'artefact, place de `tests/reference/` ; `docs/latex/` (`docwriter`, fin de branche) : section tests et non-régression, surface d'impact listée par `coder` ; `CLAUDE.md` est cohérent tel quel (il peut citer l'ADR 0009 à côté de l'ADR 0008 dans « Changements de résultats », alignement `claude:` par la session principale). ADR 0005 (point 8) et ADR 0007 (point 11.1) : mentions datées « réglé par l'ADR 0009 » ; ADR 0008, point 8 : mention datée.
- **Effet sur les résultats** : **aucun**. Création de références ; aucune valeur existante ne change ; aucun code du moteur n'est touché par cet ADR.
- **Pour `coder`** : l'outillage (points 1 à 3), le workflow (point 5), l'extension du contrôle (point 6), les témoins (point 3.6) ; chaque commit liste sa surface d'impact documentaire. **Pour `audit`** : témoins exécutés, scénarios adverses de la feuille de route (référence altérée, grandeur manquante ou en trop, image différente), lecture du workflow contre les invariants 5.1. **Pour `actuary`** : classes de tolérance des grandeurs de R6 (#15), visa des premières références (bilan et écarts maximaux par classe imprimés), confirmation ou réfutation de l'hypothèse de bruit nul après les premières exécutions. **Pour la session principale** : correctif rapide, déclenchement, téléchargement, vérification MD5, commit avec identifiant de plateforme, tableau et ancrage ; `CONTEXT.md` par `architect`.
- **Hypothèses et risques acceptés** : (a) empreinte des données identique sur la plateforme de référence (point 4.1 ; tranchée au premier déclenchement) ; (b) bruit nul de l'arithmétique sur la plateforme de référence, et variantes de `libm` entre processeurs (ADR 0008) : les tolérances les absorbent sans les masquer, l'écart maximal par classe est imprimé à chaque exécution ; (c) taille : environ 1,3 Mo de valeurs pour R1 à R5 (estimé d'après R4 mesuré à 0,29 Mo de doubles), réécrits à chaque régénération, rares par construction ; (d) durée du job : image, `apt-get`, installation du package, sept secondes de calcul ; (e) téléchargement de l'artefact depuis une session cloud soumis à l'autorisation de `*.blob.core.windows.net` (ADR 0008) ; (f) indépendance des tables de lignes à la plateforme (point 1.2), non mesurée sur la plateforme de référence.
- **Tests qui protègent l'ADR** : témoins du point 3.6 ; échec attendu `#17` par plan sans fichier (point 3.7) ; référence orpheline ; contrôle 4 d'identité et ses témoins (point 6) ; aller-retour ; comparaison aux références dans la batterie (point 3.8).
- **Ce que l'ADR ne règle pas** : les grandeurs et tolérances de Kaplan-Meier (R6 ; `actuary`, #15) ; le format de la fiche sérialisée et son éventuelle convergence avec le point 2.3 (`claude/fiche-rapport`) ; la tolérance propre au code compilé (ADR 0002, A8 : ADR de méthode) ; les références du suivi d'expérience et du bootstrap sous `parallel` (branches ultérieures ; même mécanisme, nouveaux plans) ; les plans de référence des formes « agrégats » et « stocks successifs » (`claude/simulateur-formes`) ; la transmission d'`ImageOS` et `ImageVersion` au conteneur (ADR 0008, annotation du 16/10/2026, point mineur laissé à cette branche : le workflow peut les passer en `env` depuis `${{ runner.os }}` et les variables de l'hôte si `coder` trouve la forme, sans que l'ADR l'impose).

### Points soumis au mainteneur

1. **Format et emplacement** (points 2.1 à 2.3) : un fichier texte aplati par plan sous `tests/reference/<id>.tsv`, une ligne par vecteur, structure en lignes `@`, valeurs selon l'ADR 0007 (recommandé) ; alternative écartée : un CSV par table.
2. **Tables de lignes résumées par nombre de lignes et empreinte MD5** (point 1.2) plutôt que recopiées ou exclues (recommandé).
3. **Tolérances d'`actuary`** (point 3.4) avec la règle « double sans classe déclarée = échec » (recommandé).
4. **Entrée** (point 4.1) : n = 10^5, graine 20261016 (recommandé ; `actuary` a mesuré avec 20261017 : la graine des batteries est préférée pour n'avoir qu'un tirage de référence dans le projet) ; conséquence : simulateur figé pour cette graine (point 4.2).
5. **Un workflow, trois modes à règles mécaniques** (point 5.2), artefact de 90 jours, production systématique de tous les plans (recommandé).
6. **Ancrage à `f9ab269`** par le diff vide des modules producteurs, l'invariance en batterie et les références (point 8), sans exécution du workflow sur `f9ab269` (recommandé).
7. **Plan sans fichier = échec attendu `#17`** jusqu'à la création (point 3.7) (recommandé).
8. **Toute grandeur ajoutée à l'objet résultat passe par une régénération visée** (point 9.1), ce qui rend chaque extension de l'objet visible (recommandé ; alternative : ignorer les chemins « en trop », écartée parce qu'une grandeur non comparée n'est pas une grandeur de référence).

Issues : #17 (périmètre) ; #14 (critère d'invariance, point 8) ; #15 (R6) ; #16 (constats de simulation, hors références). Décisions M50 (Q6) ; ADR 0005 (point 8), ADR 0007 (points 6.1, 9.3, 11.1, 12), ADR 0008 (points 5, 8, 9 ; annotation M47).

## Annotation du 17 octobre 2026 — ADR accepté par le mainteneur (décision M52) ; plan R6 et tolérances de Kaplan-Meier fixés par la spécification de #15

Rédigée par `architect` d'après la décision du mainteneur du 17/10/2026 (M52, `docs/feuille-de-route.md`, § 4) et la spécification d'`actuary` sur #15 (https://github.com/Gerard-Garey/outil_tables/issues/15#issuecomment-6236222949, fin de A.14). Le texte ci-dessus n'est pas réécrit ; seul l'en-tête `status` passe de `proposed` à `accepted`. La mention « Statut : `proposed` » du premier paragraphe se lit désormais à la lumière de la présente annotation.

**(a) Statut : `accepted`.** Le mainteneur a accepté le 17/10/2026 (M52) les huit points de la liste « Points soumis au mainteneur », chacun selon la recommandation de l'ADR :

1. format et emplacement : un fichier texte aplati par plan sous `tests/reference/<id>.tsv`, une ligne par vecteur, structure en lignes `@` (points 2.1 à 2.3) ;
2. tables de lignes de l'étape `donnees` résumées par nombre de lignes et empreinte MD5 (point 1.2) ;
3. tolérances d'`actuary` et règle « double sans classe déclarée = échec » (point 3.4) ;
4. entrée : n = 10^5, graine 20261016 (point 4.1), d'où le simulateur figé pour cette graine (point 4.2) ;
5. un workflow à trois modes à règles mécaniques, artefact de 90 jours, production systématique de tous les plans (point 5.2) ;
6. ancrage à `f9ab269` par transitivité (diff vide des modules producteurs, invariance en batterie, références), sans exécution du workflow sur `f9ab269` (point 8) ;
7. plan sans fichier = échec attendu `#17` jusqu'à la création (point 3.7) ;
8. toute grandeur ajoutée à l'objet résultat passe par une régénération visée (point 9.1).

**(b) Plan R6, fixé par la spécification de #15.** La ligne R6 du tableau du point 4.3, laissée « à fixer par la spécification de #15 », se lit : **R6 = R1 avec `etapes$brut$estimateurs` = `c("poisson", "binomial", "kaplan_meier")`**, c'est-à-dire décès, segmentation `sexe`, délai 0, convention `plus_fine` (→ `dernier_anniversaire`), `par_annee = FALSE`, niveau 0,95. R6 couvre ainsi l'estimateur de Kaplan-Meier sans `par_annee`, que la spécification refuse (`kaplan_meier_par_annee`, A.8). Les décisions du mainteneur sur les questions A.14 de #15 (M52, (b)) fixent la forme de ce que R6 compare : ensemble à risque fermé, tables `kaplan_meier` et `kaplan_meier_sauts` sans survie cumulée par segment.

**(c) Tolérances de Kaplan-Meier, avis d'`actuary` (#15, fin de A.14).** Au titre de la règle de complétude du point 3.4 :

- **1e-12** pour q̂ (`taux` de la table `kaplan_meier`), sa `variance` et ses bornes asymptotiques (`borne_inf_asymptotique`, `borne_sup_asymptotique`) : calcul par `log1p`, `expm1` et `plogis`, donc fonctions de la `libm`, comme la classe 1e-12 existante ;
- **exacte** pour r (`ensemble_a_risque`), d (`evenements`) et `numerateur`, entiers.

Ces deux lignes complètent la table `TOLERANCES` ; la présente annotation est l'annotation datée que le point 3.4 exige pour toute modification de cette table.

**(d) Points de forme laissés ouverts, à régler avant la création de R6** (constat de l'architecte sur la lecture conjointe du point 3.4 et de A.9 de la spécification ; *non vérifié* contre le code, que `coder` écrit en parallèle) :

1. **Clé de tolérance en collision.** La table `TOLERANCES` est indexée par le dernier segment du chemin (point 3.4). Or la colonne q̂ de Kaplan-Meier s'appelle `taux` (A.9), nom déjà classé en 1e-14 pour Poisson et binomial. La clé du dernier segment ne peut donc porter 1e-12 pour `etapes/brut/resultat/kaplan_meier/taux` sans changer la classe des taux de Poisson et binomial. Deux formes possibles : une clé plus spécifique (`<table>/<colonne>`) prioritaire sur le dernier segment, ou un nom de colonne distinct. Le choix revient à `coder` sous l'avis d'`actuary` ; il est consigné par une annotation datée de cet ADR.
2. **Doubles de `kaplan_meier_sauts` sans classe.** L'avis de (c) ne classe ni `age_exact`, ni `survie_cellule`, ni `variance_log_survie_cellule` (qui vaut `Inf` après d = r, position relevant de la structure, point 3.1). La table `kaplan_meier_sauts` est comparée valeur par valeur (point 1.3). Par la règle de complétude, ces grandeurs feraient échouer R6 tant qu'`actuary` ne les a pas classées.

**Effet sur les résultats** : aucun. L'annotation consigne une décision et une spécification ; aucune référence n'existe encore (création après #14 à #16, point 3.7).

Issues : #17, #15. Décisions M52 ; M50 (Q6).

## Annotation du 17 octobre 2026 (seconde) — points ouverts de la section (d) réglés : clé qualifiée `<table>/<colonne>`, classes de Kaplan-Meier, comparaison élément par élément

Rédigée par `architect` d'après l'avis d'`actuary` du 17/10/2026, retenu par le mainteneur le même jour. Le texte ci-dessus, première annotation comprise, n'est pas réécrit ; la présente annotation règle les deux points de sa section (d) et clarifie le point 3.3. C'est aussi l'annotation datée que le point 3.4 exige pour toute modification de `TOLERANCES`.

**(a) Collision du nom `taux` (point (d) 1) : clé qualifiée prioritaire, remède (a).** La table `TOLERANCES` admet, outre la clé du dernier segment du chemin (point 3.4), une clé qualifiée `<table>/<colonne>`, **prioritaire** sur le nom nu. La recherche se fait par le **suffixe le plus long** du chemin : pour `etapes/brut/resultat/kaplan_meier/taux`, la clé `kaplan_meier/taux` d'abord, `taux` ensuite. Le nom de colonne `taux` reste commun aux trois estimateurs (Poisson, binomial, Kaplan-Meier). Raisons d'`actuary` :

- la tolérance dépend du calcul qui produit la grandeur, pas du sens de la grandeur ;
- le nom commun fait partie du contrat « objet résultat » (`CONTEXT.md`) ;
- d'autres collisions viendront avec le lissage et le positionnement ; la clé qualifiée les absorbe sans renommage.

Les grandeurs propres à Kaplan-Meier se déclarent sous clé qualifiée. Le script de comparaison (point 2.6) imprime, pour chaque chemin que deux clés pourraient classer, la clé retenue et la classe. Option écartée : un nom de colonne distinct pour q̂ de Kaplan-Meier, qui romprait le nom commun du contrat et ne règlerait pas les collisions à venir.

**(b) Classes de tolérance de Kaplan-Meier (point (d) 2), avis d'`actuary`.** Ces lignes complètent la table `TOLERANCES` du point 3.4 et précisent la section (c) de la première annotation :

| Classe | Clés qualifiées | Justification (`actuary`) |
|---|---|---|
| **1e-12** | `kaplan_meier/taux`, `kaplan_meier/variance`, `kaplan_meier_sauts/survie_cellule` | `taux` et `variance` : `log1p`, `expm1`, `plogis`, fonctions de la `libm` (première annotation, (c)) ; `survie_cellule` passe par la `libm` (`log1p`, `expm1`) et vaut 1 − `taux` au dernier saut ; plus petit changement significatif ≥ 1e-5 |
| **1e-14** | `kaplan_meier_sauts/age_exact`, `kaplan_meier_sauts/variance_log_survie_cellule` | `age_exact` : une division et une addition IEEE, plus petit changement significatif ≥ 5,8e-8 en relatif ; `variance_log_survie_cellule` : somme cumulée en arithmétique de base, plus petit changement significatif ≥ 2e-5. *Hypothèse non mesurée* : l'accumulation de `cumsum` en `long double` dépend de l'architecture, mais à quelques 1e-16 près seulement |
| **exacte** | `numerateur`, `ensemble_a_risque`, `instants_evenement`, `denominateur_instants` (sous clés qualifiées de leur table) et les cinq diagnostics `diagnostics/kaplan_meier/instants`, `diagnostics/kaplan_meier/evenements`, `diagnostics/kaplan_meier/evenements_a_l_instant_d_entree`, `diagnostics/kaplan_meier/cellules_survie_nulle`, `diagnostics/kaplan_meier/ensemble_a_risque_maximal` | dénombrements ; le moteur les stocke en `integer`, ce qui les place aussi dans la classe exacte par leur type (point 3.4) |

Les bornes asymptotiques de la table `kaplan_meier` (première annotation, (c)) restent en 1e-12 par leur nom nu, déjà classé (point 3.4). La valeur `Inf` de `variance_log_survie_cellule` après d = r relève de la structure (point 3.1) et de la règle (c) ci-dessous.

**(c) Clarification du point 3.3 : la règle « égalité exacte si `identical` » s'applique élément par élément.** Qualifiée de clarification par le mainteneur, sans autre visa. Pour deux vecteurs de même chemin, chaque paire d'éléments (a, b) se juge ainsi :

1. si `identical(a, b)`, les éléments sont égaux, y compris `Inf`, `-Inf`, 0, `NA` et `NaN` — sans confondre `NA` avec `NaN`, ni `Inf` avec `-Inf` ;
2. sinon, la règle de tolérance du point 3.3 s'applique (deux valeurs finies, non nulles, de même signe, |a − b| ≤ tol · max(|a|, |b|)) ;
3. tout autre cas est un écart.

C'était le sens de l'avis d'`actuary` sur #14 (partie B) ; aucun écart réel n'est absorbé. Mesure d'`actuary` sous R 4.3.3, avec `a = c(Inf, 0, 0.1 + 0.2)`, `b = c(Inf, 0, 0.3)`, `tol = 1e-14` : la lecture au niveau du vecteur (`identical` sur le vecteur entier, puis tolérance) donne `FALSE FALSE TRUE` ; la lecture élément par élément donne `TRUE TRUE TRUE`.

**Effet sur les résultats** : aucun. Aucune référence n'existe encore (création après #14 à #16, point 3.7) ; l'annotation fixe la règle avant la création de R6.

Issues : #17, #15, #14. Décision du mainteneur du 17/10/2026 (avis d'`actuary` retenu) ; M52.

## Annotation du 17 octobre 2026 (troisième) — clé `avertissements/nombre`, ligne `@noms` des vecteurs nommés, représentation de l'empreinte des tables résumées, limites admises, hypothèse de locale corrigée

Rédigée par `architect` d'après les avis d'`actuary` et d'`architect` et l'audit de l'outillage de #17, tous du 17/10/2026. Le texte ci-dessus, annotations comprises, n'est pas réécrit. C'est aussi l'annotation datée que le point 3.4 exige pour toute modification de `TOLERANCES`.

**(a) `TOLERANCES` : clé qualifiée `avertissements/nombre`, classe exacte.** Par la recherche au suffixe le plus long (seconde annotation, (a)), elle couvre aussi `fiche/avertissements/nombre`. Motif, avis d'`actuary` : ces valeurs sont des dénombrements, convertis en `double` par `as.numeric(nombre)` dans `avertir()` (`R/outils.R:65`), sans arithmétique flottante. La clé est qualifiée, et non le nom nu `nombre`, pour respecter la règle de complétude du point 3.4 : un autre double nommé `nombre` resterait sans classe et ferait échouer la comparaison. Cette clé deviendra redondante quand l'issue #24 (stockage en `integer`) passera, le type `integer` étant exact par lui-même ; son retrait s'annotera ici.

**(b) Format, point 2.3, version 1 : ligne `chemin/@noms` des vecteurs atomiques nommés.** Tout vecteur atomique dont `names` n'est pas `NULL` porte une ligne `chemin/@noms` (type `character`, les noms dans l'ordre) juste avant sa ligne de valeurs. Motif : sans cette ligne, renommer un élément de `fiche/roles` ou de `fiche/generateur` passerait inaperçu, les valeurs restant égales. La règle entre dans la **version 1** du format (`tablexp reference 1`), sans incrément, parce qu'aucune référence n'existe encore (point 3.7).

**(c) Représentation de l'empreinte des tables résumées (point 1.2), octet pour octet.** Le point 1.2 la décrivait en une phrase ; elle se lit ainsi :

- **data.frame** : pour chaque colonne, dans l'ordre de la table, la ligne `#<nom>\t<type>\n`, puis les octets produits par `tablexp:::colonne_canonique()` ;
- **vecteur** : même règle, sous son nom ;
- **liste** : pour chaque élément, dans l'ordre, la ligne `@<nom>\n` (ou `[i]` si l'élément n'a pas de nom), puis sa représentation, récursivement ;
- texte en UTF-8 ; les attributs autres que `names`, `class` et `row.names` sont ignorés (point 1.2) ;
- une liste vide donne un texte vide, de MD5 `d41d8cd98f00b204e9800998ecf8427e`.

**(d) Limites admises.**

1. **Niveaux des facteurs non écrits.** Sans portée aujourd'hui : l'objet ne contient aucun facteur. Si un facteur y apparaît, il faudra une ligne `@niveaux`, donc un changement de format (version 2, point 2.3).
2. **Noms de lignes.** Un data.frame comparé dont les noms de lignes ne sont pas automatiques entraîne un refus d'écriture, avec le chemin fautif (point 2.3 : rien n'est ignoré en silence).
3. **Position des `NA`.** Une différence de position d'un `NA` est un écart structurel, quel que soit le type (point 3.1, étendu à tous les types).
4. **Plateforme en mode bascule.** L'identifiant de plateforme comparé ne retient que les lignes contrôlées par `tests/controles/plateforme.R`. Les lignes seulement consignées (processeur, drapeaux) sont écrites dans l'en-tête mais pas comparées.

**(e) Correction de l'hypothèse du point 1.2 « aucune dépendance à la locale ».**

- **Vérifiée pour l'objet du moteur**, mesure d'`architect` du 17/10/2026 : 400 977 chaînes, mêmes octets dans les quatre combinaisons installation × exécution (C ou UTF-8), MD5 `942c0745b937aa2327442f4980e974c4`.
- **Fausse pour l'outillage**, qui appelait `enc2utf8()` sur des chaînes non marquées : en session C, une chaîne non ASCII non marquée est de codage indéterminé et la conversion la dénature (ADR 0007, point 9.3).
- **Corrections** : les chaînes de l'outillage suivent la règle d'`octets_chaines()` (`R/rapport.R:41` ; ADR 0007, point 9.3), par **refus** et non par conversion ; le lecteur traite les octets ; les tests T1 à T4 sont ajoutés.
- **Mesure de l'audit** : R1 produit sous `C` et sous `C.UTF-8` donne le même MD5, `7b0f55f1fe2b7265d21548f493973c7b`.

La locale d'installation du package relève de l'ADR 0007 (annotation M54).

**Effet sur les résultats** : aucun. Aucune référence n'existe encore (point 3.7) ; l'annotation fixe le format et la classe avant la création.

Issues : #17, #24, #25. Décision M54 (ADR 0007) ; M52.

## Annotation du 17 octobre 2026 (quatrième) — retrait de la clé `avertissements/nombre` de `TOLERANCES` après #24

Rédigée par `architect` d'après l'avis d'`actuary` et la mesure de `coder`, tous deux du 17/10/2026. Le texte ci-dessus, annotations comprises, n'est pas réécrit. C'est l'annotation datée que le point 3.4 exige pour cette modification de `TOLERANCES`, comme l'annonçait la troisième annotation, (a).

**(a) Type `integer` du `nombre` des avertissements (#24).** `avertissements_vides()` déclare la colonne `nombre` en `integer(0)`. `avertir()` stocke `as.integer(nombre)` après un contrôle qui refuse par `stop()` toute valeur non numérique, de longueur autre que 1, `NA`, infinie, non entière, négative ou supérieure à `.Machine$integer.max`. Le refus porte sur une erreur de programmation du package : il n'y a aucune conversion silencieuse.

**(b) Retrait de la clé.** La clé qualifiée `"avertissements/nombre" = 0`, introduite par la troisième annotation, (a), est retirée de `TOLERANCES` (`tests/reference/outils_reference.R`). Motif, avis d'`actuary` : la tolérance n'est cherchée que pour un `double`. Une fois le type en `integer`, la clé ne sert plus. Si on la laissait en place, elle neutraliserait la règle de complétude du point 3.4 au cas où une régression remettrait le type en `double`, car un tel `double` trouverait encore sa classe. Sans la clé, cette régression est relevée deux fois :
- par le contrôle de type, comme écart structurel ;
- par `doubles_sans_tolerance()`.

**(c) Témoin**, mesuré par `coder` le 17/10/2026 : sur R1 produit par `1906ae9`, où le type est encore `double`, `doubles_sans_tolerance()` relève `avertissements/nombre` et `fiche/avertissements/nombre`.

**(d) Texte périmé de la troisième annotation.** Le motif de la troisième annotation, (a), cite la conversion par `as.numeric(nombre)` dans `avertir()` (`R/outils.R:65`). Cette mention est désormais **périmée** : la conversion est `as.integer(nombre)`, précédée du contrôle décrit en (a), et la ligne citée a changé. Elle reste vraie pour l'état antérieur à #24 (`1906ae9`). La remarque de la même annotation sur le nom nu `nombre` garde sa portée : un autre `double` nommé `nombre` resterait sans classe et ferait échouer la comparaison.

**Effet sur les résultats** : le type de `avertissements$nombre` et de `fiche$avertissements$nombre` passe de `double` à `integer` (deux chemins par plan). **Aucune valeur ne change.** Le visa d'`actuary` est accordé le 17/10/2026. Il n'y a aucun tableau avant / après de références, car aucune référence n'existe encore (point 3.7) : le type `integer` entre dans la version 1 dès la création.

Issues : #24, #17.

## Annotation du 18 octobre 2026 — premières références créées ; lecture des doubles selon la plateforme (point 2.4) ; garde du dossier de sortie portable (point 9.4) ; ancrage par transitivité (point 8.1 (i)) ; bruit nul constaté sur la plateforme de référence

Rédigée par `architect` d'après les messages des commits `ddf77bd` et `1019d8e` (branche `claude/taux-bruts-non-regression`) et le journal du job « Tests (R 4.3.3) » de l'exécution 39148101369 de la CI (commit `1019d8e`, job 117735985035), relu le 18/10/2026. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Chaque chiffre est cité avec sa source ; aucun n'a été remesuré par `architect`, sauf le décompte du journal de la CI en (d) et les maillons de l'ancrage en (c).

**(a) Point 2.4, aller-retour : la lecture des doubles dépend de la plateforme.** Le point 2.4 affirmait l'aller-retour au bit près, mesuré sur 19 370 doubles dans un conteneur Linux. Le passage en condition réelle sur le poste Windows du mainteneur (R 4.3.3 ucrt) l'a contredit : `lire_reference()` refusait `R6.tsv` produit par la CI (exécution 39140635363 ; message de `ddf77bd`). Depuis `ddf77bd`, `double_lu()` (`tests/reference/outils_reference.R`) applique deux règles.

- **Hors Windows, plateforme de référence comprise** : le texte lu doit être égal à `sprintf("%.17g")` de la valeur lue. Statut : **preuve d'aller-retour**. La glibc arrondit correctement, donc un texte reproduit est le seul texte de la valeur lue. Un texte lu en un double voisin n'est pas reproduit : il est refusé.
- **Sous Windows** : le texte doit seulement avoir la forme de `%.17g` (`forme_double_17g()`). Statut : **constat de mesure**, pas preuve. Deux défauts mesurés (message de `ddf77bd`) :
  - le `sprintf` de Windows n'arrondit pas toujours correctement le 17ᵉ chiffre (exemple : 0x1.422927add0ecbp-18 s'écrit 4.8005694404694591e-06 sous glibc et 4.800569440469459e-06 sous Windows) ;
  - `R_strtod` ne lit pas toujours le double désigné par le texte.

  Ce qui est constaté : les textes correctement arrondis se relisent exactement. Les six fichiers de la CI, lus sous Windows, donnent 42 952 textes de doubles, et aucun n'est lu en un autre double que celui de Python (arrondi correct). Les autres mesures sont dans le commentaire de `double_lu()`.

La branche stricte de `ddf77bd` a été comparée au code de `8ca8ce4` : 0 désaccord sur 46 089 textes, en acceptation et en valeur (46 060 des six fichiers de la CI et 29 textes piégés ; message de `ddf77bd`). Les deux branches sont testées sur toute plateforme : plateforme et formateur sont injectables.

Conséquences :

1. Une référence ne se produit jamais hors de la CI. C'était déjà la règle (`CLAUDE.md` ; points 2.6 et 5.5) ; elle a désormais aussi une raison technique. Un texte écrit sous Windows peut différer au 17ᵉ chiffre de celui de la plateforme de référence.
2. Une comparaison aux références exécutée sous Windows a le statut de constat de mesure. Seule celle de la plateforme de référence (et de tout hôte glibc) repose sur une preuve d'aller-retour.

Remarque de vocabulaire : « constat de mesure » s'entend ici au sens des statuts de `CLAUDE.md`, « Rigueur ». Ce n'est pas un « Constat » au sens de `CONTEXT.md` (défaut relevé par un vérificateur).

**(b) Point 9.4, garde du dossier de sortie : portable depuis `ddf77bd`.** Le point 9.4 interdit à tout agent et à tout workflow d'écrire sous `tests/reference/`. `produire_references.R`, exécutable sur le poste en mode relevé (point 2.6), le garantit par `sortie_interdite()`. Avant `ddf77bd`, cette garde ne tenait pas sous Windows : `--sortie tests/reference/essai` était accepté et le producteur écrivait sous `tests/reference/` (constat sur le poste du mainteneur ; message de `ddf77bd`).

Depuis `ddf77bd`, `forme_chemin()` normalise les points suivants : séparateurs, lecteur et casse, chemins UNC, préfixe `\\?\` et chemins relatifs. La garde résout ensuite par le système l'ancêtre existant du texte brut, avant toute réduction des « .. ». Les liens POSIX, les noms courts 8.3 et les jonctions sont donc suivis avant la comparaison.

Mesure (message de `ddf77bd`) : 35 scénarios adverses sur 35 (jonctions, 8.3, casse, UNC, « .. »). Une réserve mineure restait ouverte : sur un hôte POSIX où `file.symlink()` échoue, le test des liens est sauté avec trace. Elle est levée pour la plateforme de référence. Le journal de l'exécution 39148101369 ne contient pas la trace de saut de ce test (`tests/test_reproductibilite.R:682`) ; la seule trace de saut de la garde est celle du test réservé à un hôte Windows (`tests/test_reproductibilite.R:658`).

Dans la même revue, le témoin T3 passait à tort sous Windows (`system2(env =)` n'y est pas appliqué). Il est corrigé par `Sys.setenv` (message de `ddf77bd`). Cela relève de la troisième annotation, (e).

**(c) Point 8.1 (i), ancrage à `f9ab269` : la forme transitive est admise et doit être citée comme telle.** Le point 8.1 (i) prévoyait de citer un diff **vide** des modules producteurs entre `f9ab269` et le commit calculé. À la création, ce diff n'était plus vide : `git diff --stat f9ab269 8ca8ce4 -- R/donnees.R R/exposition.R R/simulation.R R/outils.R` touche `R/exposition.R` (factorisation de #15) et `R/outils.R` (#24). Le commit `1019d8e` établit donc l'ancrage par une **chaîne de maillons**, chacun mesuré :

1. `f9ab269 → 103d396` : diff des quatre modules vide ;
2. `103d396 → aa76b1d` : objets `identical()` hors `execution` pour les plans sans `kaplan_meier` (56 constructions pour `coder`, 530 pour `audit` ; message de `aa76b1d`) ;
3. `aa76b1d → 8ca8ce4` : seul `R/outils.R` change (#24, `f50f63d` : type `integer` de `avertissements$nombre`, valeurs identiques, reste de l'objet `identical`).

Règle durable :

- L'ancrage par transitivité est une forme de preuve **admise** pour le point 8.1 (i).
- Le commit de référence le cite **sous cette forme** : un maillon par ligne, sa mesure (diff vide, ou `identical()` avec le nombre de constructions et le commit qui porte la mesure), et le changement de type ou de valeur qu'il admet.
- Un maillon sans mesure citée rompt l'ancrage.
- Un changement de valeur rompt la chaîne : il ne s'admet pas dans un maillon, il relève du tableau avant / après et du visa. Un changement de type sans changement de valeur (maillon 3) s'admet s'il a été visé (quatrième annotation).

Maillons recontrôlés par `architect` le 18/10/2026 : `git diff --stat f9ab269 103d396 -- R/donnees.R R/exposition.R R/simulation.R R/outils.R` est vide ; `git diff --stat aa76b1d 8ca8ce4 -- R/` ne touche que `R/outils.R` ; le message de `aa76b1d` porte bien les 56 et 530 constructions.

**(d) Hypothèse de bruit nul sur la plateforme de référence (« Conséquences », (b) ; ADR 0008) : confirmée par mesure, au statut de constat.** La CI de `1019d8e` a recalculé R1 à R6 dans une seconde exécution de la plateforme de référence (39148101369, « Plateforme conforme à la plateforme de référence »). Elle les a comparés aux fichiers produits par l'exécution 39140635363.

Les lignes « Bilan : … grandeur(s) comparée(s) » du journal (relues par `architect`) donnent 234 (R1), 231 (R2), 234 (R3), 220 (R4), 234 (R5) et 267 (R6) grandeurs comparées. Toutes sont identiques au bit près, soit **1 420 grandeurs**. Une grandeur est ici un chemin, c'est-à-dire un vecteur, et non une valeur. On compte 0 écart sous tolérance, 0 écart, 0 grandeur sans tolérance déclarée et 0 écart structurel. L'écart relatif maximal vaut 0 dans les trois classes, pour chaque plan. La batterie compte 111 tests, 0 échec, 0 échec attendu.

Hors plateforme de référence, sur le poste Windows du mainteneur (message de `1019d8e`) :

- R1 à R6 : verdict OK ;
- classes exacte et 1e-14 : écart nul ;
- classe 1e-12 : écart relatif de 1,84e-15 au plus (R6), soit plus de deux ordres de grandeur sous la tolérance.

Ce que la mesure établit, et ce qu'elle n'établit pas :

1. **Constat sur deux exécutions, pas preuve.** Les deux exécutions de la plateforme de référence ont tourné sur le même modèle de processeur : AMD EPYC 7763 (consigné dans `1019d8e` pour 39140635363 ; journal de 39148101369). La réserve de l'ADR 0008 sur les variantes de la `libm` d'un processeur à l'autre (AMD EPYC 9V45 déjà observé, ADR 0008) n'est donc **pas exercée**. Elle reste **ouverte**.
2. **Tolérances bien dimensionnées.** Le seul écart non nul mesuré est celui du poste Windows, qui diffère de la plateforme de référence par la `libm` comme par le système. Il entre dans la classe 1e-12 avec une marge supérieure à 500. Aucune tolérance ne change.
3. **Hypothèses (a) et (f) de « Conséquences » : réglées par constat.**
   - (a) L'empreinte des données mesurée sur la plateforme de référence est `f3519cc1b73ab0d1fcc6ad89dc6d595c` : c'est la valeur mesurée hors plateforme au point 4.1 (`fiche/empreintes/donnees` des six fichiers ; en-têtes).
   - (f) Les tables de lignes résumées (point 1.2) ont donné les mêmes empreintes sous Windows, d'après le verdict OK du poste. Leur indépendance à la plateforme est constatée entre deux systèmes.

**Effet sur les résultats** : aucun. `ddf77bd` ne touche ni `R/` ni les références. `1019d8e` crée les références sans changer aucune valeur existante (mode `creation`, visa d'`actuary` du 18/10/2026, message de `1019d8e`).

Issues : #17 ; #15, #24 (maillons de l'ancrage). ADR 0008 (réserve sur la `libm`, maintenue). PR #30 : les mesures sous Windows ont été faites avec le correctif du harnais de cette PR (messages de `ddf77bd` et `1019d8e`).

**Complément du 18/10/2026 (revue finale complète de la PR #18, règle 10).** Les points (e) et (f) s'ajoutent à la présente annotation après sa rédaction ; les points (a) à (d) ne sont pas réécrits.

**(e) Point 3.3 : 0 et −0 sont confondus, ce qui est voulu.** L'écriture canonique des doubles, `sprintf("%.17g", x + 0)` (`R/rapport.R:109`, `colonne_canonique()`, employée par `octets_valeurs()` de l'outillage), écrit −0 comme 0 : en arrondi au plus proche, −0 + 0 vaut +0. La comparaison les confond aussi : `identical(0, -0)` vaut `TRUE`, et `identiques_elements()` compare par `==`.

- Mesure d'`audit` (revue finale) : `taux[1]` passé de 0 à −0 donne « identique(s) au bit près », verdict OK.
- Mesure d'`architect` (18/10/2026, R 4.3.3 ucrt, poste Windows, hors plateforme de référence) : `sprintf("%.17g", -0)` donne `-0` et `sprintf("%.17g", -0 + 0)` donne `0` ; `identical(0, -0)` vaut `TRUE` et `identical(0, -0, num.eq = FALSE)` vaut `FALSE`. `comparer_references()`, appliquée à deux jeux de grandeurs qui ne diffèrent que par le signe d'un zéro de `etapes/brut/resultat/poisson/taux`, rend `ok = TRUE` et le verdict « identique », alors que `1 / x` vaut `-Inf` du côté obtenu.

±0 confondus par la représentation canonique, voulu. Motif : aucune grandeur actuelle du moteur (taux, borne, exposition, probabilité) ne porte de sens par le signe d'un zéro, et la même écriture fait l'empreinte (ADR 0007, point 9.3). Limite admise : la non-régression ne détecte pas un passage de 0 à −0. Une grandeur future dont le signe du zéro aurait un sens appellerait un changement de format (point 9.2).

**(f) Point 3.4 : clés inertes de la classe exacte retirées de `TOLERANCES`.** La seconde annotation, (b), et la quatrième, (b), se contredisaient pour les grandeurs `integer`. La contradiction est résolue en faveur de la quatrième, sur avis d'`actuary` (réponse à la question Q1 de la revue finale, 18/10/2026).

- **La contradiction.** La seconde annotation, (b), range les dénombrements de Kaplan-Meier dans la classe exacte par des clés qualifiées de `TOLERANCES`, tout en notant qu'ils sont `integer`, donc exacts par leur type. La quatrième, (b), pose la règle inverse pour `avertissements/nombre` : la tolérance n'est cherchée que pour un `double`, une clé sur un `integer` ne sert donc à rien, et elle masquerait à `doubles_sans_tolerance()` (règle de complétude du point 3.4) un retour au `double`.
- **La résolution.** La règle de la quatrième annotation, (b), vaut pour toute clé dont la grandeur est `integer`. Douze clés de la classe exacte sont retirées : `kaplan_meier_sauts/numerateur`, `kaplan_meier_sauts/ensemble_a_risque`, `kaplan_meier/instants_evenement`, `parametres/denominateur_instants`, `hypotheses_brut/denominateur_instants`, les cinq `diagnostics/kaplan_meier/*` (`instants`, `evenements`, `evenements_a_l_instant_d_entree`, `cellules_survie_nulle`, `ensemble_a_risque_maximal`), `version_fiche` et `graine`. Le point 3.4 range ces deux dernières parmi les doubles ; elles sont `integer` dans les six références.
- **Types vérifiés par `architect`** (18/10/2026, deuxième colonne des fichiers commités) : les douze chemins sont `integer` dans `tests/reference/R6.tsv` ; `fiche/version_fiche` et `fiche/graine` le sont dans `R1.tsv` à `R5.tsv`.
- **Témoin d'`actuary`** sur R6 : `kaplan_meier_sauts/numerateur` remis en `double` n'est relevé par `doubles_sans_tolerance()` que sans la clé.
- **Ce qui reste.** La clé nue `cellules` est conservée : elle classe `etapes/exposition/diagnostics/cellules`, de type `double` dans `R1.tsv` à `R6.tsv` (vérifié). Son passage en `integer`, sur le modèle de #24, est proposé en issue ; la clé se retirera alors, avec une annotation.
- **Mise en œuvre.** Retrait par `coder`, commit `tests:` `ff6279d` (#17). Le présent point décrit l'état cible.

**Effet sur les résultats de (e) et (f)** : aucun. (e) constate une propriété de l'écriture et de la comparaison, sans changement de code. (f) ne touche que `TOLERANCES`, dans le code de test : les références ne portent aucune tolérance, aucun fichier de `tests/reference/` ne change, et une grandeur `integer` reste comparée exactement par son type.

Issues : #17 ; #24 (règle de la quatrième annotation, (b)).

## Annotation du 19 octobre 2026 — constat 1 de l'annotation du 18/10/2026, (d), dépassé : réserve sur la `libm` exercée sur trois modèles de processeur

Rédigée par `architect` au point d'étape qui suit la fusion de la PR #18 (`2c8cce4`), d'après les journaux des jobs « Tests (R 4.3.3) » relus le 19/10/2026. Décision du mainteneur du 19/10/2026 (M58, Q7). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

Le constat 1 de l'annotation du 18/10/2026, (d), écrit que les deux exécutions de la plateforme de référence alors disponibles (39140635363 et 39148101369) ont tourné sur un AMD EPYC 7763, et que la réserve de l'ADR 0008 sur la `libm` n'est **pas exercée**. C'était exact à sa date. Les exécutions postérieures de la CI ont comparé R1 à R6 sur d'autres processeurs : AMD EPYC 9V74 (39156288666, 39162270569) et AMD EPYC 9V45 (39161760255), tous deux avec `avx512f`, puis de nouveau un EPYC 7763 (39164433640, `main` à `2c8cce4`). Chaque fois, les **1 420 grandeurs** sont identiques au bit près (tableau de l'annotation du 19/10/2026 de l'ADR 0008).

Conséquences :

1. L'hypothèse de bruit nul sur la plateforme de référence (« Conséquences », (b)) tient désormais sur trois modèles de processeur, au statut de **constat**. La réserve sur la `libm` reste **ouverte pour un exécuteur sans FMA** (ADR 0008, annotation du 19/10/2026).
2. Les tolérances ne changent pas. La classe 1e-12 (fonctions de la `libm`) garde sa justification, puisque le cas sans FMA et les postes hors plateforme de référence (Windows : 1,84e-15 au plus, annotation du 18/10/2026, (d)) restent possibles.
3. La mention « variante selon le processeur : hypothèse non mesurée » du tableau des classes (point 3) se lit désormais : mesurée sans écart sur trois modèles munis de FMA, non mesurée sans FMA.

**Effet sur les résultats** : aucun.

Issues : #17 ; ADR 0008 (réserve sur la `libm`).

## Annotation du 19 octobre 2026 (seconde) — #37 : `cellules` en integer, clé nue retirée, première régénération ; mécanisme transitoire `A_REGENERER_<n>` érigé en règle (point 9.5) ; `TOLERANCE_PERMUTATION` (#39) ; garde « CI seule » du producteur (#36)

Rédigée par `architect` sur la branche `claude/consolidation-controles-references` (tête `763da20`), d'après les messages des commits cités, relus par `git show`, les en-têtes des six `.tsv` commités et le code de `tests/`. C'est l'annotation datée que le point 9.3 exige pour le retrait de la clé `cellules`, comme l'annonçait le complément du 18/10/2026, (f). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) #37 : `etapes/exposition/diagnostics/cellules` en integer, retrait de la clé nue `cellules`, régénération de R1 à R6.**

1. **Type.** Depuis `5bf62e6`, `nombre_cellules()` (`R/exposition.R`) rend le nombre de cellules en `integer`. Elle refuse, sous le motif `trop_de_cellules`, un nombre supérieur à `.Machine$integer.max`. Les valeurs ne changent pas : 149, 75, 149, 1490, 149 et 149 pour R1 à R6 (tableau avant / après du message de `5bf62e6`). Le visa d'`actuary` est du 19/10/2026, avec une réserve : la régénération ne doit porter que le type.
2. **Clé.** `99272a4` retire la clé nue `cellules` de `TOLERANCES` (`tests/reference/outils_reference.R`), avec l'avis favorable d'`actuary` au titre du point 9.3. La règle appliquée est celle de la quatrième annotation du 17/10/2026, (b). La clé classait aussi `etapes/brut/diagnostics/cellules` et `etapes/brut/diagnostics/etats/cellules`, déjà `integer`, et aurait masqué leur retour au double. Trois témoins, un par chemin, font échouer `doubles_sans_tolerance()` sur un retour au double (message de `99272a4`). *Vérifié le 19/10/2026* : `TOLERANCES` ne contient plus aucune clé `cellules`.
3. **Régénération sur la CI.** Mode `regeneration`, plans `tous`, exécution 39248539956 de `references.yml`. La CI a calculé sur `99272a4` ; la session principale a commité les références en `763da20`. Les en-têtes portent `commit : 99272a4…`, `mode : regeneration` et `execution : 39248539956` (*vérifié*). La plateforme est celle de l'ADR 0008, sur un AMD EPYC 9V45 (`fma`, `avx2`, `avx512f`), consigné dans l'en-tête des six fichiers. La réserve du visa est vérifiée (message de `763da20`) :
   - par plan, `ecarts.txt` relève **un seul écart structurel**, le type de `etapes/exposition/diagnostics/cellules` ;
   - toutes les autres grandeurs sont identiques au bit près (233, 230, 233, 219, 233 et 266, soit 1 414 ; avec les six chemins changés de type, on retrouve les 1 420 grandeurs) ;
   - aucune grandeur n'est sous tolérance.
4. **Diff des `.tsv`** (*vérifié* : `git diff 99272a4 763da20 -- tests/reference/`). Par fichier, le corps ne change que d'une ligne, celle du type (`double` → `integer`, valeur inchangée). L'en-tête change sur huit lignes : processeur et drapeaux, `GITHUB_SHA`, commit, exécution, adresse, mode et date (*vérifié* : `git diff -U0 99272a4 763da20 -- tests/reference/Rk.tsv | grep '^+#' | wc -l` donne 8 pour chacun des six fichiers). L'identifiant de plateforme, image, R, BLAS et LAPACK, ne change pas.
5. **Première régénération du projet.** Avant `763da20`, les fichiers de `tests/reference/` n'avaient été écrits qu'une fois, en mode `creation` (`1019d8e` ; *vérifié* par `git log -- tests/reference/R1.tsv`). La chaîne de régénération a donc été exercée pour la première fois sur un changement minimal, un type et aucune valeur, comme le prévoyait l'arbitrage (C) de la feuille de route (§ 1.3) : mode `regeneration`, tableau avant / après, visa, commit par la session principale.
6. **Texte périmé.** Le complément du 18/10/2026, (f), « Ce qui reste », écrit : « La clé nue `cellules` est conservée : elle classe `etapes/exposition/diagnostics/cellules`, de type `double` dans `R1.tsv` à `R6.tsv` ». Ce passage est **périmé**, comme la quatrième annotation, (d), l'avait été pour #24. Il reste vrai pour l'état antérieur à #37, jusqu'à `9f957ba`.

**Effet sur les résultats de (a)** : le type d'une grandeur par plan passe de `double` à `integer`, soit six lignes. **Aucune valeur ne change.** Visa d'`actuary` du 19/10/2026. Le tableau avant / après figure dans `5bf62e6` et dans `763da20`.

**(b) Mécanisme transitoire `A_REGENERER_37`, et règle durable pour les régénérations suivantes (point 9.5, nouveau).**

Entre `5bf62e6` et `763da20`, le code rendait le type `integer`, alors que les références commitées portaient encore `double`. `tests/test_reproductibilite.R` a tenu cette transition par une liste `A_REGENERER_37` des plans à régénérer et par le chemin `CHEMIN_TYPE_37`. Pour chaque plan listé :

- un **test ordinaire « seul écart »** aligne le type de la référence sur celui de l'objet. Il vérifie d'abord que la conversion est exacte (`as.double(as.integer(v))` identique à `v`), puis exige une comparaison sans aucun écart. Tout autre écart de grandeur ou de structure, et toute entrée différente, le font échouer ;
- la **comparaison stricte** au fichier commité est un **échec attendu `#37`**. Il en va de même du test des doubles sans tolérance, qui admet pour seul reste le chemin de #37.

Après la régénération, l'échec attendu devient un succès inattendu, ce qui fait échouer la batterie. Le commit des références vide donc la liste (`A_REGENERER_37 <- character(0)`, `763da20`). Les tests « seul écart » disparaissent alors, et les comparaisons strictes redeviennent des tests ordinaires. La batterie de reproductibilité compte ensuite 143 tests en C.UTF-8, avec 0 échec, 0 échec attendu et 0 succès inattendu (message de `763da20`).

**Avis d'`architect` : oui, c'est une règle.** Le mécanisme est sûr dans les deux sens :

- une dérive autre que celle qui est annoncée fait échouer le test ordinaire ;
- une liste oubliée après la régénération fait échouer la batterie par succès inattendu.

Il comble l'intervalle entre le commit qui change un résultat (un commit par issue, `CLAUDE.md`) et le commit des références, intervalle où la batterie était sinon soit rouge, soit aveugle. L'avis d'`audit` sur sa sûreté (scénarios M7 et M8) est rapporté par la session principale ; il n'est retrouvé ni dans le dépôt ni sur la PR #40 (*non vérifié par `architect`*). Le constat de six scénarios dans le message de `5bf62e6` et le comportement du code décrit ci-dessus, relu, vont dans le même sens.

> **9.5. Transition d'un changement de résultat annoncé.** Quand un commit change un résultat avant la régénération des références, il déclare, dans `tests/test_reproductibilite.R`, la liste `A_REGENERER_<n>` des plans concernés, où `<n>` est l'issue, ainsi que le ou les chemins admis à changer et la nature du changement admis. Pour chaque plan listé :
> (i) un test ordinaire compare la référence à l'objet, après n'avoir corrigé que le changement annoncé, et exige l'absence de tout autre écart ;
> (ii) la comparaison stricte, et tout contrôle des références que le changement fait échouer, sont des échecs attendus `#<n>`.
> Le commit des références de la session principale vide la liste. Un plan resté listé après la régénération fait échouer la batterie par succès inattendu.
> Le changement admis par (i) doit être décrit **exactement** : type converti sans perte, ou valeurs nouvelles nommées chemin par chemin. Une tolérance élargie, ou un chemin admis « quel que soit l'écart », n'est pas une transition : c'est un changement de résultat déguisé (point 9.3).
> La règle ne remplace ni le tableau avant / après, ni le visa, ni le point 9.4.
>
> *Règle retenue par le mainteneur le 19/10/2026 (M60, `docs/feuille-de-route.md` § 4).*

**Effet sur les résultats de (b)** : aucun. La règle n'organise que les tests.

**(c) `TOLERANCE_PERMUTATION` (#39, `9f957ba`).** Le test de permutation des lignes de l'entrée de référence (`tests/test_reproductibilite.R`) compare à tolérance les doubles issus de sommes par cellule. La constante qu'il emploie vaut `CLASSES_TOLERANCE[["1e-12"]]` (*vérifié*, l. 402). Ce n'est **pas une modification de `TOLERANCES`**, au sens du point 9.3 : aucune clé n'est ajoutée ni retirée, et aucune référence ne porte de tolérance. C'est l'emploi d'une **classe existante hors des références**, consigné ici à la recommandation d'`audit`, par traçabilité.

- **Statut** : tolérance déclarée, appuyée sur un constat de mesure, et non sur une borne démontrée. Les mesures sont les suivantes :
  - à 10⁵ lignes (entrée de référence), l'écart relatif maximal vaut 1,6e-14 (R2, `borne_sup_exacte`), et taux et exposition centrale restent à 5,73e-15 au plus (message de `9f957ba`) ;
  - à 10⁶ et 3·10⁶ lignes, il vaut 1,37e-14 et 1,73e-14 (plan R1, une permutation ; avis d'`actuary` sur #39, commentaire de l'issue).
- **Pourquoi pas la classe 1e-14.** L'écart croît avec le nombre de termes sommés par cellule (`somme_par_cellule()`, `R/exposition.R`). La classe 1e-14 de `TOLERANCES` (exposition, taux) vise l'arithmétique IEEE de base pour un **même** ordre des opérations, sur la plateforme de référence. Elle ne s'applique pas sous permutation : l'exposition et les taux la dépassent dès 10⁶ lignes.
- **Ce que le test fixe par ailleurs.** Tout double non classé fait échouer le test. Les doubles de classe exacte, les tables de Kaplan-Meier et les diagnostics du brut sont comparés par `identical()`.
- **Règle.** Un emploi d'une classe de `CLASSES_TOLERANCE` hors des références n'appelle pas d'annotation au titre du point 9.3. Il se cite, avec son statut et sa mesure, dans le test qui l'emploie. Une valeur hors des trois classes demanderait l'avis d'`actuary` et une annotation.

**Effet sur les résultats de (c)** : aucun. Aucune référence ni aucun résultat ne change (message de `9f957ba`).

**(d) Garde du producteur : la règle « CI seule » passe des consignes au script (#36, `4f182e3`).** Les points 2.6, 5.2, 5.5 et 9.4 réservent l'écriture des références à la CI, de même que `CLAUDE.md` (« Changements de résultats et reproductibilité ») et l'annotation du 18/10/2026, (a), conséquence 1. Jusqu'à `4f182e3`, la règle n'était portée que par les consignes. Depuis ce commit, `principal()` (`tests/reference/produire_references.R`) refuse par `echouer()` les modes `creation`, `regeneration` et `bascule` quand `GITHUB_ACTIONS` ne vaut pas `"true"` (*vérifié* : `git show 4f182e3`). Le refus intervient avant le contrôle de `--motif`, `--plans` et `--sortie`, et avant toute écriture. Le message renvoie au présent ADR et à `CLAUDE.md`. Cette garde est symétrique de celle du mode `releve`, refusé sur la CI. Sept témoins l'exercent en sous-processus : six refus hors CI, avec code 1, message, dossier de sortie non créé et `tests/reference/` intact, et un passage en CI pour `regeneration`. `references.yml` est inchangé.

**Limite** : la garde protège contre l'**erreur**, non contre la malveillance. La variable se pose à la main. Le point 5.5 reste donc la garantie de fond : appariement MD5 ↔ artefact cité, vérifié en revue finale.

**Effet sur les résultats de (d)** : aucun. R1 à R6 donnent le verdict OK (message de `4f182e3`).

Issues : #37, #39, #36 ; #24 (règle de la quatrième annotation, (b)). Branche `claude/consolidation-controles-references`, PR #40.

## Annotation du 19 octobre 2026 (troisième) — #47 : règle 9.5 étendue (liste unique `TRANSITIONS_EN_COURS`, cinq natures, exactitude dans les deux sens, union, rattachement de l'échec attendu, restes) ; garde « entrée différente » (point 3.2) sous transition

Rédigée par `architect-approfondi` sur la branche `claude/fiche-serialisation` (B4, PR #51), d'après le diff de `coder` sur #47 (`tests/test_reproductibilite.R`, non commité à cette date), le rapport d'`audit` (conforme avec réserves, trois constats mineurs, rapporté par la session principale) et des mesures d'`architect` citées en (f). Elle décrit l'état du code **après la reprise unique de `coder`** que demande le même avis ; le commit `tests:` de #47 doit y être conforme. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Le point 9.5 (M60) reste la règle ; la présente annotation fixe sa mise en œuvre générique et précise deux de ses phrases.

**(a) Liste unique.** Le mécanisme propre à #37 (`A_REGENERER_37`, `CHEMIN_TYPE_37`, deux branches dédiées) est retiré. Les transitions en cours sont déclarées dans une **liste unique** `TRANSITIONS_EN_COURS` de `tests/test_reproductibilite.R`, vide hors transition. Chaque élément porte trois champs, et eux seuls : `issue` (`"#N"`, une transition par issue), `plans` (identifiants de `plans_reference()`) et `changements` (au moins un). Un test ordinaire, `valider_transitions()`, refuse une liste mal formée. Dans le point 9.5, « la liste `A_REGENERER_<n>` des plans concernés » se lit désormais : « la transition de l'issue `<n>` dans `TRANSITIONS_EN_COURS` ».

**(b) Cinq natures, liste fermée.** Un changement nomme un chemin et une nature. Chaque nature se déclare exactement et doit être **observée** sur la référence commitée, telle qu'elle est lue, avant tout alignement :

| Nature | Champs déclarés | Admis | Condition d'observation |
|---|---|---|---|
| `type` | `de`, `vers` | `double` → `integer` ou `integer` → `double`, conversion sans perte | type de la référence égal à `de` |
| `valeur` | `valeurs` (numériques), `positions` facultatif | sans `positions` : le vecteur déclaré remplace tout le vecteur de la référence, de longueur nouvelle quelconque mais au moins 1 ; avec `positions` : même longueur, positions dans le vecteur | référence `double` ou `integer` ; vecteur différent (sans `positions`) ou chaque position déclarée différente |
| `valeur de chaîne` | `valeurs` (`character`), `positions` facultatif | comme `valeur` | référence `character` ; comme `valeur` |
| `ajout` | `type`, `longueur` | chemin présent dans l'objet seul, de ce type et de cette longueur | chemin absent de la référence |
| `retrait` | `type`, `longueur` | chemin présent dans la référence seule, de ce type et de cette longueur | chemin présent dans la référence |

1. **Pas de nature « longueur ».** Un changement de longueur se déclare par `valeur` ou `valeur de chaîne` **sans `positions`**, avec le vecteur nouveau entier. C'est le cas de `fiche/@noms` si la question Q2 de l'ADR 0011 est retenue (25 → 21 noms). Une longueur déclarée sans ses valeurs admettrait des valeurs « quelles qu'elles soient » : c'est ce que le point 9.5 exclut. **La longueur nouvelle est au moins 1** : `valider_transitions()` exige des valeurs non vides (`tests/test_reproductibilite.R:411`) et l'union refuse un `ajout` et un `retrait` sur un même chemin. Le passage d'un vecteur à la longueur 0 n'est donc pas déclarable, et il est exclu jusqu'à décision contraire. Aucun cas n'est prévu dans B4 : les huit retraits de #42 sont des retraits de chemins, non des vecteurs vidés (*vérifié* : les huit chemins figurent dans `R1.tsv` à `R6.tsv`).
2. **Précision du point 9.5, « valeurs nouvelles nommées chemin par chemin ».** Pour `valeur` et `valeur de chaîne`, les valeurs sont déclarées. Pour `ajout` et `retrait`, la structure est déclarée (type et longueur). Les valeurs d'un chemin ajouté n'ont pas d'« avant » à comparer : elles entrent dans le tableau avant / après de la régénération, sous visa. Les valeurs d'un chemin retiré y figurent aussi, lues dans la référence.

**(c) Exactitude dans les deux sens.** Le test « seul écart » (point 9.5 (i)) vérifie que tout écart observé est déclaré. La condition d'observation de (b) vérifie la réciproque : **tout changement déclaré est observé**. Un changement déclaré mais non observé fait échouer le test « seul écart » (« changement déclaré non observé »). Trois cas en relèvent : un chemin absent de la référence et de l'objet (constat 1 d'`audit`, `tests/test_reproductibilite.R:417` du diff), une valeur déclarée égale à celle de la référence, et un type déjà converti. Conséquence pour un plan resté listé après la régénération : le test « seul écart » échoue et la comparaison stricte est un succès inattendu. La batterie échoue donc, comme l'exige le point 9.5. Le code soumis ne relevait pas ces cas : il traitait un changement déjà appliqué comme un succès. La reprise corrige ce point.

**(d) Union et rattachement de l'échec attendu.**

1. Les changements de toutes les transitions qui portent sur un plan **s'unissent**. Ils s'appliquent dans l'ordre `type`, `valeur`, `valeur de chaîne`, `ajout`, `retrait`, et l'observation se juge sur la référence commitée, après la seule conversion de type sans perte, non sur l'état intermédiaire des autres changements (commentaire de `aligner_reference()`, `tests/test_reproductibilite.R`, `7ada1f1`). Une conversion sans perte ne change aucune valeur, si bien que juger avant ou après elle donne le même résultat (mesures X5 et X6 d'`audit`, rapportées par la session principale). Deux déclarations identiques s'appliquent une fois. Des déclarations contradictoires sont une erreur : deux valeurs différentes à une même position ; un remplacement entier et une autre déclaration de valeurs sur le même chemin ; deux conversions de type différentes ; un `ajout` ou un `retrait` combiné à une autre nature sur le même chemin.
2. **Un test « seul écart » par plan**, qui cite toutes les issues du plan.
3. **Un échec attendu par plan** pour la comparaison stricte, rattaché à **la première transition de la liste qui porte le plan**, et non un échec attendu par issue. Trois raisons :
   - une comparaison est un seul test, et la compter une fois par issue fausserait le bilan ;
   - la régénération porte sur un plan entier, donc sur toutes ses transitions à la fois, et ne lève jamais une issue seule ;
   - le harnais attend une seule issue par échec attendu (`MOTIF_ISSUE`, `tests/harnais.R:87`), contrat partagé avec la batterie de concordance.

**(e) Restes de doubles sans tolérance (point 9.5 (ii)).** Pour un plan listé, un double de la référence commitée qu'aucune clé ne classe n'est admis que dans deux cas : son type est converti depuis `double`, ou il est retiré avec le type déclaré `double`. Le test strict des restes n'est un échec attendu **que si des restes existent** dans les références commitées ; sinon il reste ordinaire. Cet écart au code de #37 est voulu. Une transition sans reste en ferait sinon un succès inattendu, et c'est le cas de B4 : `delai_declaration` est classé exact (`tests/reference/outils_reference.R:76`). Une liste oubliée après la régénération reste relevée par (c).

**(f) Garde « entrée différente » (point 3.2) sous transition.**

1. **Constat** (mesure d'`architect`, *vérifiée*, script hors dépôt sur le diff de `coder`, environnement cloud). On permute les lignes de l'entrée de référence (`set.seed(1)`, `sample.int`) et on construit R1. L'objet diffère de `tests/reference/R1.tsv` sur 23 chemins. Trois sont des chaînes : `fiche/empreintes/donnees` et les deux `@empreinte` des tables résumées. Les vingt autres sont des doubles sous tolérance. On déclare ces trois chemins en `valeur de chaîne`, avec les valeurs de l'objet : `seul_ecart()` rend `TRUE`. Une entrée **réellement différente** passe donc le test « seul écart » : sans garde, la transition absorbe le point 3.2.
2. **Règle.** Une transition sur `fiche/empreintes/donnees` est admise à trois conditions :
   - (i) sa nature est `valeur de chaîne`, sans `positions` ;
   - (ii) l'union du plan déclare aussi un changement de `fiche/empreintes/representation`, car seule une nouvelle définition de la représentation canonique change l'empreinte d'une entrée inchangée (ADR 0011, point 10) ;
   - (iii) un **test ordinaire de garde**, distinct du test « seul écart », prouve que l'entrée est inchangée. Il calcule le texte canonique de l'entrée de référence par le package, remplace l'en-tête de la première ligne (texte avant la première tabulation, égal à l'en-tête courant) par la valeur `fiche/empreintes/representation` de la référence, et exige que le MD5 obtenu soit égal à `fiche/empreintes/donnees` de la référence. Il exige aussi que les deux représentations diffèrent.
3. **Faisabilité** (mesure d'`architect`, *vérifiée*). La première ligne du texte actuel est `tablexp canonique 1<TAB>100000<TAB>7`. Son MD5 redonne `f3519cc1b73ab0d1fcc6ad89dc6d595c`. Le même texte avec l'en-tête `tablexp canonique 0` donne `fe300026706602afcd22e97ecb08c5fd` : l'en-tête entre bien dans l'empreinte.
4. **Si la preuve échoue**, aucune transition n'est possible. Le changement est un **changement de l'entrée de référence** au sens du point 4.2 : régénération de tous les plans, tableau des grandeurs agrégées, visa. C'est notamment le cas d'une définition nouvelle qui changerait d'autres octets du texte de l'entrée que la première ligne.
   **Réserve** (M2 d'`audit`) : `entree_inchangee()` ne vérifie pas que l'objet a été construit sur l'entrée qu'on lui passe. C'est sans effet dans la batterie, qui construit chaque plan sur `jeu_reference()` et passe ce même jeu à la garde. Le contrôle est à compléter avec #35, premier usage réel : le MD5 du texte de l'entrée, sous la représentation courante, doit être égal à l'empreinte des données de l'objet.
5. **Trois causes au lieu de deux.** Le point 3.2 nomme deux causes d'une entrée différente. Il en compte désormais une troisième : la définition de la représentation canonique a changé. `imprimer_comparaison()` la nomme quand `fiche/empreintes/representation` diffère entre la référence et l'objet, avec les deux valeurs, et précise qu'une entrée inchangée se prouve par la garde.
6. **Accord avec l'ADR 0011** (point 2.5, statut proposé). La règle réalise ce que cet ADR demande : la garde de la batterie « honore » la transition de #35, déclarée en `valeur de chaîne` sur les deux chemins pour les six plans, sans s'y dissoudre. La preuve « hors R » qu'il exige dans le commit de #35 reste due : elle ne dépend pas de `tools::md5sum`. La garde de la batterie en est la forme mécanique et permanente pendant la transition (`CLAUDE.md`, « Workflows », principe 7).
7. **Lignes `@empreinte` des tables résumées** (`RESUMES_PAR_EMPREINTE`). Ce sont des résultats de l'étape `donnees`, non l'entrée : elles relèvent de la `valeur de chaîne` ordinaire. Le constat de (f) 1 montre que c'est la garde, et non elles, qui distingue une entrée permutée.

**(g) Transitions attendues de B4**, à titre d'illustration et sous réserve de la décision du mainteneur sur l'ADR 0011 (Q2 (a)). Elles sont déclarées dans les commits de #35 et #42 :

- **#35, plans R1 à R6** : `fiche/empreintes/representation` en `valeur de chaîne` (`tablexp canonique 2`) et `fiche/empreintes/donnees` en `valeur de chaîne`, sous la garde de (f) ;
- **#42, plans R1 à R6** :
  - `fiche/version_fiche` en `valeur` (2) ;
  - `fiche/@noms` en `valeur de chaîne`, sans `positions` (21 noms) ;
  - huit `retrait`, chacun avec son type et sa longueur : `fiche/transition/@noms`, `…/depart`, `…/arrivee`, `fiche/periode/@noms`, `…/debut`, `…/fin`, `fiche/delai_declaration` et `fiche/segmentation`.

Toute autre ligne du tableau avant / après de la régénération unique est une régression, conformément à l'ADR 0011 (« Effet sur les résultats »).

> **Lecture du point 9.5 après la présente annotation.** Quand un commit change un résultat avant la régénération des références, il déclare sa transition dans `TRANSITIONS_EN_COURS` (`tests/test_reproductibilite.R`). Une transition porte l'issue, les plans et les changements admis. Chaque changement nomme un chemin et l'une des cinq natures `type`, `valeur`, `valeur de chaîne`, `ajout`, `retrait`, déclarée exactement. Pour chaque plan listé, les changements de toutes ses transitions s'unissent, puis :
> (i) un test ordinaire exige que tout écart soit déclaré et que tout changement déclaré soit observé sur la référence commitée ;
> (ii) la comparaison stricte est un échec attendu, rattaché à la première transition de la liste qui porte le plan ; le test des doubles sans tolérance l'est aussi, si la référence commitée en porte ;
> (iii) un changement de `fiche/empreintes/donnees` n'est admis qu'avec un changement de `fiche/empreintes/representation` et la preuve, par un test ordinaire, que l'entrée est inchangée ; sinon, c'est un changement de l'entrée de référence (point 4.2).
> Le commit des références de la session principale retire la transition. Un plan resté listé fait échouer la batterie.

**Effet sur les résultats** : aucun. La règle n'organise que les tests. Le point (f) 5 change une ligne de l'impression de la comparaison, non une grandeur.

**Soumis au mainteneur** : (f) étend le point 3.2, qui est un contrat partagé (critère de non-régression). Cette extension lui est soumise avec l'ADR 0011, dont elle réalise le point 2.5.

Issues : #47 ; #35 et #42 (premiers emplois) ; #37 (mécanisme d'origine). ADR 0011 (proposé). Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 19 octobre 2026 (quatrième) — extension du point 3.2 actée par le mainteneur (décision M64) ; plusieurs transitions d'une même issue à plans disjoints

Rédigée par `architect` d'après la décision du mainteneur du 19/10/2026 (M64, `docs/feuille-de-route.md`, § 4), rapportée par la session principale de la branche `claude/fiche-serialisation` (B4, PR #51). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Point 3.2 étendu : acté.** L'extension de la garde « entrée différente » sous transition, soumise par la troisième annotation du 19/10/2026 (point (f) ; mise en œuvre dans `tests/test_reproductibilite.R` au commit `7ada1f1`, annotation au commit `4f59467`), est **actée par le mainteneur** avec l'acceptation de l'ADR 0011 (M64). La mention « Soumis au mainteneur » de la troisième annotation se lit désormais « acté (M64) ». La **réserve M2** d'`audit` reste ouverte : la garde est à compléter **avec #35**, premier usage réel (le MD5 du texte de l'entrée, sous la représentation courante, doit être égal à `fiche/empreintes/donnees` de l'objet), dans le commit de #35.

**(b) Plusieurs transitions d'une même issue, à plans disjoints.** La troisième annotation, (a), admet « une transition par issue » ; `valider_transitions()` refuse aujourd'hui une issue en double, même sur des plans disjoints (`tests/test_reproductibilite.R:382`, témoin « issue en double » `:1615`, *vérifié* par lecture à `4f59467`). Or le retrait de `fiche/segmentation` par #42 n'a pas la même structure sur tous les plans : `character` de longueur 0 dans R2, de longueur 1 dans R1, R3, R4, R5 et R6 (*vérifié* : `grep -n 'fiche/segmentation' tests/reference/R*.tsv`) ; une nature `retrait` déclare un type et une longueur exacts ((b) de la troisième annotation), si bien qu'une seule transition sur R1 à R6 ne peut pas le déclarer. Décision : une issue **peut porter plusieurs transitions, à condition que leurs plans soient deux à deux disjoints**. Conséquences :

1. `valider_transitions()` refuse deux transitions d'une même issue qui partagent un plan (motif nommé), et non plus toute issue en double ; témoins : deux transitions d'une même issue à plans disjoints → liste bien formée ; deux transitions d'une même issue à plans communs → refus. Le témoin actuel « issue en double » (`#901` sur R1 puis sur R2, plans disjoints) deviendrait une liste bien formée : il est à réécrire sur des plans communs.
2. L'union par plan ((d) 1 de la troisième annotation) et le rattachement de l'échec attendu à la première transition qui porte le plan ((d) 3) sont inchangés : un plan n'est porté que par une transition de chaque issue, et l'issue citée est la même.
3. Dans (a) de la troisième annotation, « une transition par issue » se lit « une transition par issue et par plan ».

La modification et ses témoins entrent dans le commit de #42 (`coder-approfondi` → `audit`), qui en est le premier usage. Le point 9.5 reste la règle.

**Effet sur les résultats** : aucun. La décision n'organise que les tests.

Issues : #42, #35, #47. ADR 0011 (accepté, M64). Décision M64.

## Annotation du 20 octobre 2026 — garde « entrée différente » (point 3.2) : limite de `entree_inchangee()` quand une nouvelle représentation change le corps du texte de l'entrée

Rédigée par `architect` d'après un constat de `/code-review` lors de la revue finale de B4 (règle 10), branche `claude/fiche-serialisation`, PR #51, tête `da565c7`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. **Rien n'est implémenté** : l'annotation consigne une limite et ce qu'il faudra faire le jour où elle sera atteinte.

**(a) Constat.** `entree_inchangee()` (`tests/test_reproductibilite.R:558-586`) reconstruit le texte canonique de l'entrée de référence sous l'ancienne représentation de la façon suivante : elle prend le texte courant, produit par le package, et remplace **seulement** l'en-tête de sa première ligne (les octets avant la première tabulation) par la valeur `fiche/empreintes/representation` de la référence. Le reste du texte est gardé tel quel, y compris la fin de la première ligne (nombre de lignes, nombre de colonnes). La garde **suppose** donc qu'une nouvelle représentation ne change rien d'autre que cet en-tête pour l'entrée de référence.

**(b) Pourquoi c'était vrai pour B4.**
- **#35** change l'écriture des doubles. Or les colonnes à rôle de l'entrée de référence sont `integer` (`id_contrat`, `id_tete`), `character` (`sexe`, `cause_sortie`) et `Date` (`date_naissance`, `date_entree`, `date_sortie`, de stockage double mais écrites en dates ISO, non en doubles). Aucune colonne n'est un double nu (*vérifié* à `da565c7`, `typeof` des colonnes de `jeu_reference()`).
- **#19** ne change l'écriture des dates qu'hors de [1000, 9999], alors que les dates de l'entrée de référence vont de 1930 à 2024.

Mesure à `da565c7` (*vérifiée*) : première ligne `tablexp canonique 2<TAB>100000<TAB>7`, MD5 `35ca55371e72f0f0103993d70e3a64d3`, égal à `fiche/empreintes/donnees` de `tests/reference/R1.tsv`.

**(c) Nature de la limite.**
1. **Déjà prévue en principe.** La troisième annotation du 19/10/2026, (f) 4, range dans les échecs de la preuve « une définition nouvelle qui changerait d'autres octets du texte de l'entrée que la première ligne ». Elle renvoie alors au changement de l'entrée de référence du point 4.2.
2. **L'erreur est conservatrice** (*raisonnement*). Un futur changement de représentation qui modifie l'écriture d'un type présent dans l'entrée (`integer`, `character`, `Date`) ou la forme de la première ligne ferait échouer la garde **à tort** : elle conclurait que l'entrée a changé (message « l'entrée a changé », `tests/test_reproductibilite.R:585`). La garde ne peut pas, à l'inverse, conclure à tort que l'entrée est inchangée, sauf collision MD5, hypothèse non retenue.
3. **Le diagnostic serait inexact.** Dans ce cas, l'entrée n'a pas changé : seul son texte a changé. Suivre la voie du point 4.2 (régénération de tous les plans, tableau des grandeurs agrégées, mention « l'entrée a changé » dans le commit) consignerait une cause fausse et ferait perdre le tableau avant / après grandeur par grandeur de la fiche.

**(d) Ce qu'il faudra faire à ce moment-là.** La branche qui modifie l'écriture d'un type présent dans l'entrée de référence, ou la forme de la première ligne du texte canonique, choisit par annotation du présent ADR, **avant** son commit `moteur:`, l'une des voies suivantes :
1. **Écrivain de la représentation précédente conservé le temps de la transition**, dans les tests et non dans le package : une copie figée, indépendante du moteur, à la manière de `texte_dates()` (`tests/reference/outils_reference.R`, #19). La garde calcule alors le texte de l'entrée sous l'ancienne représentation avec cet écrivain, au lieu de remplacer l'en-tête, et exige son MD5 égal à `fiche/empreintes/donnees` de la référence. Le contrôle de la réserve M2 (MD5 du texte courant égal à l'empreinte de l'objet) reste inchangé. L'écrivain figé est retiré par le commit des références qui ferme la transition. C'est la voie mécanique (`CLAUDE.md`, « Workflows », principe 7) : **recommandée**.
2. **Preuve hors de R de l'entrée inchangée**, comme pour #35 (ADR 0011, point 2.5), consignée dans le commit. Elle complète la voie 1 sans la remplacer : seule, elle laisserait la garde de la batterie en échec.
3. **Voie du point 4.2 assumée**, quand le changement de représentation coïncide avec un vrai changement de l'entrée (par exemple une modification du simulateur) : régénération de tous les plans, tableau des grandeurs agrégées, visa.

Dans tous les cas, le message de la garde devra nommer cette cause possible. Une garde qui échoue alors que seule `representation` est déclarée changée signale une nouvelle définition qui touche le corps du texte, et non une entrée changée : c'est le diagnostic à poser d'abord.

**Effet sur les résultats : aucun.** Aucun code n'est modifié ; la garde est inchangée et reste juste pour B4 ((b)).

Issues : #35, #19, #47 (garde de la troisième annotation, (f)). ADR 0011, points 2.5 et 10. Branche `claude/fiche-serialisation`, PR #51.

## Annotation du 20 octobre 2026 (seconde) — `fiche/empreintes/resultat` et `fiche/empreintes/code` : comparaison de forme par jeton, limitée à ces deux chemins, valeurs réelles dans l'en-tête (#67)

Rédigée par `architect-approfondi` d'après la décision du mainteneur du 20/10/2026 (M69, point 4 ; `docs/feuille-de-route.md`, § 4). Branche `claude/fiche-rapport`, PR #68, à `af54361`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Elle tranche le risque (1) du § 1.5 de la feuille de route **avant** le commit de #67, comme le prévoit l'ordre des commits.

**(a) Problème.** #67 calcule deux grandeurs qui valent `NA` dans R1 à R6 depuis leur création (ADR 0011, point 11, et annotation du 20/10/2026, cinquième) :
- `fiche/empreintes/resultat` n'est valable que **sur la même machine** (ADR 0011, point 11.2). R4 et R5 diffèrent d'un ulp entre la plateforme de référence et un autre hôte (ADR 0011, contexte, mesure 6) ;
- `fiche/empreintes/code` change à **chaque commit `moteur:`**.

Comparées en valeur, la première ferait échouer la batterie sur tout autre exécuteur, et la seconde demanderait une régénération à chaque commit `moteur:`.

**(b) Décision : option (a), jeton.**
- **Où.** La substitution se fait dans `aplatir_construction()` (`tests/reference/outils_reference.R:238`) et nulle part ailleurs. Le producteur et la batterie passent tous deux par cette fonction : la substitution est donc la même des deux côtés.
- **Quoi.** La valeur de chacun des deux chemins `fiche/empreintes/resultat` et `fiche/empreintes/code` est remplacée par le jeton `"<md5>"` (chaîne, longueur 1) **si et seulement si** c'est un `character` de longueur 1 de la forme `^[0-9a-f]{32}$`.
- **Toute autre valeur est gardée telle quelle** : `NA`, majuscules, longueur ou type différents. Elle est donc comparée exactement au jeton de la référence, et la comparaison relève un écart. Une empreinte redevenue `NA` par régression, ou mal formée, est ainsi détectée.
- **Structure inchangée.** Le chemin, le type et la longueur restent comparés (point 3.1), et le jeton relève de la classe exacte (point 3.4).

**(c) Condition 1 — portée fermée.** Le jeton ne s'applique qu'aux **deux chemins nommés**, jamais par une règle générique sur la forme hexadécimale. Une telle règle masquerait deux sortes de grandeurs exactes et portables :
- `fiche/empreintes/donnees`, comparée en premier par la garde « entrée différente » (point 3.2) ;
- les lignes `@empreinte` des tables résumées (point 1.2 ; `tests/reference/R1.tsv:47-61`, *vérifié* : cinq lignes `@empreinte` de 32 caractères hexadécimaux).

**(d) Condition 2 — valeurs réelles dans l'en-tête, hors comparaison**, comme `fiche$versions` et `fiche$plateforme` (points 2.2 et 7.1).
- `entete_reference()` (`tests/reference/outils_reference.R:750-755`) écrit deux clés, `fiche$empreintes/resultat` et `fiche$empreintes/code`, sur le modèle des clés `fiche$versions/…`.
- Ces valeurs disent de quel code et de quel résultat la référence a été produite sur la plateforme de référence.
- La comparaison ne les lit jamais.

**(e) Ce qui reste comparé exactement** :
- `fiche/empreintes/statut_resultat_code` ;
- `fiche/empreintes/representation_resultat`, si l'annotation de l'ADR 0011 est retenue ;
- `algorithme`, `representation`, `donnees`, `fichier` et `algorithme_fichier` ;
- toute autre grandeur.

**(f) Ce que le jeton ne teste pas.** Les propriétés des deux empreintes se testent dans les **batteries** (tests unitaires de #67), pas par les références :
- pour le résultat : identité sur deux constructions et au rejeu sur la même machine ; sensibilité à un ulp ; insensibilité à `execution`, `fiche$versions` et `fiche$plateforme` ; recalcul hors R ;
- pour le code : `NA` exclu ; égalité au recalcul sur `R/*.R` de l'arbre installé.

La référence ne vérifie que la **forme**.

**(g) Format inchangé : `tablexp reference 1`.**
- Le point 9.2 réserve l'incrément aux changements de grammaire (type, ligne `@`, échappement), et le jeton n'en introduit aucun : c'est une chaîne valide.
- La présente annotation modifie le **périmètre** (point 1.1 : deux valeurs remplacées par un jeton) et l'**en-tête** (points 2.2 et 7.1 : deux clés).
- Les six fichiers sont de toute façon régénérés par la régénération unique de la branche (étape (9) du § 1.5).
- Option écartée : `tablexp reference 2`, une version de format sans changement de grammaire.

**(h) Options écartées.**
- **Retrait des deux chemins de l'aplatissement**, comme `fiche$versions` et `fiche$plateforme` (`tests/reference/outils_reference.R:242`). On perdrait le contrôle de structure (présence, type, longueur) et la détection d'une empreinte redevenue `NA`.
- **Règle générique sur la forme hexadécimale** : exclue par la condition 1.
- **Comparaison en valeur** : voir (a).

**(i) Témoins** (point 3.6), dans `tests/test_reproductibilite.R`, sur des copies temporaires :
1. une empreinte de résultat ou de code `NA` ou mal formée donne un écart sur son chemin ;
2. une altération de `fiche/empreintes/donnees` reste « entrée différente » : le jeton ne s'y applique pas ;
3. une ligne `@empreinte` altérée reste un écart ;
4. l'en-tête porte les deux valeurs réelles, et une modification de ces valeurs dans l'en-tête ne change pas la comparaison ;
5. l'aller-retour `lire(ecrire(aplatir(x)))` reste `identical`.

**(j) Transition #47** (troisième annotation du 19/10/2026), pour les six plans :
- `fiche/empreintes/resultat` et `fiche/empreintes/code`, de `NA` à `"<md5>"` : nature « valeur de chaîne » ;
- `fiche/empreintes/statut_resultat_code` : « valeur de chaîne » ;
- la création de `representation_resultat` et le changement de `fiche/empreintes/@noms` suivent l'annotation de l'ADR 0011.

**Effet sur les résultats : aucun** par cette annotation. Elle fixe la forme de comparaison avant le code de #67.

Issues : #67 ; #47. Décision M69. ADR 0011, point 11 et annotation du 20/10/2026 (cinquième). Branche `claude/fiche-rapport`, PR #68.

## Annotation du 20 octobre 2026 (troisième) — renvois périmés au code (constat m6 de la revue finale de `claude/fiche-rapport`)

Rédigée par `architect` en fin de branche `claude/fiche-rapport` (PR #68, à `63b4bc5`), d'après le constat mineur m6 de la revue finale d'`audit` (effort `high`). Le texte ci-dessus, annotations comprises, n'est pas réécrit : la présente annotation dit seulement où se lisent aujourd'hui les objets que deux passages désignent.

**(a) Troisième annotation du 17/10/2026, (e), « Corrections »** : `octets_chaines()` n'est plus en `R/rapport.R:41`. Elle est définie en `R/rapport.R:106` à `63b4bc5` (en `:57` à `2146717`). Depuis #22, point 1 (`b1ed03b`), elle écrit par blocs bornés par `bornes_blocs()` (`R/rapport.R:83`), aux mêmes octets. La règle que suit l'outillage est inchangée : refus des chaînes indéterminées, jamais de conversion. L'outillage l'applique par `utf8_ou_refus()` (`tests/reference/outils_reference.R:13`, `:162`).

**(b) Annotation du 18/10/2026, complément (e), point 3.3** : `colonne_canonique()` (`R/rapport.R:109`) n'existe plus. Elle a été retirée par l'écriture canonique de B4 (`4610d17`, ADR 0011, point 7). L'écriture `sprintf("%.17g", x + 0)` se lit aujourd'hui dans la fonction locale `doubles_texte()` d'`ecrire_valeurs()`, forme « texte » (`R/rapport.R:240-246` à `63b4bc5`). L'outillage des références l'appelle par `tablexp:::ecrire_valeurs(v, "texte", n)` (`tests/reference/outils_reference.R:223`). Le constat est inchangé : −0 s'écrit 0. Mesure d'`architect` du 20/10/2026 (*vérifiée*) : `ecrire_valeurs(c(-0, 0), "texte", "t")$octets` vaut `30 0a 30 0a`, soit « 0 », « 0 ».

**Mesures** (`architect`, 20/10/2026, *vérifié*) :
- `grep -n '^octets_chaines\|^bornes_blocs\|sprintf("%.17g", x + 0)' R/rapport.R` à `63b4bc5` rend les lignes 106, 83, 242 et 244 ;
- `git log -S'colonne_canonique <- function' -- R/` rend `4610d17` (dernier commit qui touche la définition) et `125f3a3` (création).

Les numéros de ligne cités ici datent de `63b4bc5` : le nom de l'objet fait foi.

**Effet sur les résultats : aucun.** Aucun code n'est modifié par cette annotation.

Issues : #22 (point 1) ; #67. ADR 0007, annotation du 20/10/2026 (seconde). Branche `claude/fiche-rapport`, PR #68.

## Annotation du 7 novembre 2026 — plans R7 et R8 (#32, #166) ; 83 clés de `TOLERANCES` qualifiées par l'étape ; `tables_reference` et `SANS_REFERENCE` portés par plan ; point 4.1 amendé pour R9 (seconde entrée, décidée, non codée)

Rédigée par `architect` sur la branche `claude/positionnement-smr` (B14, PR #173), à `486547b`, d'après les décisions du mainteneur du 07/11/2026 (M295 à M299, `docs/feuille-de-route.md`, § 4) et les avis d'`actuary` qu'elles retiennent. Le texte ci-dessus, annotations comprises, n'est pas réécrit. C'est l'annotation datée que les points 3.4 et 9.3 exigent pour toute modification de `TOLERANCES`. Elle précède la création de R7, R8 et R9 sur la CI (M298), comme la première et la seconde annotation du 17/10/2026 ont précédé celle de R6.

**(a) Points 3.4 et 9.3 : 83 clés ajoutées à `TOLERANCES` (`ddc67ba`, #166, M296).**

1. **Décompte.** `TOLERANCES` passe de 23 à 106 clés. Les 23 clés existantes sont inchangées : les 18 noms nus du point 3.4 et les 5 clés qualifiées de Kaplan-Meier (seconde annotation du 17/10/2026, (b)). Les 83 clés nouvelles commencent toutes par `validation/` ou `importance_exclusions/` : **36 exactes, 15 à 1e-14, 32 à 1e-12**. La liste qui fait foi est le bloc de `TOLERANCES` de `tests/reference/outils_reference.R` au commit `ddc67ba`, l. 104 à 193 : du commentaire « Validation et importance des exclusions (R8, #166) » à la fin du vecteur. `486547b` ne touche pas ce fichier. Le tableau ci-dessous en est le relevé ; l'accolade groupe les colonnes d'un même préfixe.

| Classe | Clés (83) | Justification (`actuary`, commentaire du bloc) |
|---|---|---|
| **exacte** (36) | `validation/parametres/{plage_ages, tranches_age, niveau, replications, n_max_wilcoxon_exact, n_max_runs_exact}` ; `validation/resultat/cellules/qx_table` ; `validation/resultat/sous_groupes/{cellules_retenues, observes}` ; `validation/resultat/sequences_runs/{positifs, negatifs, runs}` ; `validation/resultat/monte_carlo/{replications, tirages_effectues}` ; `validation/diagnostics/etats/evenements` ; `validation/diagnostics/{evenements_sans_attendu, evenements_hors_plage, evenements_total}` ; `importance_exclusions/parametres/niveau` ; `importance_exclusions/resultat/retraits/{evenements_retires, exposition_jours_retiree}` ; `importance_exclusions/resultat/cellules_niveau_a/exposition_jours_retiree` ; `importance_exclusions/resultat/cellules_niveau_b/exposition_jours_retiree` ; `importance_exclusions/resultat/smr_comparateur_1/{observes, evenements_sans_exposition_retenue}` ; `importance_exclusions/resultat/smr_comparateur_2/{observes, evenements_sans_valeur_table, evenements_taux_table_egal_un, evenements_sans_attendu, evenements_hors_plage, observes_conserves}` ; écho du plan dans la fiche : `validation/{plage_ages, tranches_age, niveau, replications}`, `importance_exclusions/niveau` | paramètres déclarés, dénombrements (doubles à valeur entière), recopie de la table reçue (`qx_table`, aucune opération) |
| **1e-14** (15) | `validation/resultat/cellules/{exposition_centrale, taux_brut}` ; `validation/diagnostics/exposition_hors_plage` ; `importance_exclusions/resultat/retraits/exposition_centrale_retiree` ; `importance_exclusions/resultat/cellules_niveau_a/{exposition_centrale_retiree, exposition_centrale_conservee, taux_conserves, attendus_comparateur_1}` ; les quatre mêmes colonnes sous `importance_exclusions/resultat/cellules_niveau_b/` ; `importance_exclusions/resultat/smr_comparateur_1/{rapport_variance, exposition_centrale_sans_exposition_retenue}` ; `importance_exclusions/resultat/smr_comparateur_2/exposition_centrale_hors_plage` | sommes, produits et quotients IEEE sans `libm` ; `rapport_variance` à 1e-14, arithmétique seule (M296, (a)) |
| **1e-12** (32) | `validation/resultat/cellules/{taux_table, attendus, probabilite_brute, residu_reponse, residu_pearson, residu_deviance, fluctuation_inf_exacte, fluctuation_sup_exacte, fluctuation_inf_asymptotique, fluctuation_sup_asymptotique}` ; `validation/resultat/statistiques/valeur` ; `validation/resultat/sous_groupes/{attendus, smr, borne_inf_exacte, borne_sup_exacte, p_inferieure, p_superieure, p_centrale}` ; `importance_exclusions/resultat/smr_comparateur_1/{attendus, smr, borne_inf_exacte, borne_sup_exacte, borne_inf_asymptotique, borne_sup_asymptotique}` ; sous `importance_exclusions/resultat/smr_comparateur_2/`, les six mêmes colonnes, plus `attendus_conserves` et `smr_conserves` | `log1p`, `exp`, racines, `qpois`, `qgamma`, `ppois`, `pnorm`, `pchisq`, Monte-Carlo |

2. **Règle de la clé qualifiée, élargie.** La seconde annotation du 17/10/2026, (a), admettait une clé qualifiée `<table>/<colonne>`. La clé qualifiée est désormais **tout suffixe du chemin, préfixé par l'étape quand la table est générique**. Quatre formes, toutes sous `etapes/` ou `fiche/plan/etapes/` : `<étape>/resultat/<table>/<colonne>`, `<étape>/parametres/<paramètre>`, `<étape>/diagnostics/…` et `<étape>/<paramètre>` pour l'écho du plan dans la fiche. Le mécanisme de recherche ne change pas : le suffixe le plus long l'emporte (`cles_de()` et `tolerance_de()`, `tests/reference/outils_reference.R:686` et `:691`, identiques à `074f769`). Seule change la règle de rédaction des clés. `actuary` juge l'élargissement acceptable (M296, (b)).
3. **Règle pour les étapes ultérieures.** Une étape nouvelle (`positionnement`, #167 ; `homogeneite`, #168) qualifie **ses propres** clés par son nom d'étape, dans le commit qui crée ses grandeurs (point 9.1). Elle ne s'appuie sur aucune clé nue existante. Ainsi une table générique (`cellules`, `statistiques`…) d'une étape nouvelle ne reçoit aucune classe sans passer par la règle de complétude du point 3.4.
4. **Doublons de clés nues, sans reclassement.** Quinze des 83 clés doublent une clé nue préexistante de même classe : `niveau` (4), `exposition_centrale` (1), `borne_inf_exacte` (3), `borne_sup_exacte` (3), `borne_inf_asymptotique` (2), `borne_sup_asymptotique` (2). Les clés nues sont conservées : elles servent R1 à R7. Aucun chemin ne change de classe (M296).
5. **Limite connue.** Les clés nues `niveau`, `exposition_centrale` et `borne_*` classeraient **en silence** une colonne homonyme d'une étape nouvelle qui n'aurait pas déclaré sa clé qualifiée. La règle de complétude ne s'y déclenche pas. Une issue est proposée pour lever cette limite (session principale, sur accord du mainteneur).

**Mesures** (`architect`, 07/11/2026, R 4.3.3 sur le poste de la session, package installé depuis l'arbre à `486547b` dans une bibliothèque temporaire) :
- décompte, *vérifié* : `length(TOLERANCES)` = 106 ; parmi les clés en `^(validation|importance_exclusions)/`, 83, dont 36 à 0, 15 à 1e-14, 32 à 1e-12 ; quinze derniers segments de ces clés figurent parmi les noms de `TOLERANCES`, répartis comme au point 4 ;
- absence de reclassement, *vérifiée* : sur les doubles aplatis de R1 à R8 (`aplatir_construction()` sur `jeu_reference()`), `tolerance_de()` sous `TOLERANCES` de `074f769` et sous celle de `486547b` donne 0 classe changée pour chaque plan et 0 double sans classe ; R8 compte 112 doubles, dont 68 classés par une clé nouvelle et 44 par une clé existante ;
- limite (point 5), *vérifiée* : `tolerance_de("etapes/positionnement/resultat/cellules/exposition_centrale")` rend la clé `exposition_centrale`, classe 1e-14. `doubles_sans_tolerance()` sur ce chemin et sur `etapes/positionnement/resultat/cellules/taux_positionne` ne relève que le second. La colonne homonyme est donc classée sans contrôle.

**(b) Point 4.3 : lignes R7 et R8 ; `tables_reference` par plan.** Le tableau du point 4.3 se complète ainsi (`plans_reference()`, `tests/reference/outils_reference.R`, à `ddc67ba`) :

| Id | Description | Segmentation | Délai | Convention | `par_annee` | `estimateurs` | `niveau` | Étapes et champs ajoutés |
|---|---|---|---|---|---|---|---|---|
| R7 | Kaplan-Meier sous `age_atteint_annee` (R3 avec `kaplan_meier`), #32, `074f769` | `sexe` | 0 | `age_atteint_annee` | `FALSE` | `poisson`, `binomial`, `kaplan_meier` | 0,95 | aucun |
| R8 | validation et importance des exclusions (R1 avec une table importée), #166, `ddc67ba` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 | `exclusions = c("entree_manquante", "sexe_manquant")` ; `validation` : `table_reference = "tv"`, `relation_table = "independante"`, `plage_ages = c(20, 90)`, `tranches_age = c(20, 50, 70)`, `niveau = 0.95`, `replications = 999` ; `importance_exclusions` : `niveau = 0.95` ; `graine = 20261107` (`GRAINE_MONTE_CARLO_R8`, distincte de la graine du jeu) ; `tables_reference` : `tv`, table de statut `importee`, âges 20 à 90, H et F, en valeurs littérales (`QX_TABLE_R8`) |

Trois précisions :
- La phrase « `etapes$donnees$exclusions = character(0)` » du point 4.3 reste vraie pour R1 à R7. **Elle ne l'est plus pour R8**, qui déclare deux exclusions. Sur l'entrée de référence, ces exclusions ne touchent aucune ligne. Mesure *vérifiée* (`architect`, 07/11/2026) : `sapply(lignes_exclues, NROW)` vaut 0 et 0 ; `lignes_conservees` compte 100 000 lignes, autant que le jeu. Le retrait effectif est l'objet de R9 (point (d)).
- **`tables_reference` devient un champ par plan** de `plans_reference()`, à côté d'`identifiant`, `description` et `plan` : `NULL`, ou une fonction sans argument qui rend la liste nommée des objets `table_reference`. Elle est lue par `tables_du_plan()` et passée à `construire_table()` comme à `rejouer_fiche()` (ADR 0015). Elle l'est dans `tests/test_reproductibilite.R`, `tests/reference/produire_references.R`, `tests/controles/locale_c.R` et `tests/controles/locale_latin1.R`. C'est une fonction plutôt qu'une liste parce que `plans_reference()` est appelée avant le chargement de `tablexp` (commentaire de `tables_du_plan()`).
- **Pas de variante de R7 avec un délai de 90 jours** (M297) : #32 se ferme avec R7.

**(c) Point 3.7 : `SANS_REFERENCE`, vecteur nommé plan → issue de création.** La liste des plans sans fichier, `SANS_REFERENCE_17` (identifiants seuls, échec attendu renvoyant à `#17`), est devenue `SANS_REFERENCE`, vecteur nommé dont chaque nom est un plan et chaque valeur l'issue de création à laquelle renvoie l'échec attendu (`074f769`). Valeur à `486547b` : `c(R7 = "#32", R8 = "#166")` (`tests/test_reproductibilite.R:332`, *vérifiée*). R9 y entrera sous `#166`. Le reste du point 3.7 est inchangé : chaque plan quitte la liste dans le commit qui crée son fichier, et un succès inattendu fait échouer la batterie.

**(d) Point 4.1 : une entrée par plan, pour R9. Décidé (M295), non codé à `486547b`.**

1. **Amendement.** Le point 4.1 définissait une entrée unique, `jeu_reference()`, pour tous les plans. L'outillage portera désormais **une entrée par plan**, sur le modèle de `tables_reference` (point (b)) : un champ du plan dans `plans_reference()`, lu par l'outillage. L'entrée de R1 à R8 reste celle de `jeu_reference()`, à l'identique (`identical()`, critère du § 1.15 de la feuille de route). Le champ vaut dans toutes les parties de l'outillage qui tirent l'entrée : `tests/test_reproductibilite.R`, qui tire désormais chaque entrée distincte une fois et non plus « le jeu une fois » (point 3.8), `tests/reference/produire_references.R`, `tests/controles/locale_c.R` et `tests/controles/locale_latin1.R`.
2. **R9.** Même plan que R8, sur une **seconde entrée**, avec des défauts injectés par `simuler_portefeuille(defauts =)` sous une **graine propre aux défauts** (`defauts$graine`). Forme attendue, à confirmer au commit (1b') : même loi, même portefeuille et même graine que `jeu_reference()`. Le simulateur altère le jeu propre après son tirage complet, sous un seul `sous_graine(defauts$graine)` (`R/simulation.R`, commentaire l. 147). Au moins trois motifs, **un par classe de mesurabilité** de l'étape `importance_exclusions` : `id_contrat_manquant` (mesurable), `sexe_manquant` (non calculable faute de clé sous la segmentation `sexe`) et `entree_manquante` (non mesurable). Environ 500 lignes par motif, en **nombre fixe**. Source : avis d'`actuary`, recommandation acceptée (M295). La graine des défauts, les effectifs exacts et la liste `exclusions` du plan de R9 sont fixés au commit (1b') et consignés dans son message.
3. **Conséquences sur les points 3.2 et 4.2.** L'empreinte `fiche/empreintes/donnees` de R9 diffère par construction de celle de R1 à R8. Le contrôle « entrée différente » du point 3.2 compare chaque plan à son propre fichier : il est donc inchangé. Le point 4.2 s'étend à la seconde entrée. Le simulateur est figé aussi pour la graine des défauts et pour les déclarations de R9 : toute modification du chemin `defauts` de `simuler_portefeuille()` qui change le jeu tiré met R9 en « entrée différente » et suit la procédure du point 4.2. *Hypothèse non vérifiée* : sans effet sur R1 à R8, puisque leur entrée ne passe pas par `defauts` ; elle sera vérifiée au commit (1b') par `identical()` de `jeu_reference()`.
4. **Ordre prévu** (feuille de route, § 1.15) :
   - (1a) R7, `074f769` ;
   - (1b) R8, `ddc67ba` ;
   - `486547b` (commentaires de `ci.yml`) ;
   - la présente annotation ;
   - **(1b')** R9 et l'entrée par plan (`coder` → `audit`, visa d'`actuary`, `tests:`, échec attendu `R9 = "#166"`) ;
   - (1c) création de R7, R8 et R9 sur la CI, en mode `creation`, puis commit des trois fichiers par la session principale après visa d'`actuary` ;
   - (2) #82, à résultats identiques sur R1 à R9.
   
   #166 se ferme avec R8 et R9.

**Effet sur les résultats : aucun.** Aucun fichier de `R/` n'est modifié par `074f769`, `ddc67ba` ni `486547b` (`git diff --stat 2247794 486547b -- R/` vide, *vérifié*). Aucune référence n'existe encore pour R7, R8 ni R9. La présente annotation ne modifie aucun code.

Issues : #32, #166 ; limite (a) 5 : issue proposée ; #167, #168 (règle (a) 3). Décisions du mainteneur M295 à M298 (07/11/2026). Branche `claude/positionnement-smr`, PR #173.

**(e) Complément du 07/11/2026 : paramètres finals de R9 (commit (1b'), `9c5e4da`).** Rédigé par `architect` à `9c5e4da`, d'après le message de ce commit (`git log -1 9c5e4da`) et le code de `tests/reference/outils_reference.R` à cette tête (lu, l. 205 à 266). Il clôt les points laissés « à fixer au commit (1b') » par (d) 2 et vérifie l'hypothèse de (d) 3. Le texte de (a) à (d) n'est pas réécrit.

1. **Entrée.** Le champ `entree` de R9 vaut `reference_defauts` : `jeu_reference()` (même loi, même portefeuille, graine du jeu 20261016), altéré après son tirage complet par `simuler_portefeuille(defauts =)` (`jeu_reference_defauts()`). La forme attendue de (d) 2 est confirmée.
2. **Défauts.** Graine 20261108 (`GRAINE_DEFAUTS_R9`), **décision du mainteneur du 07/11/2026** (M300) : elle est distincte de 20261025, déjà employée par les tests unitaires (`test_importance_exclusions.R`, `test_simulation.R`) et par `tests/mesures/`. Trois motifs, 500 lignes chacun, en nombre fixe : `id_contrat_manquant`, `sexe_manquant` et `entree_manquante`. Cela fait 1 500 lignes, en ensembles disjoints, de cibles `deces`, `rachat` et `en_cours`.
3. **Exclusions du plan de R9** : `id_contrat_manquant`, `entree_manquante`, `sexe_manquant`. La liste diffère de celle de R8 par `id_contrat_manquant` : sans cette exclusion, les lignes porteuses du défaut seraient refusées (`ligne_invalide`).
4. **Reste du plan** : celui de R8 (point (b)), graine de Monte-Carlo 20261107 (`GRAINE_MONTE_CARLO_R8`) comprise.
5. **Forme du champ `entree`.** C'est un **nom**, résolu par `tirer_entree()` (`reference` pour R1 à R8, `reference_defauts` pour R9). Ce n'est pas une fonction comme `tables_reference` (point (b)). Le nom permet de tirer chaque entrée distincte une seule fois : `entrees_des_plans()` le fait, et refuse un plan dont le champ `entree` est absent ou n'est pas une chaîne. La remarque R1 de l'audit le demandait. L'amendement du point 4.1 ((d) 1) se lit donc « un champ du plan, nom d'entrée » et non « sur le modèle de `tables_reference` » quant à la forme.
6. **Empreinte des données de R9** (`fiche/empreintes/donnees`) : `f21fed51a5f95db1c2774709df000ba2`, relevée par `coder` puis `audit` (message de `9c5e4da`). Elle diffère de celle de R1 à R8, comme prévu en (d) 3.
7. **Hypothèse de (d) 3, « sans effet sur R1 à R8 » : désormais *vérifiée*.** `TOLERANCES`, `jeu_reference()`, les plans et les aplatis de R1 à R8 sont `identical()` à leur état à `3861528`, mesuré par `coder` puis par `audit` (message de `9c5e4da`).
8. **Limite.** R9 n'exerce pas la soustraction E(R ∪ S) − E(R) : les têtes porteuses sont mono-contrat. Cette soustraction est couverte par le test T4 de `tests/unitaires/test_importance_exclusions.R` (avis d'`actuary`).
9. **`SANS_REFERENCE`** (point (c)) vaut `c(R7 = "#32", R8 = "#166", R9 = "#166")` à `9c5e4da` (`tests/test_reproductibilite.R:334`, *vérifié* par lecture).
10. **Point 4.3, ligne R9** (`plans_reference()`, à `9c5e4da`) :

| Id | Description | Segmentation | Délai | Convention | `par_annee` | `estimateurs` | `niveau` | Étapes et champs ajoutés |
|---|---|---|---|---|---|---|---|---|
| R9 | validation et importance des exclusions sur une entrée à défauts injectés (R8 sur `reference_defauts`), #166, `9c5e4da` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 | `entree = "reference_defauts"` (graine des défauts 20261108, 500 lignes par motif `id_contrat_manquant`, `sexe_manquant`, `entree_manquante`) ; `exclusions = c("id_contrat_manquant", "entree_manquante", "sexe_manquant")` ; `validation`, `importance_exclusions`, `graine = 20261107` et `tables_reference` : ceux de R8 |

Le champ `entree` vaut `reference` pour R1 à R8. L'étape (1c) de (d) 4 (création de R7, R8 et R9 sur la CI) est la suivante.

**Effet sur les résultats de (e)** : aucun. `9c5e4da` ne modifie aucun fichier de `R/` (`git show 9c5e4da --stat`, *vérifié* : six fichiers, tous sous `tests/`) ; aucune référence n'est créée. Décision M300.

## Annotation du 7 novembre 2026 (seconde) — points 3.4 et 9.3 : clés de `TOLERANCES` toutes qualifiées par l'étape (#175, M301), invariants de structure, clés de `positionnement`, `validation` sous `positionnee` et `homogeneite` (#167, #168) ; R7, R8 et R9 créés

Rédigée par `architect` à l'étape (A) de la branche `claude/positionnement-smr` (B14, PR #173), à `0d3e45f`, d'après les messages de `a68e5aa`, `9cda1cc`, `7389e8e`, `5efa338` et `35da74b`, l'avis d'`actuary` sur #175 et la décision M301 du mainteneur. Le texte ci-dessus, annotations comprises, n'est pas réécrit. C'est l'annotation datée que les points 3.4 et 9.3 exigent pour toute modification de `TOLERANCES`. Numéros de ligne à `0d3e45f` ; le nom de l'objet fait foi (M77, (b)).

**(a) Point 3.4 : plus aucune clé nue (#175, `9cda1cc`, M301).**
1. **Règle.** Toute clé de `TOLERANCES` commence par le nom d'une étape (`exposition`, `brut`, `positionnement`, `homogeneite`, `validation`, `importance_exclusions`) ou par `fiche/` (écho du plan et des hypothèses hors `fiche/plan/etapes/`). La colonne « Grandeurs » du tableau du point 3.4 (noms nus) ne vaut plus comme clé : elle se lit désormais comme la liste des noms de colonnes dont chaque occurrence est classée par une clé qualifiée de même classe. Le mécanisme de recherche (`cles_de()`, `tolerance_de()`, `tests/reference/outils_reference.R:822` et `:827`) est inchangé.
2. **Opération de `9cda1cc`.** 23 clés retirées (les 18 noms nus et les 5 clés `kaplan_meier*/…`), 36 ajoutées (27 `brut/…`, 6 `exposition/…`, 3 `fiche/…`), de même classe ; **aucun reclassement** : 433 doubles de R1 à R9 comparés à l'état de `a68e5aa`, 0 reclassé, 0 sans classe (message de `9cda1cc`, mesure de `coder` et d'`audit`, *non remesuré ici*). Extension de #175 aux 23 clés non ancrées sur l'étape : avis d'`actuary`, validée par le mainteneur (M301).
3. **Invariants**, dans `tests/test_reproductibilite.R` (l. 804-895), pour chaque plan de référence : (a) aucune clé nue ; (b) tout double d'une étape (`etapes/<e>/` ou `fiche/plan/etapes/<e>/`) n'est classé que par des clés qui commencent par `<e>/` ; (c) tout double de la fiche hors `fiche/plan/etapes/` n'est classé que par des clés `fiche/…` ; (d) aucun chemin n'est classé par deux clés. Témoins sur copies en mémoire.
4. **Limite connue** (constat mineur de l'audit de #175, commentaire l. 873-877) : un double de premier niveau hors `etapes/` et `fiche/` (par exemple sous `avertissements/` ou la future `table/`) n'est couvert par aucun invariant. Aucun dans R1 à R9 ; aucun non plus sur une construction à `positionnement`, `homogeneite`, `validation` (`positionnee`) et `importance_exclusions` (mesure ci-dessous). À couvrir quand un premier apparaîtra.
5. **Annotation du 07/11/2026, (a) 4 et 5 : périmées.** Les « clés nues conservées, qui servent R1 à R7 » de (a) 4 n'existent plus depuis `9cda1cc`, et la limite de (a) 5 (classement silencieux d'une colonne homonyme) est levée par (1) et par l'invariant (b). Ces deux points ne sont pas réécrits ; ils se lisent avec le présent point. Les points (a) 1 à 3 restent vrais (le décompte de (a) 1 vaut à `ddc67ba`).

**(b) Clés des étapes nouvelles, déclarées dans le commit qui crée les grandeurs (règle (a) 3 de l'annotation précédente).**
- `7389e8e` (#167, (3b)) : **26** clés `positionnement/…` (11 exactes, 2 à 1e-14, 13 à 1e-12). Correction d'`actuary` sur la spécification : `positionnement/resultat/smr/attendus` et `positionnement/resultat/smr/smr` à **1e-12** au lieu de 1e-14.
- `5efa338` (#167, (3c)) : **2** clés `validation/resultat/cellules/smr_positionnement` et `validation/resultat/cellules/taux_positionne`, à 1e-12 (colonnes présentes sous la seule relation `positionnee`, ADR 0015, annotation du même jour).
- `35da74b` (#168, (4)) : **22** clés `homogeneite/…` (12 exactes, 4 à 1e-14, 6 à 1e-12). Le message de `35da74b` et le handoff de la session annoncent 25 : le décompte mesuré est 22 (*vérifié*, deux méthodes ci-dessous) ; l'écart est de rédaction, aucun double n'est sans classe.

**Décompte** (*vérifié* par `architect`, 07/11/2026 : bloc `TOLERANCES` de `tests/reference/outils_reference.R` extrait par `git show <sha>` et évalué sous R 4.3.3 ; recoupé par `grep -o '"homogeneite/[^"]*"' | sort -u | wc -l` = 22 et `"positionnement/…"` = 26) :

| SHA | Clés | exactes | 1e-14 | 1e-12 | nues |
|---|---|---|---|---|---|
| `ddc67ba`, `a68e5aa` | 106 | 40 | 22 | 44 | 18 |
| `9cda1cc` | 119 | 45 | 24 | 50 | 0 |
| `7389e8e` | 145 | 56 | 26 | 63 | 0 |
| `5efa338` | 147 | 56 | 26 | 65 | 0 |
| `35da74b`, `0d3e45f` | 169 | 68 | 30 | 71 | 0 |

**Mesure de complétude** (*vérifiée* par `architect`, R 4.3.3, `tablexp` installé depuis `git archive 0d3e45f` dans une bibliothèque temporaire, hors plateforme de référence) : sur `jeu_reference()` avec le plan de R1 plus `positionnement` (`smr`, `tv`, 20-90, 0,95), `homogeneite` (20-90, tranches 20/50/70, B = 199), `validation` (`positionnee`) et `importance_exclusions`, `aplatir_construction()` rend 147 doubles : 0 sans tolérance (`doubles_sans_tolerance()`), 0 mal classé au sens de (b), 0 classé par deux clés, 0 de premier niveau hors `etapes/` et `fiche/`.

**(c) Points 3.7 et 4.3 : R7, R8 et R9 créés (étape (1c), `a68e5aa`).** Mode `creation`, exécution 42389267990 ; MD5 de `tests/reference/R7.tsv`, `R8.tsv`, `R9.tsv` égaux à ceux du message (*vérifié* par `md5sum`) ; `SANS_REFERENCE` vide (`tests/test_reproductibilite.R:335`, *vérifié*) ; visa d'`actuary`. R1 à R6 inchangés depuis `2247794` (*vérifié*). Les clés de (b) ne touchent aucun de R1 à R9 (aucune de ces étapes n'est dans leurs plans) : elles serviront les plans de méthode de l'étape (R), créés selon le point 5.2 (visa du mainteneur pour la table positionnée, M287).

**Effet sur les résultats : aucun** par la présente annotation ni par `9cda1cc` (aucun `.tsv` modifié).

Issues : #175, #167, #168, #32, #166 ; #174 et #177 (types de colonnes de R8 et R9, hors périmètre). Décisions M296, M301, M287. Branche `claude/positionnement-smr`, PR #173.

## Annotation du 8 novembre 2026 — plans de méthode R10, R11 et R12 (#167, #168) ; R12 sous H0 vraie (M307) ; créations sur la CI ; point 5.2 précisé

Rédigée par `architect` sur la branche `claude/positionnement-smr` (B14, PR #173), à `fc08589`, d'après les messages des commits `b46aa0b`, `3e2af4f`, `bad9a70`, `6675952` et `fc08589` (`git log 6b173bf..fc08589`) et les décisions du mainteneur M307 à M309 (`docs/feuille-de-route.md`, § 4). Elle complète l'étape (R) du plan de la branche (§ 1.15).

**(a) Point 4.3 : lignes R10, R11 et R12** (`plans_reference()`, `tests/reference/outils_reference.R`, à `3e2af4f`, inchangées à `fc08589`). Les trois plans prennent l'entrée `reference` (`jeu_reference()`) ; graines de Monte-Carlo 20261113 à 20261115 (`GRAINE_MONTE_CARLO_R10` à `_R12`), absentes du reste du dépôt à `3e2af4f` (message du commit, `grep`).

| Id | Description | Segmentation | Délai | Convention | `par_annee` | `estimateurs` | `niveau` | Étapes et champs ajoutés |
|---|---|---|---|---|---|---|---|---|
| R10 | positionnement par SMR sur la table de R8 et validation de la table positionnée (plan de R8 avec les étapes `positionnement` et `validation` en relation `positionnee`), #167, `3e2af4f` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 | `exclusions` et `importance_exclusions` de R8 ; `positionnement` : `methode = "smr"`, `table_reference = "tv"`, `plage_ages = c(20, 90)`, `niveau = 0.95` ; `validation` de R8 avec `relation_table = "positionnee"` ; `graine = 20261113` ; `tables_reference` de R8 |
| R11 | test d'homogénéité entre segments (R1 avec l'étape `homogeneite`), #168, `3e2af4f` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 | `homogeneite` : `plage_ages = c(20, 90)`, `tranches_age = c(20, 50, 70)`, `replications = 999` ; `graine = 20261114` ; H0 fausse (facteur 0,6 sur F), témoin de puissance : p de Monte-Carlo au plancher |
| R12 | test d'homogénéité entre segments sous H0 (R5 avec l'étape `homogeneite`), #168, M307, `3e2af4f` | `sexe` | 0 | `plus_fine` | `FALSE` | `poisson`, `binomial` | 0,95 | `transition = c("en_cours", "rachat")` ; `homogeneite` de R11 ; `graine = 20261115` ; H0 exactement vraie (facteurs de rachat H = F = 1) : épingle le flux des réplications de l'homogénéité |

Le champ `entree` vaut `reference` pour R1 à R8 et R10 à R12, `reference_defauts` pour R9.

**(b) Points 3.7 et 5.5 : créations sur la CI.**

1. **R11 et R12** : mode `creation`, exécution 42465708495 (sur `3e2af4f`, 08/11/2026, 09:06 UTC, motif « #167, #168, M307 ») ; MD5 de l'artefact, vérifiés par `md5sum -c` : `R11.tsv` `af8a972f7fc64e9a2f4409f2ccca670b`, `R12.tsv` `bebe4468c518ebc8ac8126d0d9b321cc` (332 lignes chacun) ; R1 à R9 identiques au bit près aux fichiers commités, en-têtes exceptés ; visa d'`actuary` (création seule, aucune table finale) ; commit `6675952`.
2. **R10** : non commité à `6675952`, bien que visé par le mainteneur (M287, M308 : θ_F = 0,978472 [0,932059 ; 1,026597], θ_H = 0,966962 [0,929727 ; 1,005306], 142 lignes), parce que trois statuts textuels de la validation sous `positionnee` devaient d'abord être corrigés (M309, `fc08589` ; aucune valeur ni aucun état ne change, empreinte `fiche/empreintes/resultat` de R10 `17ed0402…` → `48e2a464…`). R10 est recréé sur la CI après cette correction : exécution 42469308812, MD5 `76feaa42a6e37c419121cc01a45001dd` (*vérifié* par `architect` par `md5sum tests/reference/R10.tsv` sur l'arbre de travail, fichier non suivi à `fc08589`, 550 lignes), commité par la session principale en `8a4fd09`.
3. **`SANS_REFERENCE`** vaut `c(R10 = "#167")` à `6675952` et à `fc08589` ; il est **vide après le commit de R10**.

**(c) Point 5.2 précisé : un plan par méthode, et un second plan pour l'homogénéité sous H0 vraie (M307).** La règle « un plan par méthode » (point 4.3, alinéa qui suit le tableau ; ADR 0005, point 8) reste la règle. Pour une méthode dont les réplications de Monte-Carlo ne sont épinglées que si la statistique observée tombe dans le corps de la loi, un second plan est admis : sous H0 fausse (R11), toutes les p de Monte-Carlo sont au plancher, et un changement du flux des réplications n'y change aucune valeur figée ; sous H0 exactement vraie (R12 : p de Monte-Carlo 0,615, 0,466 / 0,339 / 0,429, 0,557), il en change. Ce second plan est décidé par le mainteneur, sur avis d'`actuary`, comme tout plan ajouté.

**(d) Constat de simulation `bad9a70`, hors références.** `tests/mesures/constat_positionnement.R` est hors batteries et hors références (aucun seuil) ; il ne crée aucun plan. Son constat sur X² et G² aux cellules à attendus faibles donne l'issue #179 (M310) ; ses graines sont gardées (M311).

**Effet sur les résultats : aucun** par la présente annotation. Les références R1 à R9 sont inchangées ; R10, R11 et R12 sont des créations.

Issues : #167, #168, #179. Décisions M287, M307, M308, M309, M310, M311. Branche `claude/positionnement-smr`, PR #173.

## Annotation du 8 novembre 2026 (seconde) — points 3.4, 3.5 et 9.3 : classe de tolérance 1e-10 (#168, M313) ; annotation du 08/11/2026, (a) et (c) : R11 n'a pas toutes ses p de Monte-Carlo au plancher

Rédigée par `architect` à l'étape (6) de la branche `claude/positionnement-smr` (B14, PR #173), à `2b7dccf`, d'après le message de ce commit, l'avis d'`actuary` du 08/11/2026 qu'il cite et la décision M313 du mainteneur (`docs/feuille-de-route.md`, § 4). Le texte ci-dessus, annotations comprises, n'est pas réécrit. C'est l'annotation datée que les points 3.4 et 9.3, et le commentaire de `CLASSES_TOLERANCE` (`tests/reference/outils_reference.R:84-88`), exigent pour toute modification de `TOLERANCES`. Numéros de ligne à `2b7dccf` ; le nom de l'objet fait foi (M77, (b)).

**(a) Point 3.4 : quatrième classe, 1e-10 (`2b7dccf`, M313, avis d'`actuary`).**
1. **Classe.** `CLASSES_TOLERANCE` vaut `c(exacte = 0, "1e-14" = 1e-14, "1e-12" = 1e-12, "1e-10" = 1e-10)` (`tests/reference/outils_reference.R:89`). Ligne à lire avec le tableau du point 3.4 :

| Classe | Grandeurs | Justification (`actuary`, 08/11/2026) |
|---|---|---|
| **1e-10** | `homogeneite/resultat/tests/statistique`, `homogeneite/resultat/tests/p_asymptotique`, `homogeneite/resultat/segments/z` | grandeurs dérivées de U = O − A, différence de deux quantités proches : annulation, écart relatif de U de l'ordre de ε·A / \|U\| ; puis T = U′ V⁻ U, z = U / √v et `pchisq(T, ddl)` |

2. **Clés reclassées.** Les trois clés ci-dessus passent de 1e-12 à 1e-10 (`tests/reference/outils_reference.R:289-292`). **Restent à 1e-12** : `homogeneite/resultat/tests/p_exacte`, qui dépend des attendus par π = E_g / E_strate et par la frontière \|k − A_1\| ≥ \|o_1 − A_1\|, tenue à `TOLERANCE_RESIDU_NUL` × A_1 près, sans la différence O − A ; l'erreur relative de π y entre avec un facteur borné, d'ordre z √Var(O_1) / (1 − π) (mesure d'`actuary` citée au message de `2b7dccf` : ≤ 9e-15 pour ±4 ulp sur π, jusqu'à 16 000 décès, z = 4, *non remesurée ici*) ; **condition de réexamen** : 1e-10 si un futur jeu de référence atteint ~10⁶ décès par strate en queue lointaine (motif : conditionnement en π) ; `homogeneite/resultat/tests/p_monte_carlo` et `homogeneite/resultat/tests/erreur_monte_carlo` (comptages de répliques) (`tests/reference/outils_reference.R:275-288`).
3. **Décompte** (*vérifié* par `architect`, 08/11/2026 : bloc `TOLERANCES` de l'arbre de travail, identique à `2b7dccf` pour ce fichier, évalué sous R 4.3.3, `table()` des valeurs) : **169** clés, **68 exactes, 30 à 1e-14, 68 à 1e-12, 3 à 1e-10** ; à `0d3e45f` : 169, 68, 30, 71, 0 (tableau de la seconde annotation du 07/11/2026, (b)). Aucune clé ajoutée ni retirée.
4. **Invariant d'appartenance.** Toute valeur de `TOLERANCES` est une classe de `CLASSES_TOLERANCE` (`tests/test_reproductibilite.R:826`, « TOLERANCES : toute tolérance est une classe de CLASSES_TOLERANCE (#168) ») : une tolérance hors classe ne s'imprimerait sous aucune ligne du point 3.5 (b).
5. **Effet sur les résultats : aucun.** Aucune valeur de R11 ni de R12 ne change ; aucun `.tsv` modifié (message de `2b7dccf`) ; l'étape `homogeneite` n'est au plan que de R11 et R12 (annotation du 08/11/2026, (a)).

**(b) Point 3.5 (b) : quatre lignes, une par classe.** « Trois lignes, toujours imprimées » se lit désormais : **une ligne par classe de `CLASSES_TOLERANCE`**, soit quatre à `2b7dccf`, toujours imprimées, même nulles (`tests/reference/outils_reference.R:1010-1011`, boucle sur `names(CLASSES_TOLERANCE)`). Le témoin d'impression est aligné sur `length(CLASSES_TOLERANCE)` et fixe cette longueur à 4 (`tests/test_reproductibilite.R:1228-1229`) : une classe ajoutée ou retirée sans annotation fait échouer la batterie. Le bilan imprimé de chaque plan gagne une ligne (tableau du message de `2b7dccf`).

**(c) Annotation du 08/11/2026, (a) (ligne R11) et (c) : inexactes sur les p de Monte-Carlo de R11.** L'annotation du 08/11/2026 écrit, en (c), que « sous H0 fausse (R11), toutes les p de Monte-Carlo sont au plancher », et qualifie R11, en (a), de « témoin de puissance : p de Monte-Carlo au plancher » ; M307 (`docs/feuille-de-route.md`, § 4) reprend « p de Monte-Carlo au plancher ». La référence commitée le dément (*vérifié* par `architect`, 08/11/2026) : `tests/reference/R11.tsv:209`, `etapes/homogeneite/resultat/tests/p_monte_carlo` = `0.001 0.002 0.001 0.001 0.001`, dans l'ordre des tests `global`, `tranche` 20-49, `tranche` 50-69, `tranche` 70-90, `somme_tranches` (l. 197, 200-201). Avec B = 999, p_MC = (1 + K) / (B + 1) : la tranche 20-49 a **K = 1** réplique au moins égale à la statistique observée ; les quatre autres ont K = 0.
1. **Conséquence.** R11 **épingle aussi le flux** des réplications de l'homogénéité, par cette seule tranche : un flux changé peut y changer K, donc une valeur figée. Pour les quatre autres tests, un flux changé ne change une valeur que si une réplique dépasse la statistique observée.
2. **R12 reste justifié** (M307) : il épingle le flux par cinq p de Monte-Carlo dans le corps de la loi (0,615, 0,466, 0,339, 0,429, 0,557 ; `tests/reference/R12.tsv:209`, *vérifié*), là où R11 n'en a qu'une, à K = 1, sensible à peu de répliques. La règle du (c) précédent (« un second plan est admis » pour une méthode dont les réplications ne sont épinglées que si la statistique tombe dans le corps de la loi) est inchangée ; seul son exemple est corrigé.
3. **« Témoin de puissance »** (ligne R11 du tableau (a)) se lit « plan sous une alternative » : R11 fige l'étape sous H0 fausse, sans verdict ni mesure de puissance (un seul jeu ; réserve C1 d'`actuary-approfondi`, appliquée à la documentation en `43837b9`).
4. **Effet sur les résultats : aucun** (correction de rédaction ; R11 et R12 inchangés).

Issues : #168. Décisions M307, M313. ADR 0009, annotation du 08/11/2026. Branche `claude/positionnement-smr`, PR #173.

## Annotation du 9 novembre 2026 — point 3.4 : cinq clés de `TOLERANCES` ajoutées par B15 (R13, R14 ; #169, #180)

Rédigée par `architect` à l'étape (A) de la branche `claude/recette-stocks-successifs` (B15, PR #188), tête `fbf47af`. Annotation de **constat**, exigée par les points 3.4 et 9.3 pour toute modification de `TOLERANCES` ; le texte ci-dessus n'est pas réécrit. Numéros de ligne à `fbf47af` (`git grep -n … HEAD -- tests/reference/outils_reference.R`).

**(a) Clés ajoutées.**

| Clé | Classe | Ligne | Commit | Justification (commentaire du code) |
|---|---|---|---|---|
| `exposition/resultat/exposition/exposition_initiale` | 1e-14 | 125 | `317d9db` (R13, #169) | exposition initiale déclarée, sommée par cellule (seam « cellules ») ; avis d'`actuary` |
| `donnees/diagnostics/releves/poids_exclusions/evenements` | exacte | 126 | `317d9db` | sommes d'entiers (cellules sans motif de valeur) ; avis d'`actuary` |
| `donnees/diagnostics/releves/poids_exclusions/exposition_centrale` | 1e-14 | 127 | `317d9db` | sommes de valeurs reçues ; avis d'`actuary` |
| `donnees/diagnostics/releves/poids_exclusions/exposition_initiale` | 1e-14 | 128 | `317d9db` | idem |
| `exposition/diagnostics/exposition_imputee_jours` | exacte | 111 | `5bce17e` (R14, #180) | somme de différences de jours entiers, comme `exposition_jours` |

Le préfixe d'étape `donnees` entre dans la liste des préfixes admis (commentaire de `TOLERANCES`, point 3.4 ; seconde annotation du 07/11/2026).

**(b) Décompte** (*vérifié* par `architect`, 09/11/2026 : blocs `TOLERANCES` et `CLASSES_TOLERANCE` extraits par `git show <rév>:tests/reference/outils_reference.R`, évalués sous R 4.3.3, `table()` des classes) : à `302fc8e`, 169 clés (68 exactes, 30 à 1e-14, 68 à 1e-12, 3 à 1e-10) ; à `fbf47af`, **174** (70, 33, 68, 3). `CLASSES_TOLERANCE` inchangée (`tests/reference/outils_reference.R:91`). Aucune clé retirée ni reclassée.

**(c) Plans R13 et R14** : créés dans `plans_reference()` (`317d9db`, `5bce17e`), sans référence (`SANS_REFERENCE <- c(R13 = "#169", R14 = "#180")`, `tests/test_reproductibilite.R:345`) ; leurs lignes du tableau du point 4.3 et leur création sur la CI sont à consigner à l'étape (R).

**Effet sur les résultats : aucun** (R1 à R12 n'ont pas ces chemins ; R13 et R14 n'ont pas encore de référence).

Issues : #169, #180. Branche `claude/recette-stocks-successifs`, PR #188.

## Annotation du 10 novembre 2026 — point 3.4 : deux clés de `TOLERANCES` retirées (#174, dénombrements en `integer`), trois ajoutées en classe 1e-12 (#178) ; régénération unique de R8 à R13 (B16), première régénération de R13

Rédigée par `architect` à l'étape (A) de la branche `claude/validation-suites` (B16, PR #198), tête `cc7d849`. Annotation de **constat**, exigée par les points 3.4 et 9.3 pour toute modification de `TOLERANCES` ; le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne à `cc7d849` ; le nom de l'objet fait foi (M77, (b)).

**(a) Clés retirées (#174).** `904f5ad` (`moteur:`) rend toujours `integer` les dénombrements `validation/resultat/sous_groupes/cellules_retenues` et `importance_exclusions/resultat/retraits/evenements_retires` ; `371e4f6` (`tests:`) retire leurs deux clés de la classe exacte. C'est la règle de la quatrième annotation du 17/10/2026, (b), rappelée par le commentaire de `TOLERANCES` (`tests/reference/outils_reference.R:92-94`) : une grandeur `integer` est exacte par son type et n'a pas de clé, qui la classerait encore si elle redevenait double et masquerait ce retour à `doubles_sans_tolerance()`. Les témoins de classe de R8 couvrent les deux chemins `integer` (message de `cc7d849`).

**(b) Clés ajoutées (#178, M361).** Déclarées dans l'étape (4) de la branche, au commit de tests `526c9bd`, qui suit le commit `moteur:` `4da33ae` créant les colonnes ; classe fixée par l'avis de forme (0'') accepté (M363) :

| Clé | Classe | Ligne | Justification |
|---|---|---|---|
| `validation/resultat/sous_groupes/p_inferieure_asymptotique` | 1e-12 | 221 | approximation normale de la loi de convolution, avec correction de continuité (`stats::pnorm`, `4da33ae`), même classe que `p_inferieure` |
| `validation/resultat/sous_groupes/p_superieure_asymptotique` | 1e-12 | 222 | idem, `p_superieure` |
| `validation/resultat/sous_groupes/p_centrale_asymptotique` | 1e-12 | 223 | idem, `p_centrale` |

Dans R8, R9 et R10, ces trois colonnes valent `NA` sur toutes les lignes (aucun sous-groupe au-delà de `N_MAX_PRODUITS_CONVOLUTION` ; tableau du message de `cc7d849`) : leur classe n'est donc encore exercée par aucune valeur figée, seulement par les tests T178.1 à T178.3.

**(c) Décompte** (*vérifié* par `architect`, 10/11/2026 : blocs `CLASSES_TOLERANCE` et `TOLERANCES` extraits par `git show <rév>:tests/reference/outils_reference.R`, évalués sous R 4.3.3, `table()` des classes ; même mesure faite par `docwriter`, concordante) :

| Révision | Clés | exactes | 1e-14 | 1e-12 | 1e-10 |
|---|---|---|---|---|---|
| `904f5ad~1` (= `fbf47af` pour ce fichier) | 174 | 70 | 33 | 68 | 3 |
| `371e4f6` (#174) | 172 | 68 | 33 | 68 | 3 |
| `526c9bd` (#178) = `cc7d849` | **175** | **68** | **33** | **71** | **3** |

Retirées : les deux clés de (a) ; ajoutées : les trois clés de (b) ; aucune clé reclassée ; aucun nom en double. `CLASSES_TOLERANCE` inchangée (`tests/reference/outils_reference.R:91`).

**(d) Annotation du 07/11/2026, (a) 1, tableau, ligne « exacte (36) » : décompte daté.** Ce relevé vaut à `ddc67ba`, qu'il cite, et n'est pas réécrit. Deux des 36 clés qu'il énumère n'existent plus depuis `371e4f6` : `validation/resultat/sous_groupes/cellules_retenues` et `importance_exclusions/resultat/retraits/evenements_retires` ; leur justification « dénombrements (doubles à valeur entière) » est dépassée pour elles, qui sont `integer`. Lu à `cc7d849`, ce groupe de clés compterait 34 exactes ; les décomptes globaux qui font foi sont ceux de (c).

**(e) Régénération unique de B16** (étape (R), M362) : plans **R8 à R13**, workflow « Références de non-régression », exécution 42771679323, mode `regeneration`, sur `ecaead0` ; commit `cc7d849` par la session principale, après visa d'`actuary` du 10/11/2026 (aucune table finale, aucun verdict). Constats, d'après le message de `cc7d849` (*vérifié* par lecture du message ; valeurs non remesurées ici) :

1. **R13** (créé en B15 sur la CI : exécution 42637989632 sur `756fbfe`, commit de référence `5e2231f`) est **régénéré pour la première fois** : 2 textes de `etapes/positionnement/parametres/statuts/statut` (#185), jeton du code, en-tête.
2. **Processeur consigné** : AMD EPYC 7763 (fma, avx2, sans avx512f) au lieu d'EPYC 9V45 avec avx512f pour R8 à R12 (R13 l'était déjà sur 7763) ; **aucun effet mesuré** : R1 à R7 et R14 « comparaison réussie », identiques au bit près, et valeurs inchangées de R8 à R13 identiques au bit près. Constat qui s'ajoute à ceux de l'annotation du 19/10/2026 sur la réserve de la `libm` ; il ne la lève pas.
3. **Empreinte du résultat de R12** : la valeur commitée est celle de la CI ; un relevé sur poste en diffère, par un ulp sur un double du brut (`probabilite_borne_sup_asymptotique[116]`, écart 1,27e-16), écart antérieur à B16. Conforme au statut **même machine seulement** de `fiche$empreintes$resultat` (ADR 0011, point 11.2) et à sa comparaison par jeton (seconde annotation du 20/10/2026) ; aucun constat de régression.
4. `TRANSITIONS_EN_COURS` est vide après `cc7d849` ; `version_fiche` inchangée (6).

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code. Les changements de R8 à R13 sont ceux du tableau avant / après de `cc7d849`.

Issues : #174, #177, #178, #179, #185. Décisions M359 à M363. Branche `claude/validation-suites`, PR #198.

## Annotation du 10 novembre 2026 (seconde) — point 9.6 (nouveau) : type des dénombrements (#199, M396, M397) ; 27 clés de `TOLERANCES` à retirer au commit de #199 ; annotation du 07/11/2026, (a) 1, dépassée pour ces clés

Rédigée par `architect` (fiche de routine) à l'étape (0')(b) de la branche `claude/validation-types-statuts` (B18, PR #208), tête `937d268`. Sources : la spécification (0')(a) d'`actuary-approfondi`, versée en commentaire de #199 (https://github.com/Gerard-Garey/outil_tables/issues/199#issuecomment-6775937356), et les décisions du mainteneur du 10/11/2026 **M396** et **M397** (`docs/feuille-de-route.md`, § 4). C'est une annotation de **décision** : elle précède le code de #199 (point P1 du § 1.19 de la feuille de route). Le constat des clés effectivement retirées et des références régénérées viendra à l'étape (A) de B18. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne à `937d268` ; le nom de l'objet fait foi (M77, (b)).

**(a) Contexte.**
1. **Une règle au cas par cas.** Le point 2.3 compare le type de chaque grandeur à part de sa valeur. Trois dénombrements sont passés de `double` à `integer`, chacun par une décision propre, avec le retrait de leur clé : `avertissements/nombre` (quatrième annotation du 17/10/2026), puis `validation/resultat/sous_groupes/cellules_retenues` et `importance_exclusions/resultat/retraits/evenements_retires` (annotation du 10/11/2026, (a)). Aucune règle générale ne fixait le type d'un dénombrement.
2. **État des références.** Le relevé mécanique des 14 références, fait par la session pour la spécification (non remesuré ici), compte 60 chemins `double` à valeurs toutes entières. Le présent point en classe 27 en `integer` ; ils occupent 65 lignes, toutes de type `double` aujourd'hui : 17 dans R8, 17 dans R9, 16 dans R10, 5 dans R11, 5 dans R12, 5 dans R13, aucune dans R1 à R7 ni R14. Les 33 autres restent `double` : 13 par choix (C6) et 20 hors de la règle (C7).
3. **Le type d'une somme dépend des données (mesure M1).** `sum()` d'un vecteur `integer` rend un `integer` tant que le total tient dans la plage des entiers, et un `double` au-delà, **sans avertissement**. À l'inverse, `y + y` rend `NA` avec un avertissement.
4. **Conséquence observée (mesure M2 de la spécification, non remesurée ici).** On gonfle l'entrée de R13 : deux cellules portées à 1,5e9 événements chacune. `construire_table()` réussit. `exposition/diagnostics/evenements` et `brut/diagnostics/evenements`, `integer` dans les références, deviennent `double` (3000004223). Le type d'un chemin dépend donc des données. Le contrôle de structure du point 2.3 relèverait un écart de type qui ne vient d'aucune modification du code.

**(b) Point 9.6, nouveau.** Il s'ajoute aux règles durables du point 9 ; les références C1 à C7 renvoient à la spécification.

> **9.6. Type des dénombrements.**
> (i) **Sont rangés en `integer`** (C1) :
> - les décomptes d'objets : cellules, lignes, têtes, segments, séquences, suites, signes n+ et n−, tirages effectués ;
> - les sommes d'événements non pondérés (E2.8) que le moteur forme sur des données admises.
>
> (ii) **Conversion** (C2) :
> - un décompte borné par une longueur ou par un paramètre contrôlé se convertit sans garde, et sa borne est citée en commentaire ;
> - une somme d'événements se convertit par l'assistant unique de `R/outils.R` décrit en (d).
>
> (iii) **`integer` est un type de stockage** (C3). Les sommes et les calculs se font en `double`. Les identités du type « O + sans attendu + hors plage = total » se vérifient en `double`, avant toute conversion. La conversion n'a lieu qu'au rangement dans l'objet résultat. Un avertissement qui cite le décompte suit la garde.
>
> (iv) **Conversion exacte** (C4). Une somme d'entiers non négatifs est exacte en `double` sous 2^53. L'assistant refuse toute valeur au-delà de 2^31 − 1. L'arrondi est monotone : aucun dépassement n'échappe au refus.
>
> (v) **Invariant** (C5) : le type d'un chemin de l'objet résultat ne dépend ni du plan ni des données.
>
> (vi) **Restent `double`, par choix** (C6) :
> - l'exposition (`exposition_jours`, `*_retiree`, `exposition_centrale_*`) ;
> - les attendus et leurs bornes ;
> - les bornes de fluctuation exactes (des quantiles) ;
> - les futurs événements pondérés, grandeurs distinctes des événements non pondérés ;
> - les ddl effectifs du futur module `lissage`.
>
> (vii) **Hors de la règle** (C7) :
> - les échos de paramètres du plan (`plage_ages`, `tranches_age`, `delai_declaration`, `replications`) ;
> - les constantes de seuil ;
> - `monte_carlo/replications` ;
> - la colonne hétérogène `validation/resultat/statistiques/valeur`.
>
> (viii) **Application.** Une grandeur `integer` n'a pas de clé dans `TOLERANCES` (quatrième annotation du 17/10/2026, (b)). Une grandeur nouvelle suit la présente règle dès le commit qui la crée (point 9.1), y compris dans le module `lissage` (M367). Une exception à (i) est motivée par une annotation du présent ADR et inscrite dans la liste fermée du contrôle de (f).

**(c) Exceptions motivées.**
1. **`donnees/diagnostics/releves/poids_exclusions/evenements` reste `double`** (M396, Q3, option (b)). Il somme les événements de cellules **exclues**. Ces cellules ne sont pas passées par la garde par cellule (`R/exposition.R:707-712`). Une garde `integer` refuserait donc une construction à cause de données justement écartées. Sa clé exacte reste (`tests/reference/outils_reference.R:126`). C'est la seule exception que nomme le contrôle de (f) à l'ouverture. Dans R13, le chemin est `double` et vaut 0 (`tests/reference/R13.tsv:83`).
2. **`validation/resultat/statistiques/valeur`** : la colonne réunit des statistiques, des p-valeurs et des décomptes. Elle reste `double`, classe 1e-12 (l. 213).
3. **`validation/resultat/cellules/fluctuation_inf_exacte` et `fluctuation_sup_exacte`** : leurs valeurs sont entières par construction, mais ce sont des quantiles, donc des bornes et non des dénombrements. Elles restent `double`, classe 1e-12 (l. 209-210).
4. **Échos de paramètres.** `monte_carlo/replications` reste `double` (M396, Q5) : c'est l'écho du paramètre `replications`. Les clés exactes `validation/resultat/monte_carlo/replications` (l. 165) et `homogeneite/resultat/monte_carlo/replications` (l. 283) restent, comme celles des échos du plan.

**(d) Assistant de conversion et codes de refus** (avis de forme d'`architect`, M396 Q4 et M397).
1. **Un seul assistant technique, dans `R/outils.R`.** Il ne porte aucun contenu métier et n'appelle aucun module, puisque `refuser()` est dans le même fichier. Le graphe des modules ne change pas (`tests/controles/graphe_modules.R`). Son interface est `(x, etape, grandeur)` ; nom indicatif : `denombrement_entier()`. Comportement :
   - il reçoit un vecteur `double` à valeurs entières, ou `NA` ;
   - il rend un `integer` de même longueur, `NA` devenant `NA_integer_` ;
   - au-delà de `.Machine$integer.max`, il appelle `refuser(etape, "denombrement_hors_plage", …)`, avec les détails `grandeur`, `valeur` (le plus grand élément) et `limite` ;
   - pour une valeur non finie, négative ou non entière, il appelle `stop()` : c'est une erreur de programmation, puisque les données sont admises en amont. `NaN` est une valeur non finie, et non une valeur absente ;
   - il n'émet aucun `warning()`.

   Le gabarit du message est constant. L'insertion de `grandeur` doit passer `tests/controles/messages_refus.R` : la forme est laissée à `coder-approfondi`, et le script la contrôle.
2. **Code générique : `denombrement_hors_plage`.** La spécification avait pris `denombrement_hors_entiers` comme nom de travail ; il est écarté pour deux raisons :
   - **Cohérence.** Les deux codes existants qui refusent la même condition, `evenements_hors_plage` (`R/exposition.R:708`) et `evenements_retires_hors_plage` (`R/validation.R:2447`), disent « hors de la plage des entiers du moteur ».
   - **Ambiguïté.** « hors entiers » se lit comme « non entier ». Or ce cas relève de `stop()`, pas d'un refus : le code nommerait la mauvaise condition.

   Le couple (module, motif), avec `details$grandeur`, situe le refus sans qu'il faille un code par grandeur. Ce code respecte `MOTIF_CODE_REFUS` (`R/outils.R:43`).
3. **Garde à la source** (M397, Q2 (a)).
   - **Lieu.** Le total `sum(table_exp$evenements)` du seam « cellules » (`exposition_cellules()`, `R/exposition.R:767`) passe par l'assistant, à l'étape `exposition`, sous le code de (2), avec `grandeur = "evenements"`.
   - **Ordre.** La garde par cellule (l. 707, code `evenements_hors_plage`, inchangé) reste la première ; le total vient ensuite.
   - **Seam « fenêtres ».** Le total vaut `length(ev)` (`R/exposition.R:589`), `integer` par construction : il n'y faut aucune garde.
   - **Portée.** `R/brut.R` n'est pas touché. Aucune référence ne change.
   - **Options écartées :**
     - un code propre au total (`evenements_total_hors_plage`) : ce serait un second code pour la même règle, alors que l'étape et la grandeur la situent déjà ;
     - le réemploi de `evenements_hors_plage` : son message et son détail `cellules` décrivent un dépassement par cellule, et un même code désignerait deux conditions aux détails de formes différentes ;
     - le modèle `trop_de_cellules` (`R/exposition.R:289`) : il garde un décompte d'objets avant une allocation (`tabulate()`). C'est une autre nature que la somme d'événements visée ici.
4. **Sommes en aval.** Les sommes des étapes `positionnement`, `validation`, `homogeneite` et `importance_exclusions` portent sur des sous-ensembles des cellules de l'exposition. Leurs gardes deviennent défensives. Elles sont testées en appel direct au-delà de `.Machine$integer.max` (critère 5 de la spécification).
5. **Codes existants inchangés** : `exposition/evenements_hors_plage` et `importance_exclusions/evenements_retires_hors_plage`.

**(e) Points 3.4 et 9.3 : 27 clés exactes à retirer de `TOLERANCES`** dans le commit `tests:` de #199. On applique la règle de la quatrième annotation du 17/10/2026, (b) : une grandeur `integer` n'a pas de clé.

| Lignes | Clés retirées |
|---|---|
| 162-170 (9) | `validation/resultat/sous_groupes/observes` ; `validation/resultat/sequences_runs/{positifs, negatifs, runs}` ; `validation/resultat/monte_carlo/tirages_effectues` ; `validation/diagnostics/etats/evenements` ; `validation/diagnostics/{evenements_sans_attendu, evenements_hors_plage, evenements_total}` |
| 174-181 (8) | `importance_exclusions/resultat/smr_comparateur_1/{observes, evenements_sans_exposition_retenue}` ; `importance_exclusions/resultat/smr_comparateur_2/{observes, evenements_sans_valeur_table, evenements_taux_table_egal_un, evenements_sans_attendu, evenements_hors_plage, observes_conserves}` |
| 246, 248-251 (5) | `positionnement/resultat/smr/observes` ; `positionnement/diagnostics/etats/evenements` ; `positionnement/diagnostics/{evenements_sans_attendu, evenements_hors_plage, evenements_total}` |
| 282, 284-286 (5) | `homogeneite/resultat/segments/observes` ; `homogeneite/resultat/monte_carlo/jeux/tirages_effectues` ; `homogeneite/diagnostics/{evenements_cellules_evenement_sans_exposition, evenements_hors_plage, evenements_total}` |

**Lignes partagées.** Deux lignes de ces plages portent aussi une clé qui **reste** :
- l. 165, `validation/resultat/monte_carlo/replications`, écho (c) 4 ;
- l. 170, `importance_exclusions/parametres/niveau`, écrite à la suite de `validation/diagnostics/evenements_total`.

C'est la clé qui se retire, non la ligne.

**Décompte.** `TOLERANCES` passe de 175 clés (68 exactes, 33 à 1e-14, 71 à 1e-12, 3 à 1e-10) à **148** (**41**, 33, 71, 3). Les 27 clés sont toutes présentes, distinctes et de classe exacte. Aucune clé n'est reclassée. `CLASSES_TOLERANCE` ne change pas (l. 91).

**Témoins.** Un témoin par famille montre qu'un retour au `double` est relevé (critère 8 de la spécification).

**(f) Contrôle des références** (M396, Q6, inclus dans #199). Un test de `tests/test_reproductibilite.R` exige le type `integer`, dans chaque plan de référence, pour tout chemin nommé comme un dénombrement :
- `observes`, `evenements*`, `cellules*`, `lignes*`, `tetes*`, `tirages_effectues`, `runs`, `positifs` ou `negatifs` ;
- sauf une liste fermée d'exceptions, qui contient `donnees/diagnostics/releves/poids_exclusions/evenements` (c) 1.

Le motif s'applique au **dernier segment du chemin**, c'est-à-dire au nom de la colonne ou du diagnostic. Il ne s'applique pas aux noms de tables (`cellules`, `cellules_niveau_a`, `cellules_niveau_b` sont des tables de l'objet). Cette précision de forme est d'`architect`. Toute exception ajoutée à la liste est annotée ici. Ce test rend l'invariant (v) contrôlable par script, selon le principe 7 de `CLAUDE.md`.

**(g) Transition (point 9.5).** `TRANSITIONS_EN_COURS` (`tests/test_reproductibilite.R:405`) reçoit l'issue `#199`, sur des plans disjoints (quatrième annotation du 19/10/2026) :

| Plans | Chemins déclarés |
|---|---|
| R8, R9 | 17 |
| R10 | 16 |
| R11, R12 | 5 |
| R13 | 5 |

La nature est `type`, de `double` vers `integer`, chemins déclarés exactement. La régénération unique de B18, étape (R), close la transition.

Effets attendus (*hypothèses* de la spécification, à mesurer au commit et à (R)) :
- valeurs identiques au bit près ;
- `fiche/empreintes/resultat` changée pour R8 à R13, et `fiche/empreintes/code` pour tous les plans (comparaison par jeton, seconde annotation du 20/10/2026) ;
- `VERSION_FICHE` inchangée (6) ;
- aucune table finale, aucun verdict : visa d'`actuary`.

**(h) Annotation du 07/11/2026, (a) 1, tableau, ligne « exacte (36) » : justification dépassée.** Ce relevé vaut à `ddc67ba` et n'est pas réécrit. La justification « dénombrements (doubles à valeur entière) » est **dépassée** :
- pour les 17 clés de la ligne que retire (e) : 9 `validation/…` et 8 `importance_exclusions/…` ;
- pour les deux clés déjà retirées par `371e4f6` (annotation du 10/11/2026, (d)).

Après #199, la ligne garde **17** des 36 clés, dont aucun dénombrement :
- les six paramètres `validation/parametres/…` ;
- `qx_table` ;
- `validation/resultat/monte_carlo/replications` ;
- `importance_exclusions/parametres/niveau` ;
- les trois `exposition_jours_retiree` (exposition, C6) ;
- les cinq échos du plan dans la fiche.

Plus aucune clé n'y relève de la justification « dénombrements ». De même, les clés `positionnement/…` (5) et `homogeneite/…` (5) de (e), déclarées exactes par la seconde annotation du 07/11/2026, (b), en sortent.

**Mesures.**
- *Vérifiée* par `architect`, 10/11/2026, R 4.3.3, à `937d268`. Les blocs `CLASSES_TOLERANCE` et `TOLERANCES` de `tests/reference/outils_reference.R` ont été évalués sous R, puis les 27 clés de (e) retirées :
  - 175 → 148 clés, 68 → 41 exactes ; 27 clés présentes, distinctes, toutes à 0 ;
  - lignes des clés relevées par `grep` ;
  - ligne « exacte (36) » de l'annotation du 07/11/2026 : 34 clés présentes à `937d268`, 17 après le retrait.
- *Vérifiée* par `architect` (`grep -E` sur `tests/reference/R1.tsv` à `R14.tsv`) : les 27 chemins occupent 65 lignes, toutes de type `double` (17, 17, 16, 5, 5, 5 dans R8 à R13 ; 0 ailleurs). `poids_exclusions/evenements` est `double` dans R13.
- *Vérifiée*, M1, remesurée par `architect` (R 4.3.3) :
  - `sum(c(1500000000L, 1500000000L))` rend `3e+09`, de type `double`, sans avertissement ;
  - `1500000000L + 1500000000L` rend `NA` avec l'avertissement « NAs produced by integer overflow » ;
  - `as.integer(2^31)` rend `NA` avec l'avertissement « NAs introduced by coercion to integer range ». C'est ce que l'assistant évite en refusant avant la conversion.
- *Vérifiée*, M4, remesurée : `sprintf("%.0f", 21L)` et `sprintf("%d", 21)` rendent `"21"`.
- *Vérifiés* par lecture à `937d268` : `R/exposition.R:707-712` (garde par cellule), `:767` (total, dans `exposition_cellules()`), `:589` (`length(ev)`, seam « fenêtres »), `:289` (`trop_de_cellules`) ; `R/validation.R:2447` ; `R/outils.R:43` et `:68`.
- *Non remesurée* : M2 (entrée de R13 gonflée), mesure de la spécification.
- *Non remesuré* : le relevé des 60 chemins (session).
- *Hypothèses* : les effets de (g).

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code.

Issues : #199. Décisions du mainteneur M396 et M397 (10/11/2026). Branche `claude/validation-types-statuts`, PR #208.

## Annotation du 10 novembre 2026 (troisième) — seconde annotation du 10/11/2026, (d) 4 : sommes de l'étape `importance_exclusions` bornées par le seam « fenêtres », non par l'exposition (#199)

Rédigée par `architect` (fiche de routine) à l'étape « consignation » de la branche `claude/validation-types-statuts` (B18, PR #208), tête `062a0ad`, à la demande de l'audit de #199 (handoff https://github.com/Gerard-Garey/outil_tables/pull/208#issuecomment-6778541396, § 3, point 2). Annotation de **précision** : elle corrige la justification de (d) 4 pour une étape, sans changer la décision. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne à `062a0ad` (`git show HEAD:<fichier>`) ; le nom de l'objet fait foi (M77, (b)).

**(a) Ce que dit (d) 4.** « Les sommes des étapes `positionnement`, `validation`, `homogeneite` et `importance_exclusions` portent sur des sous-ensembles des cellules de l'exposition. Leurs gardes deviennent défensives. » Pour `importance_exclusions`, la prémisse est inexacte ; la conclusion (gardes défensives) tient, pour une autre raison.

**(b) Pourquoi la prémisse ne vaut pas pour `importance_exclusions`.** Les événements retirés ne sont pas lus dans la table d'exposition de la construction. Ils viennent d'une exposition **contrefactuelle**, recalculée sur des lignes exclues :
- `retrait_contrefactuel()` (`R/validation.R:2032`) appelle `exposition_lignes()` (`R/validation.R:2007-2015`), qui forme les observations des lignes passées (`construire_observations()`) puis rappelle `calculer_exposition()` sur elles. En unité contrat, ce sont les lignes de S ; en unité tête, les lignes des têtes touchées (conservées et exclues), puis les seules conservées, et la différence donne les retraits ;
- ces lignes exclues ne figurent pas dans l'exposition de la construction : leurs cellules ne sont pas un sous-ensemble des siennes.

**(c) Ce qui borne réellement ces sommes : le seam « fenêtres ».**
1. L'étape n'existe que sous ce seam : arrêt en erreur de programmation sinon (`R/validation.R:2275`) ; la matrice des recettes la refuse sous `agregats` et `stocks_successifs` (`R/donnees.R:301-317`, motifs `importance_exclusions_agregats` et `importance_exclusions_stocks`).
2. Sous ce seam, le drapeau d'événement est porté par observation (`R/exposition.R:319`, `evenement = dans_fenetre & cause == cible`) ; les événements sont `ev <- which(f$evenement)` (`R/exposition.R:489`) et leur total vaut `length(ev)` (`R/exposition.R:589`) : **au plus un événement par observation**.
3. Une observation provient d'une ligne au plus (une par ligne en unité contrat, fusion par tête en unité tête). Le total des événements retirés d'un ensemble est donc majoré par le nombre de lignes passées à `exposition_lignes()`, lui-même majoré par `nrow(donnees)`, donc par `.Machine$integer.max`.
4. Les autres sommes de l'étape portent sur une partie des cellules retirées : comparateur 1, cellules à exposition retenue ou non (`R/validation.R:2132`, `:2145-2146`) ; comparateur 2, cellules de la grille appariée, où chaque cellule retirée tombe une fois au plus, le reste allant à `hors_plage` (`apparier_table()`, `R/positionnement.R:185-190` et `:209`). Chacune est donc majorée par le total de (c) 3.

Le code le dit déjà : commentaires « sous la forme fenêtres, seule admise ici, le total est majoré par le nombre de lignes » (`R/validation.R:2134-2136` et `:2199-2201`).

**(d) Lecture corrigée de (d) 4.** Les gardes de `smr_comparateur_1/…` et `smr_comparateur_2/…` (`R/validation.R:2138`, `:2144-2146`, `:2202`), comme le code `evenements_retires_hors_plage` de `total_evenements_retires()` (`R/validation.R:2490-2500`, inchangé, (d) 5), sont **défensives parce que le seam « fenêtres » borne les totaux par le nombre de lignes**, et non parce qu'elles porteraient sur des cellules de l'exposition. Pour `positionnement`, `validation` et `homogeneite`, (d) 4 n'est pas réexaminé par la présente annotation.

**Preuves.**
- *Vérifiés* par lecture à `062a0ad` (`git show HEAD:<fichier> | grep -n`, puis lecture des fonctions) : toutes les lignes citées en (b), (c) et (d).
- *Non mesuré* : aucun appel exécuté ; la borne de (c) 3 est un raisonnement sur le code, qu'aucun test ne met en défaut. Les tests en appel direct au-delà de `.Machine$integer.max` (critère 5 de la spécification) restent ceux du commit de #199.

**Effet sur les résultats : aucun.** Rien ne change dans le code ni dans les valeurs ; aucun `.tsv` modifié.

Issues : #199. Décisions du mainteneur M396 et M397 (10/11/2026). Branche `claude/validation-types-statuts`, PR #208.

## Annotation du 11 novembre 2026 — constat de #199 : 27 clés de `TOLERANCES` retirées, types des dénombrements rangés en `integer` ; #200, #202 et #210 sans effet de type

Rédigée par `architect` (fiche de routine) à l'étape (A) de la branche `claude/validation-types-statuts` (B18, PR #208), tête `81c83da`. Annotation de **constat**, exigée par les points 3.4 et 9.3 pour toute modification de `TOLERANCES`, et annoncée par la seconde annotation du 10/11/2026 (« le constat des clés effectivement retirées […] viendra à l'étape (A) »). Elle précède la régénération (R) de B18 : le constat des références régénérées sera porté par le message du commit de référence, puis par l'annotation de fin de branche. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne à `81c83da` ; le nom de l'objet fait foi (M77, (b)).

**(a) Commits.** #199 : `c776d4b` (`moteur:`, `R/outils.R`, `R/exposition.R`, `R/positionnement.R`, `R/validation.R`) et `26799f9` (`tests:`, dont `tests/reference/outils_reference.R` et `tests/test_reproductibilite.R`). Ni `R/donnees.R` ni `R/brut.R` ne sont touchés par la branche (`git diff --stat 5c9998a 81c83da -- R/` : `R/exposition.R`, `R/outils.R`, `R/positionnement.R`, `R/validation.R` seulement). Aucun fichier `.tsv` de `tests/reference/` n'est modifié depuis `5c9998a`.

**(b) Clés retirées (seconde annotation du 10/11/2026, (e)) : conforme.** `26799f9` retire exactement les 27 clés de la liste (e), toutes de classe exacte avant le retrait ; aucune clé n'est ajoutée ni reclassée ; `CLASSES_TOLERANCE` est inchangée (`tests/reference/outils_reference.R:91`). Décompte :

| Révision | Clés | exactes | 1e-14 | 1e-12 | 1e-10 |
|---|---|---|---|---|---|
| `40c1d39` (avant #199) | 175 | 68 | 33 | 71 | 3 |
| `26799f9` (#199) = `81c83da` | **148** | **41** | 33 | 71 | 3 |

Les clés qui restent, nommées par (c) 1 et (c) 4 de la seconde annotation du 10/11/2026, sont présentes : `donnees/diagnostics/releves/poids_exclusions/evenements` (l. 126), `validation/resultat/monte_carlo/replications` (l. 164), `homogeneite/resultat/monte_carlo/replications` (l. 265). Les commentaires de classe de `TOLERANCES` ne justifient plus aucune clé exacte par un dénombrement (« Les dénombrements sont des integer, sans clé »).

**(c) Types des dénombrements tels qu'implémentés.**
1. **Assistant** `denombrement_entier(x, etape, grandeur)` (`R/outils.R:236`), conforme à (d) 1 et (d) 2 : `NA` → `NA_integer_` ; refus `refuser(etape, "denombrement_hors_plage", …)` au-delà de `.Machine$integer.max`, avant toute conversion, détails `grandeur`, `valeur`, `limite` (l. 246-251) ; `stop()` pour une valeur non finie (`NaN` compris), négative ou non entière ; aucun `warning()`. **Écart de forme, sans effet** : l'assistant admet aussi un vecteur `integer` et un vecteur logique entièrement `NA`, et refuse en `stop()` tout objet classé (`is.object()`), là où (d) 1 décrivait « un vecteur `double` à valeurs entières, ou `NA` ». L'extension est stricte (aucune valeur admise ne change de sens) ; elle n'appelle pas de décision.
2. **Garde à la source** (M397) : `evenements_total <- denombrement_entier(sum(d), "exposition", "evenements")` (`R/exposition.R:749`), après la garde par cellule `evenements_hors_plage` (l. 738, code inchangé). Seam « fenêtres » : total `length(ev)` (l. 619), sans garde. (d) 3 citait l. 767, 707 et 589 à `937d268` ; les lignes ont bougé, le contenu est celui décidé.
3. **Sommes en aval rangées par l'assistant** (C2, C3 : identités vérifiées en `double`, rangement ensuite) :
   - `positionnement` : `smr$observes` (`R/positionnement.R:464`), `evenements_sans_attendu`, `evenements_hors_plage`, `evenements_total` (l. 504-506), `etats/evenements` (l. 533) ;
   - `validation` : `sous_groupes/observes` (`R/validation.R:1130`), les trois diagnostics (l. 1357-1359), `etats/evenements` (l. 1371) ;
   - `homogeneite` : `segments/observes` (l. 1802), les trois diagnostics (l. 1837-1839) ;
   - `importance_exclusions` : `smr_comparateur_1/{observes, evenements_sans_exposition_retenue}` (l. 2156, 2163), `smr_comparateur_2/…` par l'assistant local `ent()` (l. 2220), `observes_conserves` (l. 2469).
4. **Décomptes bornés convertis sans garde** (C2, borne citée en commentaire) : `sequences_runs/{positifs, negatifs, runs}` (`R/validation.R:987`, bornés par le nombre de cellules retenues, commentaire l. 886-889) ; `monte_carlo/tirages_effectues` de `validation` (l. 1059) et `monte_carlo/jeux/tirages_effectues` de `homogeneite` (l. 1856), bornés par `replications` (commentaire l. 1851-1852).
5. **Exception (c) 1** : `poids_exclusions/evenements` reste `double` ; `R/donnees.R` n'a pas été modifié (la partition l'admettait pour un commentaire seulement : aucun n'a été ajouté).
6. **Mesure des types produits** (*vérifiée* par `architect`, 11/11/2026, R 4.3.3, package installé depuis l'arbre à `81c83da` dans une bibliothèque temporaire, plans et entrées de `plans_reference()`, aplatissement par `aplatir_construction()`) : les 27 chemins de `CHEMINS_199` sont `integer` dans R8 (17), R9 (17), R10 (16), R11 (5), R12 (5), R13 (5) ; `poids_exclusions/evenements` est `double` dans R13. Le contrôle (f) (`MOTIF_DENOMBREMENT`, `EXCEPTIONS_DENOMBREMENT`, `tests/test_reproductibilite.R:1024-1027`), appliqué aux 14 plans, ne relève **aucun** chemin nommé comme un dénombrement qui ne soit pas `integer` hors de l'exception unique (chemins examinés : 14, 14, 14, 13, 14, 19, 19, 63, 63, 65, 25, 25, 28, 18 de R1 à R14). L'invariant (v) est donc tenu sur les 14 plans.
7. **Références commitées** (*vérifiée*, lecture des `.tsv` à `81c83da`) : les 27 chemins y sont encore `double`, sur 65 lignes (17, 17, 16, 5, 5, 5 dans R8 à R13 ; 0 ailleurs), conformément à la transition `#199` (point 9.5), déclarée par `transition_199()` sur les plans disjoints {R8, R9}, {R10}, {R11, R12}, {R13} (`tests/test_reproductibilite.R:516-520`). R10 a 16 chemins : 5 de `positionnement`, 9 de `validation`, 2 du comparateur 1 (le comparateur 2 n'est pas produit sous `positionnee`).

**(d) #200, #202 et #210 : aucun effet de type sur un dénombrement.**
- #200 (`0c3ff7d`, `cdfd8dd`) et #202 (`e84bda4`) ne changent que des chaînes de statut (`STATUTS_VALIDATION`, `STATUTS_HOMOGENEITE`) et posent `PHRASES_ATTENDUS_FAIBLES` ; aucun type ne change (diff de `R/validation.R` relu ; `nr * pic` gardé en `double`). Leurs transitions sont de nature « valeur de chaîne » (`transition_200()`, `transition_202()`).
- #210 (`69312d5`) ajoute le refus `exposition/periode_sans_exposition` ; ses détails (`observations`, `cellules`) sont ceux d'un objet de refus, hors de l'objet résultat et donc hors du point 9.6. Il range `sous_groupes/annee` en `integer` de longueur `n_g`, y compris à 0 cellule (`R/validation.R:1128`) : c'est une clé, non un dénombrement ; la correction étend au cas vide l'invariant (v) pour cette colonne (une erreur R s'y produisait avant, M399).
- Pour mémoire, #201 (`a418258`, avant la fusion `062a0ad`) range sur entrée vide (0 groupe, 0 segment) les colonnes `etat` en `character`, et `smr` et `rapport_observes_attendus` en `double`, là où `ifelse()` les rendait `logical` : même invariant (v), hors du point 9.6. *Rectifié le 11/11/2026* (constat m1 de la revue finale d'`audit`, effort `high`) : le texte commité en `140a41b` disait l'inverse (« range en `logical` »). Mesures : celle de l'audit (`sous_groupes_positionnee()` sur entrée vide : `main` → `etat` et `smr` `logical` ; branche → `etat` `character`, `smr` `double`, rapportée par la session) ; celle d'`architect` (*vérifiée*, R 4.3.3, 11/11/2026 : `R/validation.R` de `origin/main` (`92eac29`) et de `43d201f` chargés par `sys.source()`, `sous_groupes_positionnee("annee", integer(0), 0L, …, niveau = 0.95)` sur vecteurs vides → `main` : `etat` `logical`, `smr` `logical` ; `43d201f` : `etat` `character`, `smr` `numeric`). Par le chemin `nom = "segment"`, `etat` sortait déjà `character` sur `main` (l'affectation `r$etat[At > 0] <- …` sur un vecteur vide convertit le type) ; `rapport_observes_attendus` de `calculer_homogeneite()` : lecture du diff de `a418258` (`rep(NA_real_, S)`), *non mesuré* par appel.

**(e) Effets attendus de la seconde annotation du 10/11/2026, (g).**
- Valeurs identiques au bit près et empreintes du résultat changées pour R8 à R13 : *rapportées* par le message de `c776d4b` (mesure de `coder-approfondi`, confirmée par `audit`) et par la batterie de reproductibilité à `e84bda4` (548 tests, 0 échec, 7 échecs attendus `#199`, mesure d'`audit` rapportée par la session), *non remesurées ici*.
- `VERSION_FICHE` inchangée (6) ; aucune table finale, aucun verdict ; visa d'`actuary` du 10/11/2026 (message de `c776d4b`).
- Concordance : l'entrée `denombrement_entier` est en attente dans `tests/concordance_attente.csv:2` jusqu'au passage de `docwriter` (règle 9).
- Restent à l'étape (R) : régénération unique de R8 à R13 sur la CI, retrait des transitions `#199`, `#200` et `#202` et des constantes `*_200` et `*_202`, bascule de l'échec attendu « doubles sans tolérance {#199} » en test ordinaire.

**Mesures.**
- *Vérifiée* : `git show --stat c776d4b 26799f9`, `git diff --stat 5c9998a 81c83da -- R/ tests/reference/`.
- *Vérifiée* (R 4.3.3) : blocs `CLASSES_TOLERANCE` et `TOLERANCES` de `tests/reference/outils_reference.R` extraits par `git show <rév>:…` à `40c1d39`, `26799f9` et `81c83da`, évalués, `table()` des classes ; `setdiff()` des noms : 27 retirées, toutes de classe 0 avant, 0 ajoutée ; liste identique à (e).
- *Vérifiée* : `grep -n 'denombrement_entier\|denombrement_hors_plage\|#199' R/*.R` ; lecture des lignes citées en (c).
- *Vérifiée* (R 4.3.3, environ 20 s pour les 14 constructions) : types produits et contrôle (f), (c) 6 ; lecture des `.tsv`, (c) 7.
- *Non remesurées* : valeurs au bit près et empreintes, (e).

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code.

Issues : #199, #200, #202, #210 (et #201 pour mémoire). Décisions du mainteneur M396, M397 et M399 (10/11/2026). Branche `claude/validation-types-statuts`, PR #208.

## Annotation du 11 novembre 2026 (seconde) — constat de la régénération unique (R) de B18 : R8 à R13 régénérés sur la CI, transitions #199, #200 et #202 closes ; point 9.6 tenu dans les références commitées

Rédigée par `architect` (fiche de routine) à la consignation de fin de la branche `claude/validation-types-statuts` (B18, PR #208), tête `43d201f`. Annotation de **constat**, annoncée par l'annotation du 11/11/2026 (« le constat des références régénérées sera porté par le message du commit de référence, puis par l'annotation de fin de branche »). Le texte ci-dessus, annotations comprises, n'est pas réécrit, sauf la rectification datée de l'annotation du 11/11/2026, (d), dernier tiret (constat m1 de la revue finale d'`audit` ; texte de la même branche, non fusionné).

**(a) Régénération** (étape (R), une seule pour B18) : plans **R8 à R13**, workflow « Références de non-régression », exécution 42982198441, mode `regeneration`, sur `140a41b` ; commit de référence `9aaeba9` par la session principale, après **visa d'`actuary-approfondi` du 11/11/2026, sans condition** (aucune table finale, aucun verdict). Plateforme consignée au message : image `rocker/r-ver:4.3.3@sha256:732d1502…`, BLAS et LAPACK de référence 3.10.0, monothread, Ubuntu 22.04.5, « Plateforme conforme à la plateforme de référence ». *Vérifié* par lecture du message de `9aaeba9` ; artefact et contrôle `MD5SUMS` *rapportés* par ce message, non refaits ici.

**(b) Contenu des références commitées** (*vérifié* par `architect`, 11/11/2026, R 4.3.3 : `git show <rév>:tests/reference/R<n>.tsv`, lignes hors en-tête, comparées entre `5c9998a` et `43d201f`) :
1. **Point 9.6 tenu** : les 27 chemins de `CHEMINS_199` (`tests/test_reproductibilite.R:416`) sont `integer` dans R8 (17 lignes), R9 (17), R10 (16), R11 (5), R12 (5), R13 (5), soit 65 lignes, toutes `double` à `5c9998a` ; aucune ligne dans R1 à R7 ni R14. `etapes/donnees/diagnostics/releves/poids_exclusions/evenements` reste `double` dans R13 (`tests/reference/R13.tsv:83`), exception de M396, Q3 (b).
2. **Lignes du corps changées** : R8 et R9, 18 chacun (17 de type, plus `etapes/validation/parametres/statuts_sous_groupes/statut`, #200) ; R10, 16 (type seul) ; R11 et R12, 6 chacun (5 de type, plus `etapes/homogeneite/parametres/statuts/statut`, #202) ; R13, 5 (type seul). Aucune autre ligne du corps ne change. Le détail des positions de chaîne (2 et 3 pour R8 et R9, 5 pour R11 et R12) et des valeurs inchangées au bit près est celui du tableau avant / après du message de `9aaeba9` (*rapporté*).
3. **R1 à R7 et R14** : fichiers identiques à `5c9998a` (`git diff --quiet 5c9998a 43d201f -- tests/reference/R{1..7,14}.tsv` réussit ; *vérifié*). `git diff --stat 5c9998a 43d201f -- tests/reference/` ne touche que R8 à R13 et `tests/reference/outils_reference.R` (critère d'acceptation du § 1.19 de la feuille de route tenu).

**(c) Transitions closes (point 9.5).** `TRANSITIONS_EN_COURS <- list()` (`tests/test_reproductibilite.R:433`, *vérifié*) ; `transition_199()`, `transition_200()`, `transition_202()` et les constantes `*_200` et `*_202` sont retirées, le commentaire l. 405-415 le consigne (*vérifié* par `grep`) ; `CHEMINS_199` reste, lue par le contrôle des clés retirées de `TOLERANCES`. L'échec attendu « doubles sans tolérance {#199} » est devenu un test ordinaire (message de `9aaeba9`, *rapporté*). Batterie de reproductibilité : **541 tests, 0 échec, 0 échec attendu, 0 succès inattendu** (mesure de la session sur poste, message de `9aaeba9`, et de la revue finale d'`audit` à `43d201f`, *rapportées*, non remesurées ici).

**(d) Processeur consigné** : AMD EPYC 9V74 (avx512f) au lieu d'EPYC 7763 (sans avx512f) pour B16 ; **aucun effet mesuré** : R1 à R7 et R14 « comparaison réussie » dans le même job (*rapporté* par le message de `9aaeba9`). Constat qui s'ajoute à ceux de l'annotation du 10/11/2026, (e) 2 ; il ne lève pas la réserve de la `libm`.

**(e) Concordance** : `tests/concordance_attente.csv` ne porte plus que son en-tête (*vérifié*, une ligne) ; les lignes `denombrement_entier` (#199) et `PHRASES_ATTENDUS_FAIBLES` (#200) ont été retirées par `docwriter` (`fb1fda2`, `513774f`). Batterie `--strict` : 479 tests, 0 échec attendu (*rapporté* par la revue finale d'`audit`).

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code. Les changements de R8 à R13 sont ceux du tableau avant / après de `9aaeba9`. `VERSION_FICHE` inchangée (6).

Issues : #199, #200, #202 (et #201 pour la rectification). Décisions du mainteneur M396 et M397 (10/11/2026). Branche `claude/validation-types-statuts`, PR #208.

## Annotation du 11 novembre 2026 (troisième) — points 3.4 et 9.3 : annonce d'une cinquième classe de tolérance, `optimisation`, pour les grandeurs issues d'un calcul itératif ou d'une optimisation ; valeur fixée par mesure au commit (3) de B19 (ADR 0017, point 8, M415 ; #225)

Rédigée par `architect` à l'étape (0')(d) de la porteuse `claude/lissage-whittaker` (B19, PR #221), tête `fedd350`, après l'acceptation de l'ADR 0017 par le mainteneur le 11/11/2026 (M415 ; point G retenu). Annotation d'**annonce** : elle ne modifie ni `CLASSES_TOLERANCE` ni `TOLERANCES` ; l'annotation de **constat** exigée par les points 3.4 et 9.3 suivra au commit (3) de B19 (#225), avec la valeur mesurée et l'avis d'`actuary`. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés à `fedd350` ; le nom de l'objet fait foi (M77, (b)).

**(a) Motif (ADR 0017, point 8.1).** Sur la plateforme de référence, une construction est identique au bit près ; la tolérance absorbe un écart numérique bénin. Une grandeur issue d'une boucle arrêtée sur un critère (PIRLS de Whittaker-Henderson (b), arrêt sur ε_d) ou d'une optimisation (λ̂ par la LAML, grille puis Brent) peut, sous une perturbation de l'ordre de l'unité d'arrondi, s'arrêter à une itération ou en un point voisins : son écart est borné par la tolérance de l'algorithme, non par l'arithmétique. Aucune des quatre classes actuelles (`CLASSES_TOLERANCE`, `tests/reference/outils_reference.R:91` : exacte, 1e-14, 1e-12, 1e-10) n'est justifiée pour elle sans mesure.

**(b) Classe annoncée.** Une cinquième classe de `CLASSES_TOLERANCE`, nom indicatif **`optimisation`**. Sa **valeur n'est pas fixée ici** : au commit (3), `coder` mesure, sur les plans de référence de Whittaker-Henderson (b), l'écart relatif de λ̂, ν, LAML et `qx` entre l'exécution nominale et des exécutions perturbées de l'ordre de l'arrondi (départ de la grille décalé d'une unité de dernier rang, ordre de sommation modifié) ; il propose la plus petite classe décimale qui couvre dix fois l'écart maximal mesuré ; `actuary` donne son avis. Statut de la valeur : **constat de mesure**, non résultat exact.

**(c) Portée (ADR 0017, point 8.3).** Les clés restent par chemin, non par méthode (point 3.4 ; seconde annotation du 07/11/2026). La classe vaut pour les chemins de l'étape `lissage` qui reçoivent une valeur itérée sous (b) — `qx` de la table lissée, bornes de crédibilité, ν, LAML, λ̂ —, y compris quand le plan est sous (a), le chemin étant le même ; la perte de sensibilité sous (a) est couverte par les tests unitaires (contre-vérification `WH` à 1e-10). Les grandeurs de la validation `lissee` qui en dérivent (attendus, X², ddl) reçoivent la même classe par leurs clés propres. Le nombre d'itérations (`integer`) est exact. Options écartées : la classe 1e-10 sans mesure ; des clés qualifiées par la méthode ; des chemins distincts par méthode (ADR 0017, point 8.4).

**(d) Règle de complétude inchangée** (point 3.4) : toute grandeur `double` nouvelle de l'étape `lissage`, de `coherence_regularite` et de la validation `lissee` reçoit sa classe d'`actuary` avant d'entrer dans une référence (R15, R16, R17, créées au (R) de B19, M415) ; aucune classe n'est devinée ni élargie pour « faire passer » un écart (point 9.3).

**Effet sur les résultats : aucun** par la présente annotation. R1 à R14 ne contiennent aucune grandeur de l'étape `lissage`.

Issues : #225, #223, #224. Décisions M413, M415. ADR 0017. Branche `claude/lissage-whittaker`, PR #221.

## Annotation du 12 novembre 2026 — points 3.4 et 9.3 : classe de tolérance `optimisation` fixée à 1e-3, constat de mesure, portée `lissage/*` seule (M416, option (δ)) ; dépassement du seuil de 1e-6 accepté par `actuary-approfondi` sous la délégation M420, (4) ; clés à déclarer à l'étape (R) de B19 (#225)

Rédigée par `architect` (fiche de routine) au commit (3) de la porteuse `claude/lissage-whittaker` (B19, PR #221), tête `178d92e`, pendant la reprise de #225. Annotation de **constat de la classe**, annoncée par la troisième annotation du 11/11/2026, (b), et par l'ADR 0017, point 8.2 ; elle transcrit le jugement d'`actuary-approfondi` du 12/11/2026. `CLASSES_TOLERANCE` et `TOLERANCES` ne sont **pas** modifiées à ce commit (`tests/reference/outils_reference.R:91` à `178d92e` : quatre classes, *vérifié* par `git grep`) : les clés énumérées en (e) sont déclarées à l'étape (R), avec la création de R15 à R17 (M415). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Mesures** (*rapportées* par la session : mesures de `coder` au commit (3) et contre-mesures d'`actuary-approfondi` ; *non remesurées* par `architect`). Écarts relatifs entre l'exécution nominale et des exécutions perturbées de l'ordre de l'arrondi, sur les plans de référence de Whittaker-Henderson (b) :
- perturbations (i) à (iii) (départ de la grille décalé, ordre de sommation modifié) : au plus 3,4e-8 sur toutes les grandeurs ;
- perturbation (iv), lignes permutées de R16 : `regularite` 3,46e-5, `parametre_lissage` 2,08e-5, `levier` 4,1e-6, `qx` 1,3e-6 ;
- 20 permutations supplémentaires (`actuary-approfondi`) : |Δ ln λ̂| ≤ 2,34e-5 ; `regularite` 3,88e-5 ; `levier` 4,59e-6 ; `qx` 1,46e-6 ;
- chemins de la validation `lissee` sous les mêmes perturbations : attendus 1,46e-6, résidus 1,34e-5.

Écart maximal mesuré : 3,88e-5 (`regularite`). Statut : **constat de simulation** sur un nombre fini de perturbations, non borne démontrée.

**(b) Classe fixée.** `optimisation` = **1e-3**, plus petite classe décimale au moins égale à dix fois l'écart maximal mesuré (10 × 3,88e-5 = 3,88e-4), règle de la troisième annotation du 11/11/2026, (b). Statut de la valeur : **constat de mesure**, non résultat exact. La classe dépasse le seuil de 1e-6 de M416, (3) : elle n'est retenue que par le jugement d'`actuary-approfondi` du 12/11/2026, rendu sous la délégation **M420, (4)** (« au-delà de 1e-6, `actuary-approfondi` juge si l'écart est acceptable et documenté ; s'il l'est, on continue en le notant au corps de la PR »). Motifs du jugement :
1. λ̂ est l'argmax d'une fonction plate (la LAML au voisinage de son maximum) : un bruit d'évaluation de la LAML de l'ordre de 1e-9 se traduit en un déplacement de l'ordre de 1e-5 en ln λ̂ ; il est **irréductible** par la tolérance de Brent (la spécification de #225, § 6, notait déjà que la position du maximum n'est déterminée qu'à environ 1e-4 près en ln λ quelle que soit la tolérance) ;
2. l'incertitude statistique de ln λ̂ est d'ordre 1 : l'écart numérique est de quatre ordres de grandeur en dessous ;
3. sur `qx`, l'écart (1,5e-6 en relatif) est négligeable devant les demi-largeurs des intervalles de crédibilité (quelques pour cent).

L'écart est donc jugé acceptable et documenté ; il est noté au corps de la PR #221 par la session (M420, (4)).

**(c) Portée : chemins `lissage/*` seulement (M416, option (δ)).** Décision du mainteneur du 11/11/2026, consignée en M416, (3) (`docs/feuille-de-route.md` § 4) et formulée dans la spécification de forme de #225, § 6 (commentaire 6799616343 : « la classe mesurée ne vaut que pour les chemins `lissage/*` ; les chemins de la validation, communs aux quatre relations, gardent 1e-12 »). **M416 prévaut** sur :
- la phrase de l'ADR 0017, point 8.3, sur la validation (« les grandeurs de la validation `lissee` qui dérivent de ces valeurs […] reçoivent la même classe par leurs clés propres ») ;
- l'ADR 0017, point 5.5, (v), pour `parametres/ddl_effectifs/ddl_effectifs_retenus` (chemin de la validation, qui « suit la règle des chemins de ν ») ; `table_lissee/levier`, chemin du lissage, reçoit bien la classe `optimisation` ;
- la troisième annotation du 11/11/2026, (c), phrase « Les grandeurs de la validation `lissee` qui en dérivent […] reçoivent la même classe par leurs clés propres », au même titre.
Ces textes ne sont pas réécrits ; ils renvoient à la présente annotation.

**(d) (δ) tenable sur la CI, et ses limites.**
1. **Pourquoi la validation tient à 1e-12** : l'entrée des références est fixe (`jeu_reference()`, `agregats_reference()`, `identical()` contrôlé, point 4), l'image et le BLAS de référence sont les mêmes à la création et à la comparaison (point 5), l'algorithme est déterministe (ADR 0017, point 6.2). Pour R16 et R17, les chemins de la validation sont donc, de fait, des références **au bit près** sur la plateforme de référence.
2. **Conséquence** : tout changement amont de l'ordre des sommes, ou toute variante de `libm` ou de BLAS, fera échouer ces chemins. Ce n'est pas une régression : cela se résout par un tableau avant / après, chaque ligne expliquée par la précision de λ̂ (b), puis par une régénération sous visa (point 9.3 ; règle 9.5).
3. **Test de permutation** (#39, `TOLERANCE_PERMUTATION`, plans R2 à R6) : il **ne doit pas** être étendu à R15, R16 ni R17 (la perturbation (iv) de (a) dépasse 1e-12 sur la validation).
4. **Hors plateforme de référence** (*hypothèse, non mesurée*) : un ulp d'écart sur `-expm1` suffirait à faire échouer `qx_table` (classe exacte) et la statistique `smr` sous `lissee`. **Règle** : si, après (R), la batterie de reproductibilité échoue sur un poste pour R16 ou R17 **dans ces seuls chemins**, la décision revient au mainteneur, entre trois options : comparaison stricte sur la plateforme de référence seule et constat ailleurs ; retrait de la validation `lissee` de R16 ; retour sur (δ). Un échec sur d'autres chemins relève de la règle ordinaire (point 9.3).
5. **Grandeurs nulles par construction** (résidus de conservation `residu_conservation_0` et `residu_conservation_1` ; `smr` et `ecart` sous `lissee`) : leur écart relatif sous perturbation vaut environ 1, avec changement de signe ; la tolérance relative n'y a pas de sens. Elles sont classées `optimisation` (chemins `lissage/*`) avec cette **limite écrite** ; une règle absolue est proposée en #243.

**(e) Clés à déclarer dans `TOLERANCES` à l'étape (R)** (liste d'`actuary-approfondi` ; aucune clé pour une grandeur `integer`, dont le nombre d'itérations : point 9.6 et commentaire de `TOLERANCES`, `tests/reference/outils_reference.R:92`) :

| Classe | Clés |
|---|---|
| `optimisation` (1e-3) | `lissage/resultat/table_lissee/{qx, borne_inf_credibilite, borne_sup_credibilite, levier}` ; `lissage/resultat/segments/{parametre_lissage, ddl_effectifs, regularite, laml, deviance_penalisee, residu_conservation_0, residu_conservation_1}` |
| 1e-14 | `lissage/diagnostics/exposition_centrale_hors_plage` ; `lissage/diagnostics/exposition_initiale_hors_plage` (sous la relation (a)) |
| exacte | `lissage/parametres/{plage_ages, ordre_difference, niveau, parametre_lissage, intervalle_lissage}` ; valeurs des constantes |
| 1e-12 (δ) | `validation/parametres/ddl_effectifs/{ddl_effectifs, ddl_effectifs_retenus}` |

Les autres chemins `double` de la validation `lissee` et de `coherence_regularite` gardent la classe de leur clé existante, ou reçoivent la leur d'`actuary` avant d'entrer dans une référence (troisième annotation du 11/11/2026, (d)). Le constat des clés effectivement déclarées (décomptes par classe avant / après) sera porté par l'annotation de fin de branche.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence. R1 à R14 ne contiennent aucune grandeur de l'étape `lissage`.

Issues : #225, #243, #39. Décisions du mainteneur M416, (3) et M420, (4) (11/11/2026) ; jugement d'`actuary-approfondi` du 12/11/2026 sous M420, (4). ADR 0017, points 5.5, 8.2 et 8.3. Branche `claude/lissage-whittaker`, PR #221.

## Annotation du 12 novembre 2026 (seconde) — constat de fin de la porteuse B19 : clés de `TOLERANCES` effectivement déclarées (148 → 191), `fidelite` et `critere` à 1e-12, règle (d) 4 étendue aux chemins exacts de R15, reproduction de R15 à R17 au bit près sur trois plateformes

Rédigée par `architect` (fiche de routine) à la mise à jour de fin de branche de la porteuse `claude/lissage-whittaker` (B19, PR #221), tête `1ce7c36`. Annotation de **constat**, annoncée par l'annotation du 12/11/2026, (e), dernière phrase (« Le constat des clés effectivement déclarées (décomptes par classe avant / après) sera porté par l'annotation de fin de branche »). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Numéros de ligne relevés à `1ce7c36` ; le nom de l'objet fait foi (M77, (b)).

**(a) Décomptes de `TOLERANCES` par classe** (*vérifié* par `architect`, R 4.3.3 : `parse()` de `tests/reference/outils_reference.R`, évaluation des seules affectations de `CLASSES_TOLERANCE` et `TOLERANCES`, classe lue par `match()` sur `CLASSES_TOLERANCE`, à `origin/main` (`bb991db`) et à `1ce7c36`) :

| Classe | `origin/main` | `1ce7c36` | Ajoutées |
|---|---|---|---|
| exacte | 41 | 60 | 19 |
| 1e-14 | 33 | 42 | 9 |
| 1e-12 | 71 | 75 | 4 |
| 1e-10 | 3 | 3 | 0 |
| `optimisation` (1e-3) | — | 11 | 11 |
| **Total** | **148** | **191** | **43** |

Aucune clé retirée, aucune clé existante changée de classe, aucun doublon de nom (même mesure). `CLASSES_TOLERANCE` compte cinq classes (`tests/reference/outils_reference.R:98`). Décompte identique à celui du message de `e8d7910` (commit des plans R15 à R17 et des clés), qui le rapportait sans la commande.

**(b) Répartition des 43 clés ajoutées** (même mesure) :
1. **21 clés de la liste (e)** de l'annotation du 12/11/2026, toutes présentes avec la classe prescrite : 11 `optimisation` (`lissage/resultat/table_lissee/{qx, borne_inf_credibilite, borne_sup_credibilite, levier}`, `lissage/resultat/segments/{parametre_lissage, ddl_effectifs, regularite, laml, deviance_penalisee, residu_conservation_0, residu_conservation_1}`) ; 2 à 1e-14 (`lissage/diagnostics/exposition_{centrale,initiale}_hors_plage`) ; 6 exactes (`lissage/parametres/{plage_ages, ordre_difference, niveau, parametre_lissage, intervalle_lissage, constantes/valeur}`) ; 2 à 1e-12 (`validation/parametres/ddl_effectifs/{ddl_effectifs, ddl_effectifs_retenus}`, M416, option (δ)) ;
2. **22 clés hors de (e)**, classées sur avis d'`actuary` du 12/11/2026 (troisième annotation du 11/11/2026, (d) : complétude avant l'entrée dans une référence) : `lissage/resultat/segments/{fidelite, critere}` à **1e-12** (produits sous (a) seule, jamais itérés, donc hors du champ de la classe `optimisation` fixé par la troisième annotation du 11/11/2026, (c) ; dix fois l'écart maximal mesuré sous cinq permutations, 3,05e-14, mesure *rapportée* par le commentaire de `tests/reference/outils_reference.R:333-336`) ; `lissage/resultat/table_lissee/poids` à 1e-14 ; cinq échos exacts du plan (`lissage/{plage_ages, ordre_difference, niveau, parametre_lissage, intervalle_lissage}`) ; huit clés exactes et six à 1e-14 de `coherence_regularite` (#144 ; étape sans `libm`).

**(c) Règle (d) 4 étendue à R15** (avis d'`actuary` du 12/11/2026 sur les classes, *rapporté* par la session). La règle de l'annotation du 12/11/2026, (d) 4, visait R16 et R17 ; elle vaut aussi pour les **chemins exacts de R15 hors plateforme de référence** (par exemple les recopies de q de la table évaluée, `coherence_regularite/resultat/ages/qx`, classe exacte, `tests/reference/outils_reference.R:353`). Les chemins à 1e-14 de `coherence_regularite`, où l'annulation amplifie un ulp amont (constat des lignes permutées de R15 : `delta1` 2,5e-11, commentaire de `tests/reference/outils_reference.R:356-361`), ne sont pas nommés par l'avis ; leur sort hors plateforme de référence n'est pas tranché ici : un échec sur un poste dans ces seuls chemins renvoie au mainteneur, entre les trois options de (d) 4 ; un échec ailleurs relève de la règle ordinaire (point 9.3).

**(d) Constat de reproduction de R15 à R17** (*constat*, sur trois plateformes, non borne démontrée ; ne lève ni la réserve de (d) 4 ni celle de la `libm`) :
1. **CI, AMD EPYC 9V74** : création, `f9658e4` (exécution 43184987915, calcul sur `e8d7910`), plateforme de référence (image `rocker/r-ver:4.3.3@sha256:732d1502…`, BLAS et LAPACK de référence 3.10.0, monothread) ; *rapporté* par le message du commit.
2. **CI, Intel Xeon Platinum 8370C** : régénération pour les textes, `b85c819` (exécution 43203864780, calcul sur `f1effbb`), même image. Entre `f9658e4` et `b85c819`, les seules lignes changées de `tests/reference/R15.tsv`, `R16.tsv` et `R17.tsv` sont l'en-tête (processeur, commit, exécution, date, empreintes) et trois ou deux lignes `character` (textes de statut de #144, #244, #245, #246) ; **aucune ligne de double ne change** (*vérifié*, `git diff --unified=0 f9658e4 b85c819 -- tests/reference/R1{5,6,7}.tsv` : 13, 12 et 12 lignes retirées, toutes d'en-tête ou de type `character`).
3. **Poste de session (cloud), Intel Xeon @ 2,10 GHz, R 4.3.3, BLAS et LAPACK 3.12.0** (`sessionInfo()`, `La_version()`) : `Rscript tests/test_reproductibilite.R` à `1ce7c36` (*vérifié* par `architect`, 12/11/2026, 3 min 25 s) : 600 tests, 0 échec, 0 échec attendu, 0 succès inattendu ; R15 : 502 grandeurs, 502 identiques au bit près ; R16 : 394 sur 394 ; R17 : 403 sur 403 ; 0 sous tolérance, 0 écart structurel. Les seules grandeurs non identiques au bit près de la batterie sont dans R4 et R5 (`etapes/brut/resultat/poisson/probabilite_borne_sup_asymptotique`, un élément chacun, écart relatif 1,3e-16, sous la tolérance 1e-12) : hors du lissage, déjà couvertes par la lecture des doubles selon la plateforme (annotation du 18/10/2026).

Conséquence : sur ces trois plateformes, la classe `optimisation` et la règle (δ) n'ont absorbé aucun écart (écart relatif maximal 0 dans chaque classe, bilans de R15 à R17) ; la règle (d) 4 n'a pas été exercée.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence.

Issues : #223, #224, #225, #144, #244, #245, #246, #243. Décisions du mainteneur M415, M416, (3), M420, (1) et (4). Avis d'`actuary` et d'`actuary-approfondi` du 12/11/2026. Branche `claude/lissage-whittaker`, PR #221.

## Annotation du 19 novembre 2026 — points 3.4 et 9.3 : cinq clés de `TOLERANCES` ajoutées par #218 (écart minimal détectable de l'étape `homogeneite`), trois exactes et deux en classe 1e-10

Rédigée par `architect` (fiche de routine) sur la branche `claude/statuts-suffisance` (B30, PR #328), sur l'arbre de travail non commité posé sur `805a5d9`, d'après l'avis d'`actuary` du 19/11/2026 (mesuré). Annotation de **constat**, exigée par les points 3.4 et 9.3 pour toute modification de `TOLERANCES` ; elle est soumise au mainteneur. Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Clés ajoutées (#218).** Bloc « Écart minimal détectable (#218) » de `TOLERANCES`, dans les clés de l'étape `homogeneite`, avant celles du lissage :

| Clé | Classe | Justification |
|---|---|---|
| `homogeneite/parametres/niveau_ecart_minimal` | exacte | recopie de la constante `NIVEAU_ECART_MINIMAL` (littéral 0.05, sans arithmétique) |
| `homogeneite/parametres/puissance_ecart_minimal` | exacte | recopie de `PUISSANCE_ECART_MINIMAL` (littéral 0.80) |
| `homogeneite/parametres/seuil_ecart_minimal` | exacte | recopie de `SEUIL_ECART_MINIMAL` (littéral 1.25) |
| `homogeneite/resultat/ecart_minimal/theta_80_superieur` | 1e-10 | racine θ_80 > 1 de λ_s(θ) = λ_80, λ_s étant la statistique du score du test global appliquée à δ_s(θ) ; voir (b) |
| `homogeneite/resultat/ecart_minimal/theta_80_inferieur` | 1e-10 | racine θ_80 < 1, même construction |

Les trois constantes sont des conventions du package restituées dans les paramètres de l'étape, non des paramètres du plan (commentaire qui précède `NIVEAU_ECART_MINIMAL` dans `R/validation.R`) : la même valeur littérale est recopiée, sans calcul, d'où la classe exacte (règle de la classe exacte pour les échos de constantes, annotation du 12/11/2026 (seconde), (b) 1, `lissage/parametres/constantes/valeur`).

**(b) Classe 1e-10 de θ_80 (avis d'`actuary` du 19/11/2026, mesuré).**
1. **Transmission de l'erreur.** θ_80 est obtenu par résolution (`stats::uniroot`, dans `ecart_minimal_homogeneite()` de `R/validation.R`) de λ_s(θ) = λ_80. Une erreur relative ε de λ_s se transmet à θ_80 en erreur relative ε |θ − 1| (1 + π(θ − 1)) / (2θ) à deux segments en strate unique, où π = π_sc est la part de l'exposition centrale du segment s dans la strate c, c'est-à-dire sa part attendue des décès de la strate sous H0 (résultat exact ; au premier ordre près de θ = 1, ε |θ − 1| / 2) ; le rapport (erreur relative de θ_80) / ε est mesuré par `actuary` à **environ 0,043** sur R11 (0,0432 à 0,0435 selon le segment et la branche) : ε = 1e-10 donne une erreur relative d'environ **4,3e-12** sur θ_80. La résolution **amortit** l'erreur de la statistique au lieu de l'amplifier (*rapporté* d'après l'avis d'`actuary` ; non remesuré par `architect`).
2. **Choix de la classe.** 1e-10 est retenue pour que θ_80 reste dans la classe de la statistique du score dont il dépend (`homogeneite/resultat/tests/statistique`, classe 1e-10 depuis la seconde annotation du 08/11/2026, (a) 1, M313). Remarque d'`architect` : une classe plus fine (1e-12) serait tenable sur R11 d'après le rapport mesuré (environ 0,043), mais ferait dépendre la classe d'une grandeur aval d'un facteur propre au plan ; une classe plus large n'a aucun motif.
3. **Tolérance de la résolution.** La racine est cherchée en u ∈ (0, 1) avec `tol = 1e-14` : θ = 1 / (1 − u) sur la branche supérieure, θ = u sur la branche inférieure (appels de `stats::uniroot` sur `f_sup` et `f_inf` dans `ecart_minimal_homogeneite()`, *vérifié* par lecture). Un changement du chemin d'itération sous une perturbation amont déplace la racine d'au plus l'ordre de cette tolérance, soit environ θ² · 1e-14 en absolu sur la branche supérieure (dθ = du / (1 − u)²) et 1e-14 sur la branche inférieure : très en deçà de 1e-10 tant que θ reste modéré (*hypothèse* de raisonnement, non mesurée). θ_80 n'entre donc pas dans le champ de la classe `optimisation`, réservée aux chemins `lissage/*` (annotation du 12/11/2026, M416, option (δ)).
4. **Condition de réexamen.** Sur la branche supérieure, la sensibilité croît avec θ : le facteur exact tend vers π/2 quand θ → ∞ (vers 1/2 au plus) et le terme de résolution de (3) croît comme θ². Un plan de référence où θ_80 serait très loin de 1 appelle une nouvelle mesure d'`actuary` et, le cas échéant, une annotation qui reclasse les deux clés.

**(c) Décompte** (*vérifié* par `architect`, 19/11/2026, R 4.3.3 : `parse()` du fichier, évaluation des seules affectations de `CLASSES_TOLERANCE` et `TOLERANCES`, `table()` des valeurs ; `HEAD` = `805a5d9` lu par `git show HEAD:tests/reference/outils_reference.R`) :

| Classe | `805a5d9` | arbre de travail | Ajoutées |
|---|---|---|---|
| exacte | 60 | 63 | 3 |
| 1e-14 | 42 | 42 | 0 |
| 1e-12 | 75 | 75 | 0 |
| 1e-10 | 3 | 5 | 2 |
| `optimisation` (1e-3) | 11 | 11 | 0 |
| **Total** | **191** | **196** | **5** |

Aucune clé retirée, aucune clé reclassée, aucun doublon de nom (même mesure). `CLASSES_TOLERANCE` inchangée (cinq classes).

**(d) Exercice des clés.** Seuls R11 et R12 ont l'étape `homogeneite` au plan ; les cinq chemins y entrent par la transition #218 (`tests/test_reproductibilite.R`, bloc « Transition #218 »), à clore par la régénération unique (R) de B30. Avant cette régénération, les deux clés 1e-10 ne sont exercées par aucune valeur figée, seulement par les contrôles de la transition et les tests unitaires.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence. Les grandeurs ajoutées sont nouvelles ; aucune valeur existante ne change.

Issues : #218, #168. Décision M313. Avis d'`actuary` du 19/11/2026. Branche `claude/statuts-suffisance`, PR #328.

## Annotation du 19 novembre 2026 (seconde) — correction du point (b) 4 de l'annotation du 19/11/2026 : facteur de transmission de l'erreur non borné, condition de réexamen symétrique

Rédigée par `architect` (fiche de routine) sur la branche `claude/statuts-suffisance` (B30, PR #328), tête `a55b18e`, en exécution de la décision du mainteneur du 19/11/2026 (M549 (a) : annoter dans B30), d'après le constat C6 d'`actuary` (validation de la documentation de fin de branche, 19/11/2026, mesuré). **Statut : proposée, soumise au mainteneur** ; son acceptation fait l'objet d'une question séparée. Annotation **corrective** : l'annotation du 19/11/2026 (première) n'est pas réécrite ; son point (b) 4 se lit avec la présente, qui en remplace la première phrase et la condition de réexamen.

**(a) Erreur corrigée.** Le point (b) 4 écrit : « le facteur exact tend vers π/2 quand θ → ∞ (vers 1/2 au plus) ». C'est faux. Le facteur du point (b) 1, f(θ, π) = |θ − 1| (1 + π(θ − 1)) / (2θ), est équivalent à πθ/2 quand θ → ∞ : il n'est pas borné sur la branche supérieure. Sur la branche inférieure, il est équivalent à (1 − π)/(2θ) quand θ → 0, sans borne non plus. La résolution n'amortit donc l'erreur de λ_s que sur une plage de θ (point (c)) ; le constat « amortit » du point (b) 1 reste juste pour R11 et R12 (point (e)).

**(b) Origine du facteur** (résultat exact, à deux segments en strate unique, mêmes notations qu'au point (b) 1). p_s(θ) = πθ / (1 + π(θ − 1)) ; λ_s(θ) = D (p_s(θ) − π)² / (D π(1 − π)) = D π(1 − π) (θ − 1)² / (1 + π(θ − 1))², D étant les décès de la strate ; d log λ_s / d log θ = 2θ / ((θ − 1)(1 + π(θ − 1))). Une erreur relative ε de λ_s donne une erreur relative ε / |d log λ_s / d log θ| = ε f(θ, π) sur θ_80, ce qui redonne la formule du point (b) 1.

**(c) Plage où le facteur reste inférieur à 1.** À θ fixé, f est croissant en π sur la branche supérieure (θ > 1) et décroissant en π sur la branche inférieure (θ < 1). Ses bornes supérieures sur π ∈ [0 ; 1] sont donc (θ − 1)/2, en π = 1, et (1 − θ)/(2θ), en π = 0. Il s'ensuit : **f(θ, π) < 1 pour tout π ∈ [0 ; 1] si et seulement si θ ∈ (1/3 ; 3)**. Pour π dans l'ouvert (0 ; 1), ces bornes ne sont pas atteintes et les extrémités 1/3 et 3 sont aussi admises, distinction sans portée pratique. Hors de cette plage, la résolution amplifie l'erreur de λ_s pour une partie des parts π. Exemples : π = 0,9 et θ = 100 donnent f ≈ 44,6 ; π = 0,1 et θ = 0,05 donnent f ≈ 8,60.

**(d) Mesures.**
1. `actuary` (19/11/2026, *rapporté*) : perturbation relative de λ_s et nouvelle racine par `uniroot`, en 21 points ; f = 44,6 (π = 0,9, θ = 100) et 8,60 (π = 0,1, θ = 0,05).
2. `architect` (19/11/2026, *vérifié*, R 4.3.3, script hors dépôt) : λ_s de (b) en forme close (D = 1000) ; λ_s multiplié par 1 + 10⁻⁶, racine recherchée par `uniroot` (`tol = 1e-15`) sur la même branche ; rapport (erreur relative de θ) / 10⁻⁶ comparé à f sur une grille de 60 points (θ ∈ {0,05 ; 0,2 ; 1/3 ; 0,5 ; 0,8 ; 0,917 ; 1,091 ; 1,25 ; 2 ; 3 ; 10 ; 100}, π ∈ {0,01 ; 0,1 ; 0,5 ; 0,9 ; 0,99}). Écart relatif maximal 4,9e-5, de l'ordre du terme de second ordre en 10⁻⁶. Valeurs : 8,5975 (forme close) contre 8,5975 (numérique) en (π, θ) = (0,1 ; 0,05) ; 44,5995 contre 44,6015 en (0,9 ; 100). Rapports f / (πθ/2) en θ = 10⁶ et f / ((1 − π)/(2θ)) en θ = 10⁻⁶, π = 0,5 : 1 et 1. Maximum de f sur π ∈ [0 ; 1] (pas 10⁻³) et θ dans (1/3 ; 3) (2 001 points) : inférieur à 1, la borne 1 étant approchée aux extrémités. Ce maximum vaut 1,005 en θ = 3,01 et 1,0152 en θ = 0,33. π qui maximise f : 1 en θ = 2, 0 en θ = 0,5.

**(e) Condition de réexamen** (remplace celle du point (b) 4). Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` appellent une nouvelle mesure d'`actuary` et, le cas échéant, une annotation qui les reclasse, dans deux cas : (1) un plan de référence donne θ_80, sur l'une ou l'autre branche, hors de (1/3 ; 3) ; (2) le terme de résolution θ² · 10⁻¹⁴ du point (b) 3 approche 10⁻¹⁰. Avec la tolérance actuelle de `uniroot` (`tol = 1e-14`), la condition (2) n'est atteinte que pour θ de l'ordre de 10², donc déjà couverte par la condition (1) ; elle reste écrite pour le cas où cette tolérance changerait. Aujourd'hui, R11 et R12 sont les seules références à porter θ_80 : leurs valeurs vont de 0,91695 à 1,09057 (*vérifié*, `grep ecart_minimal/theta_80 tests/reference/R1{1,2}.tsv`). La borne supérieure de f sur π y est inférieure à 0,046, ce qui concorde avec le rapport d'environ 0,043 mesuré sur R11 au point (b) 1.

**Effet sur les résultats : aucun.** La présente annotation ne modifie aucun code, aucune référence ni aucune clé de `TOLERANCES`. Les deux clés restent en classe 1e-10.

Issues : #218. Décision du mainteneur M549 (a). Constat C6 d'`actuary` du 19/11/2026. Branche `claude/statuts-suffisance`, PR #328.

*Mention datée du 19 novembre 2026 (`architect`, sur `f1970e3`) — acceptation de l'annotation précédente.* L'annotation du 19 novembre 2026 (seconde), corrective du point (b) 4 (commit `e9180aa`), est **acceptée telle quelle** par le mainteneur le 19/11/2026 (**M550** ; suite de M549 (a) ; *rapportée* par la session, réponse du mainteneur à sa question) ; elle vaut à compter de cette date. Rien de ce qui précède n'est réécrit, ligne de statut de l'annotation seconde comprise : celle-ci se lit avec la présente mention. Le point (b) 4 de l'annotation du 19/11/2026 (première), acceptée par M547 (a), se lit désormais avec les points (a) à (e) de l'annotation seconde : première phrase et condition de réexamen remplacées. **Effet sur les résultats : aucun.** Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10.

## Annotation du 19 novembre 2026 (troisième) — nouveau calcul de θ_80 (constat C1 de la revue finale de B30) : points (b) 1 à 3 de l'annotation du 19/11/2026 et (e) (2) de la seconde mis à jour ; classe 1e-10 des deux clés conservée

Rédigée par `architect` (fiche de routine) sur la branche `claude/statuts-suffisance` (B30, PR #328), tête `2f3de1f`, en exécution de la décision du mainteneur du 19/11/2026 (**M551** (4) : annotation acceptée dans son principe), d'après la spécification d'`actuary-approfondi` du 19/11/2026 (correction du constat C1 de la revue finale, points 1.1 à 1.5 et 2 ; *rapportée*, fichier de travail hors dépôt). **Statut : proposée, soumise au mainteneur** ; son acceptation fait l'objet d'une question séparée. Annotation **corrective** : les annotations du 19/11/2026 (première et seconde) et la mention d'acceptation M550 ne sont pas réécrites ; elles se lisent avec la présente à compter du commit de la correction de C1 (étape (6′) de B30), qui seul change le code.

**(a) Ce qui est dépassé.** Les points (b) 1 à 3 de l'annotation du 19/11/2026 (première) et le point (e) (2) de la seconde décrivent l'ancien calcul de θ_80 : λ_s(θ) obtenue par la statistique du score du test global (`statistique(Dm)` de `score_homogeneite()`, même système réduit, même groupe de référence ; F218, clause « un seul système réduit »), résolution par `stats::uniroot` en t = 1 − 1/θ (branche supérieure) ou t = θ (branche inférieure), t ∈ (0, 1), `tol = 1e-14`. Ce calcul soustrait des quantités voisines (U = O − A, diagonale de la V réduite) : pour un segment de part d'exposition infime, la construction s'arrêtait sur une « erreur de programmation » ou rendait des θ_80 absurdes, selon l'ordre des segments (constat C1 d'`audit`, confirmé par `/code-review`). La clause « un seul système réduit » est levée pour θ_80 par M551 (2) ; le test global (T, p, z) reste calculé comme avant.

**(b) Nouveau calcul** (spécification d'`actuary-approfondi`, points 1.1 à 1.5 et 2 ; *rapporté*, à vérifier par `audit` sur le commit de (6′)) :
1. **λ_s sans soustraction.** Pour chaque segment s à l'état `produite`, s est la référence dans sa composante connexe C(s) ; λ_s = b′ L_s⁻¹ b, où L_s est la V du test global restreinte à C(s) \ {s} et b_j = Σ_c D_.c π_jc |h_c(θ)| ≥ 0. C'est la même quantité que δ′V⁻δ (identité exacte) : la valeur mathématique de λ_s, donc le facteur f(θ, π) de la seconde annotation, (b), ne changent pas ; seule la représentation numérique change. h_c s'écrit en u = log θ avec a_c = Σ_{k≠s} E_kc / E_.c (jamais 1 − π_sc), |h_c| = 0 si π_sc = 0 ; L_s est factorisée par une élimination qui n'emploie que +, × et / sur des positifs. Le résultat ne dépend ni de l'ordre des segments ni de la référence du test global.
2. **Résolution en u = log θ**, sur un intervalle [b/2 ; b] (ou [0 ; 1]) obtenu par doublement de b depuis 1, tant que λ_s(b) ≤ λ_80 et b < 1024 ; branche inférieure symétrique en u négatif ; `stats::uniroot` avec `tol = .Machine$double.eps` ; θ_80 = exp(û).
3. **Postcondition** sur la valeur restituée : θ̂ fini, strictement positif, différent de 1, et |λ_s(log θ̂) / λ_80 − 1| ≤ `TOLERANCE_ECART_MINIMAL` (1e-8, inchangée) ; la règle `non_atteint` (limite ≤ λ_80 (1 + `TOLERANCE_ECART_MINIMAL`)) est inchangée.
4. **État `precision_insuffisante`** (valeur NA), branche par branche, quand un pivot de la factorisation n'est pas fini ou pas strictement positif, quand λ_s(±∞) n'est pas fini, ou quand la postcondition n'est pas tenue ; il remplace l'arrêt sur « erreur de programmation » et ne déclenche **aucun signal** (M551 (3)).

**(c) Transmission de l'erreur** (remplace le point (b) 3 de l'annotation du 19/11/2026, première). Deux termes, désormais tous deux relatifs sur θ :
1. **Terme de résolution.** `uniroot` (`zeroin` de R) s'arrête quand la demi-largeur de l'intervalle encadrant est au plus `2 * DBL_EPSILON * |b| + tol / 2` (*vérifié* par lecture de `src/library/stats/src/zeroin.c` des sources de R, version de développement ; inchangé en R 4.3.3, *hypothèse*). Avec `tol` = ε = 2,2e-16, l'erreur absolue sur u est au plus (4 |u| + 1) ε, et dθ / θ = du : l'erreur **relative** sur θ est au plus (4 |log θ| + 1) ε, au lieu d'environ θ² · 10⁻¹⁴ en absolu (θ · 10⁻¹⁴ en relatif) sur la branche supérieure et 10⁻¹⁴ en absolu (10⁻¹⁴ / θ en relatif) sur la branche inférieure. Bornes : 3,0e-16 sur R11 et R12 (|log θ| ≤ 0,0867) ; 6,3e-13 pour le plus grand θ fini (|u| = 709,78) ; 9,1e-13 à |u| = 1024. Ce terme reste très en deçà de 1e-10 pour tout θ représentable.
2. **Terme de conditionnement.** Une erreur relative ε_λ de λ_s (perturbation amont, ou arrondi de son évaluation) se transmet à θ_80 en erreur relative f(θ, π) ε_λ (seconde annotation, (b) et (c) ; inchangé, propriété de λ_s et non de sa représentation). Le nouveau calcul réduit ε_λ (aucune cancellation ; écart à une référence à 80 chiffres de 9,9e-16 à 1,3e-16 sur R11 et R12 d'après `actuary-approfondi`, *rapporté*) mais ne change pas f.
3. **Postcondition.** Le seuil 1e-8 de (b) 3 garde l'échec ; il ne mesure pas la précision obtenue. Le résidu |λ_s(û) / λ_80 − 1| mesuré est de quelques ε (point (e)).

**(d) Classe 1e-10 des deux clés conservée.** Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10 (*aucune modification de `TOLERANCES`* ; motif du commentaire qui les précède dans `tests/reference/outils_reference.R` à aligner par `coder`, surface de la spécification, point 5). Motifs : (1) θ_80 est une fonction de la même quantité que la statistique du test global, sur la même V : le motif du point (b) 2 de l'annotation du 19/11/2026 (première) — même classe que `homogeneite/resultat/tests/statistique` (1e-10, M313) — tient, la lecture « θ_80 dépend de la statistique calculée par `score_homogeneite()` » devenant « θ_80 dépend de la même quantité, calculée sans soustraction » ; (2) le terme de résolution (c) 1 ne dépasse pas 9,1e-13 en relatif ; (3) le facteur f de (c) 2 n'est pas borné hors de (1/3 ; 3) : une classe plus fine ferait dépendre la classe d'un facteur propre au plan (remarque du point (b) 2, inchangée) ; (4) l'effet de la correction sur R11 et R12 est d'au plus 8,9e-16 en relatif sur les huit valeurs de θ_80 (spécification, § 3, *rapporté* ; la régénération (R′) le remesure). L'état `precision_insuffisante` restitue NA : un passage de `produite` à `precision_insuffisante`, ou l'inverse, change la position des valeurs non finies et relève de la **structure**, non de la tolérance (`comparer_references()`, branche des valeurs non finies ou manquantes, *vérifié* par lecture de `tests/reference/outils_reference.R` à `2f3de1f`) ; aucun des 17 plans de référence n'est attendu dans cet état.

**(e) Mesures** (`architect`, 19/11/2026, *vérifié*, R 4.3.3, script hors dépôt `transmission.R` du répertoire de travail de la session) : deux segments en strate unique ; λ_80 = 7,8488605093261974 (`uniroot` sur `pchisq`, niveau 0,05, puissance 0,80) ; λ_s de (b) 1 réduite à D a |h|² / π (π = p, a = 1 − p) ; référence : forme close θ⁺ = (1 + q r) / (1 − p r), θ⁻ = (1 − q r) / (1 + p r), r = √(λ_80 / (D p q)), restreinte à p r < 0,5 (resp. q r < 0,5) pour rester bien conditionnée ; grille p ∈ {1e-6 ; 1e-3 ; 0,01 ; 0,1 ; 0,3 ; 0,5 ; 0,7 ; 0,9 ; 0,99 ; 0,999}, D ∈ {10 ; 100 ; 1e3 ; 1e4 ; 1e6 ; 1e9}, deux branches : **91 points**, θ de 0,0335 à 887,7.
1. Nouvelle résolution ((b) 2) : erreur relative maximale à la forme close **4,4e-16 (2 ε)**, au niveau de l'arrondi de la forme close elle-même ; rapport à la borne (4 |u| + 1) ε au plus 0,999 ; résidu relatif |λ_s(û) / λ_80 − 1| au plus **1,3e-15 (6 ε)**.
2. Ancienne résolution (t ∈ (0, 1), `tol = 1e-14`) sur la même grille : erreur relative maximale **5,6e-14** ; rapport aux bornes relatives θ · 10⁻¹⁴ (supérieure) et 10⁻¹⁴ / θ (inférieure) au plus 0,244. Au point le plus éloigné de 1 de chaque branche : θ = 887,7 (p = 1e-6, D = 10), 2,4e-14 (ancienne) contre 2,2e-16 (nouvelle) ; θ = 0,0335 (p = 0,999, D = 10), 6,7e-15 contre 2,2e-16.

**(f) Condition de réexamen** (adapte le point (e) de la seconde annotation). La condition (1) — un plan de référence donne θ_80, sur l'une ou l'autre branche, hors de (1/3 ; 3) — **reste** : elle porte sur le facteur f, que le nouveau calcul ne change pas. La condition (2) — terme de résolution θ² · 10⁻¹⁴ proche de 10⁻¹⁰ — est **remplacée** : le terme de résolution vaut au plus (4 |log θ| + 1) ε, soit 9,1e-13 sur tout le domaine de la recherche ; il ne peut approcher 10⁻¹⁰. Nouvelle condition (2) : la tolérance de `uniroot`, la variable de résolution (u = log θ) ou la postcondition (`TOLERANCE_ECART_MINIMAL`) change ; s'y ajoute (3) : un plan de référence porte un segment à l'état `precision_insuffisante`. Chacune appelle une nouvelle mesure d'`actuary` et, le cas échéant, une annotation qui reclasse les deux clés.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code, aucune référence ni aucune clé de `TOLERANCES`. Le commit de la correction de C1 (étape (6′) de B30) change les huit valeurs de θ_80 de R11 et R12 au plus de 8,9e-16 en relatif, les chaînes des deux statuts `ecart_minimal`, `EMPREINTE_CODE`, `fiche/empreintes/code` des 17 plans, les octets des 17 rapports figés et `fiche/empreintes/resultat` de R11 et R12 (spécification, § 3, *rapporté*) ; seconde régénération (R′) de R1 à R17 sur la CI (M551 (1)). Ni table finale, ni verdict de validation, ni valeur de table homologuée : visa d'`actuary`.

Issues : #218, #334. Décisions du mainteneur M547, M550, M551. Constat C1 de la revue finale de B30 (`audit`, `/code-review`). Spécification d'`actuary-approfondi` du 19/11/2026. Branche `claude/statuts-suffisance`, PR #328.

*Mention datée du 19 novembre 2026 (`architect`, sur `9d1b16d`) — acceptation de l'annotation précédente.* L'annotation du 19 novembre 2026 (troisième), nouveau calcul de θ_80 (commit `9d1b16d`), est **acceptée telle quelle** par le mainteneur le 19/11/2026 (**M552** (a) ; suite de M551 (4) ; *rapportée* par la session, réponse du mainteneur à sa question). Rien de ce qui précède n'est réécrit, ligne de statut de l'annotation troisième comprise : celle-ci se lit avec la présente mention. Comme l'annotation l'énonce, les points (b) 1 à 3 de l'annotation du 19/11/2026 (première) et le point (e) (2) de la seconde se lisent avec ses points (a) à (f) à compter du commit de la correction de C1 (étape (6′) de B30). **Effet sur les résultats : aucun** par la présente mention. Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10 ; les changements de résultats sont ceux du commit de (6′), sous visa d'`actuary`, et de la régénération (R′) (M551 (1)).

*Mention datée du 20 novembre 2026 (`architect`, sur `370458c`) — correction de l'annotation du 19/11/2026 (troisième) ; voie (ii) vers `precision_insuffisante`.* Mention **corrective**, demandée par le mainteneur et **acceptée** par lui le 20/11/2026 (**M554** (b) ; *rapportée* par la session), d'après la validation de la documentation de (6′) par `actuary` (20/11/2026, verdict « à reprendre » ; *rapportée*). Rien de ce qui précède n'est réécrit, annotation troisième et mention d'acceptation M552 comprises : elles se lisent avec la présente.

1. **Nombre de valeurs de θ_80 changées.** Le paragraphe « Effet sur les résultats » de l'annotation troisième annonce que le commit de (6′) « change les huit valeurs de θ_80 de R11 et R12 » ; il faut lire : **six** des huit valeurs changent, au plus de 8,9e-16 en relatif ; deux sont identiques au bit près. Mesure (`architect`, 20/11/2026, *vérifié* : `git show 303d6e0:tests/reference/R1{1,2}.tsv` et `git show e6bbcad:…`, lignes `etapes/homogeneite/resultat/ecart_minimal/theta_80_*`, colonnes dans l'ordre de `…/sexe` = F, H ; écarts relatifs par `abs(apres / avant - 1)`, R 4.3.3) :

   | Grandeur | Avant (`303d6e0`) | Après (`e6bbcad`) | Écart relatif |
   |---|---|---|---|
   | R11 θ⁺ F | 1.0905742202847217 | 1.0905742202847217 | 0 (inchangé) |
   | R11 θ⁺ H | 1.0902398476759858 | 1.090239847675986 | 2,2e-16 |
   | R11 θ⁻ F | 0.91722936208179717 | 0.91722936208179673 | 4,4e-16 |
   | R11 θ⁻ H | 0.91694813741234871 | 0.91694813741234871 | 0 (inchangé) |
   | R12 θ⁺ F | 1.0358799859016024 | 1.0358799859016017 | 6,7e-16 |
   | R12 θ⁺ H | 1.0358603682851877 | 1.0358603682851868 | 8,9e-16 |
   | R12 θ⁻ F | 0.9653810789724947 | 0.96538107897249537 | 6,7e-16 |
   | R12 θ⁻ H | 0.9653627964726309 | 0.96536279647263123 | 4,4e-16 |

   Le motif (4) du point (d) de l'annotation troisième (« au plus 8,9e-16 en relatif sur les huit valeurs ») reste exact : le maximum mesuré est 8,9e-16 (R12 θ⁺ H) et deux écarts sont nuls. Classe 1e-10 des deux clés inchangée.

2. **Borne de résolution en R 4.3.3.** Au point (c) 1 de l'annotation troisième, le statut « inchangé en R 4.3.3, *hypothèse* » est levé : la borne (4 |log θ| + 1) ε est **vérifiée pour R 4.3.3**. Lecture d'`actuary` (20/11/2026, *rapportée*) sur les sources du tag R-4-3-3, relue par `architect` (20/11/2026, *vérifié*) : `src/library/stats/src/zeroin.c` du tag `R-4-3-3` (miroir `wch/r-source`, `tags/R-4-3-3` ; SHA-256 du fichier lu `7e7214085a1a4b3766196cae3a36283a95e5a84161433cb34895cc61377ae15d`, copie hors dépôt) : `#define EPSILON DBL_EPSILON` (ligne 84), `tol_act = 2*EPSILON*fabs(b) + tol/2;` (ligne 134), arrêt sur `fabs(new_step) <= tol_act || fb == (double)0` (ligne 137), `new_step` étant la demi-largeur de l'intervalle encadrant ; `uniroot()` (`src/library/stats/R/nlm.R` du même tag) a `maxiter = 1000` par défaut. Angle mort relevé par `actuary` : si `maxiter` était atteint, `R_zeroin2` rend le dernier point sans garantie de largeur (lignes 188 à 193, `*Maxit = -1`) ; la postcondition ((b) 3) rattrape alors la valeur (état `precision_insuffisante` si le résidu dépasse `TOLERANCE_ECART_MINIMAL`).

3. **Voie (ii) vers `precision_insuffisante` : débordement intermédiaire.** `actuary` (20/11/2026, *rapporté* ; mesure à reprendre par `coder` dans le test du correctif) a trouvé une voie réelle vers l'état `precision_insuffisante` qui ne relève pas d'une racine non représentable : avec la recette agrégats, une exposition de l'ordre de 1e-308 fait déborder en `Inf` le produit intermédiaire D · |h_c| quand u → −∞, alors que la racine est représentable. Le point (b) 4 de l'annotation troisième se lit donc avec cette précision : un λ_s(±∞) non fini ou un résidu non tenu peut venir, à `c35eb9d`, d'un débordement d'un produit intermédiaire et non de la seule racine. **Correction** décidée dans B30 par le mainteneur (**M554** (a)) : π · |h| calculé avant la multiplication par D, test associé, commentaire du test T6 aligné ; troisième passage de `coder-approfondi` sur (6′), en exception à « au plus une reprise » ; commit de la correction à venir. Le texte du statut (« la racine n'est pas représentable en double précision ») n'est **pas** reformulé dans B30 : il reste figé dans les références ; sa reformulation passe par une issue, à rédiger (M554 (a)). La condition de réexamen (f) (3) est inchangée.

**Effet sur les résultats : aucun** par la présente mention. Le correctif de M554 (a) ne doit changer aucune valeur de R1 à R17 au bit près (à mesurer par `coder` ; pas de régénération si l'identité est constatée, M554 (a)) ; `EMPREINTE_CODE` change, comme à chaque commit `moteur:` (`fiche/empreintes/code` comparée par jeton, annotation du 20/10/2026 (seconde)). Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10.

Issues : #218. Décisions du mainteneur M551, M552, M554. Validation de la documentation de (6′) par `actuary` du 20/11/2026. Branche `claude/statuts-suffisance`, PR #328.

*Mention datée du 20 novembre 2026 (seconde) (`architect`, sur `25f8d54`) — commit du correctif de M554 (a) ; voies restantes vers `precision_insuffisante`.* Rien de ce qui précède n'est réécrit, mention du 20/11/2026 comprise : elle se lit avec la présente. Au point 3 de cette mention, « commit de la correction à venir » se lit désormais : commit **`25f8d54`** (`moteur:`, 20/11/2026 ; *vérifié*, `git show 25f8d54`), troisième passage de `coder-approfondi` sur (6′) ; le produit π_jc · |h_c| est formé avant la multiplication par D_c, avec repli (M / den) · num sur les lignes où |h_c| n'est pas représentable ; test I T7. Après ce correctif, la voie (ii), débordement du produit intermédiaire D · |h_c|, **n'existe plus**. Les voies restantes vers l'état `precision_insuffisante` sont : la racine très proche de 1 ; la racine non représentable ; la limite b²/d qui déborde ; les parts dénormalisées (*rapporté*, surface d'impact documentaire du message de `25f8d54` ; visa d'`actuary` du 20/11/2026, *rapporté* par la session). Le texte du statut reste figé dans B30 (M554 (a)) ; la condition de réexamen (f) (3) de l'annotation du 19/11/2026 (troisième) est inchangée.

**Effet sur les résultats : aucun** par la présente mention. Constat du commit `25f8d54` (*rapporté*, message du commit) : R1 à R17 identiques au bit près, hors `EMPREINTE_CODE` et `fiche/empreintes/code` (comparée par jeton) ; pas de régénération (M554 (a)) ; les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10.

Issues : #218. Décision du mainteneur M554. Branche `claude/statuts-suffisance`, PR #328.

*Mention datée du 20 novembre 2026 (troisième) (`architect`, sur `39c8a80`) — grandeur mesurée par le 8,9e-16 ; écart relatif exact.* Exécute M555 (c), décision du mainteneur du 20/11/2026 (acceptée dans son principe). Rien de ce qui précède n'est réécrit : le point (d) (4) de l'annotation du 19/11/2026 (troisième), son paragraphe « Effet sur les résultats » et le tableau du point 1 de la mention corrective du 20/11/2026 se lisent avec la présente.

Le 8,9e-16 de ces trois passages est le quotient `abs(apres / avant - 1)` évalué en double : la division et la soustraction de 1 sont arrondies, et la valeur obtenue pour R12 θ⁺ H est exactement 4 `.Machine$double.eps` (8,8818e-16). L'**écart relatif exact** est |après − avant| / |avant| ; la différence après − avant est exacte en double, les deux valeurs étant dans un rapport compris entre 1/2 et 2 (lemme de Sterbenz). Il vaut au plus **8,5743e-16**, soit 8,6e-16, atteint en R12 θ⁺ H. Mesures de `docwriter` et d'`actuary` (20/11/2026, *rapportées*), remesurées par `architect` (20/11/2026, *vérifié* : valeurs lues par `git show 303d6e0:tests/reference/R1{1,2}.tsv` et `git show e6bbcad:…`, lignes `etapes/homogeneite/resultat/ecart_minimal/theta_80_*`, R 4.3.3) :

| Grandeur | Quotient arrondi `abs(apres / avant - 1)` | En `.Machine$double.eps` | Écart relatif exact `abs(apres - avant) / abs(avant)` |
|---|---|---|---|
| R11 θ⁺ H | 2,2204e-16 | 1 | 2,0367e-16 |
| R11 θ⁻ F | 4,4409e-16 | 2 | 4,8416e-16 |
| R12 θ⁺ F | 6,6613e-16 | 3 | 6,4306e-16 |
| R12 θ⁺ H | 8,8818e-16 | 4 | 8,5743e-16 |
| R12 θ⁻ F | 6,6613e-16 | 3 | 6,9002e-16 |
| R12 θ⁻ H | 4,4409e-16 | 2 | 3,4502e-16 |

R11 θ⁺ F et R11 θ⁻ H sont inchangés (écart nul par les deux méthodes). Les deux méthodes mesurent la même grandeur, l'écart relatif entre valeurs avant et après ; elles diffèrent par l'arrondi du quotient, au plus de l'ordre de `.Machine$double.eps` / 2 en valeur absolue (approximation numérique quantifiée ci-dessus). **8,9e-16 reste une borne supérieure vraie du maximum** de l'écart relatif exact sur les huit valeurs (8,5743e-16 ≤ 8,8818e-16). Ligne par ligne, le quotient arrondi n'est pas un majorant : R11 θ⁻ F (4,84e-16 contre 4,44e-16) et R12 θ⁻ F (6,90e-16 contre 6,66e-16) le dépassent ; seule la borne sur le maximum est affirmée par les passages visés.

**Effet sur les résultats : aucun.** La présente mention ne modifie aucun code, aucune référence ni aucune clé de `TOLERANCES` ; les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10, à plus de cinq ordres de grandeur au-dessus de l'écart mesuré.

Issues : #218. Décision du mainteneur M555 (c). Branche `claude/statuts-suffisance`, PR #328.

*Mention datée du 21 novembre 2026 (`architect`, sur `0a29756`) — règle d'une branche de θ_80 après #338 et #339 : limite +∞, non-convergence de la résolution.* Rédigée sur la branche `claude/ecart-minimal-suites` (B32, PR #347), en exécution de la décision du mainteneur du 20/11/2026 (**M564**, D5 (a)). **Statut : acceptée par le mainteneur le 21/11/2026 (M565)** (point P3 de la fiche de B32), avec l'ajout du point 4 ; la phrase finale du point 1, hors du brief initial, est acceptée. Mention **corrective** : rien de ce qui précède n'est réécrit ; l'annotation du 19/11/2026 (troisième), la mention d'acceptation M552 et les mentions du 20/11/2026 se lisent avec la présente, à compter des commits `1ef94e2` (#339) et `a5e77cc` (#338).

1. **Point (b) 4 de l'annotation du 19/11/2026 (troisième)**, qui énonce : « quand un pivot de la factorisation n'est pas fini ou pas strictement positif, quand λ_s(±∞) n'est pas fini, ou quand la postcondition n'est pas tenue ». Il faut lire, pour la limite : une limite λ_s(±∞) égale à +∞ **compte au-delà du seuil** λ_80 (1 + `TOLERANCE_ECART_MINIMAL`) ; la racine est alors résolue, la fonction résolue étant tronquée au plus grand double (`min(λ_s(u), .Machine$double.xmax) − λ_80`). Seuls une limite `NA`, `NaN` ou −∞ et un pivot non fini ou non positif (commun aux deux branches) mènent à `precision_insuffisante` par ce chemin. Les pivots sont contrôlés avant toute évaluation de λ_s (#338 ; `resoudre_branche_ecart_minimal()`, `R/validation.R`, *vérifié* par lecture à `0a29756` et par un appel direct de la fonction, R 4.3.3 : avec une λ_s de limite +∞, état `produite` ; avec une limite `NaN` ou −∞, ou des pivots refusés, état `precision_insuffisante`). En conséquence, dans la liste des voies restantes de la mention du 20/11/2026 (seconde), « la limite b²/d qui déborde » ne mène plus à `precision_insuffisante`.
2. **Point 2 de la mention du 20/11/2026**, qui relève l'angle mort : « si `maxiter` était atteint, `R_zeroin2` rend le dernier point sans garantie de largeur […] ; la postcondition ((b) 3) rattrape alors la valeur ». Il faut lire : `stats::uniroot` est appelée sous `check.conv = TRUE` ; la non-convergence en `maxiter` itérations (1 000) est **captée** et mène à `precision_insuffisante`, **sans signal** (M551 (3)), avant la postcondition ; toute autre erreur est relancée (#339 ; *vérifié* par un appel direct, R 4.3.3 : `maxiter = 2` sur une λ_s non linéaire donne `precision_insuffisante`, la même λ_s sous `maxiter` par défaut donne `produite`). La borne (4 |log θ| + 1) ε, vérifiée pour R 4.3.3, est inchangée.
3. **Condition de réexamen (f) de l'annotation troisième : non déclenchée.** Ni la tolérance de `uniroot` (`.Machine$double.eps`), ni la variable de résolution (u = log θ), ni `TOLERANCE_ECART_MINIMAL` (10⁻⁸) ne changent (condition (2)) ; aucun plan de référence n'a de segment à l'état `precision_insuffisante` (condition (3) ; *vérifié* à `0a29756` : seuls R11 et R12 portent `ecart_minimal`, et leurs lignes `etapes/homogeneite/resultat/ecart_minimal/etat_{superieur,inferieur}` valent `"produite"` pour les deux segments ; le mot n'y figure que dans le texte des statuts).
4. **Liste des voies restantes de la mention du 20/11/2026 (seconde)**, qui énonce : « Les voies restantes vers l'état `precision_insuffisante` sont : la racine très proche de 1 ; la racine non représentable ; la limite b²/d qui déborde ; les parts dénormalisées ». Outre la limite b²/d (point 1), il faut retirer **les parts dénormalisées** : une part d'exposition dénormalisée ne mène pas, par elle-même, à `precision_insuffisante`. La postcondition contrôle λ_s calculée sur la part arrondie, et elle tient (scénario de #338, E_X = 5e-307 : θ⁺ à l'état `produite`). La justesse de θ_80 par rapport aux parts exactes est en revanche dégradée sans que la postcondition la voie : écart mesuré jusqu'à 4,5e-9 vers une part de 2e-316, en strate unique, D = 1e9 ; pour des parts plus petites, le test global s'arrête avant θ_80 (#334). Avis d'`actuary-approfondi` à l'étape (2) de B32, appuyé sur une mesure (*rapporté* par la session ; réserves au corps de la PR #347, « Réserves du visa de #340 », C.3). Décision du mainteneur du 21/11/2026 (**M565**). La liste se lit donc : la racine très proche de 1 ; la racine non représentable ; un pivot non fini ou non positif, une limite `NA`, `NaN` ou −∞ (point 1) ; la non-convergence de la résolution (point 2).

**Effet sur les résultats : aucun** par la présente mention. Constat des commits `1ef94e2` (#339) et `a5e77cc` (#338) (*rapporté*, messages des commits, mesure sur l'hôte) : R1 à R17 identiques, aucune régénération ; seule `EMPREINTE_CODE` change. Les deux clés `homogeneite/resultat/ecart_minimal/theta_80_{superieur,inferieur}` restent en classe 1e-10. Le texte des statuts de θ_80 (R11, R12) change par #340 et #331, hors de l'objet de la présente mention (régénération sous visa, B32).

Issues : #218, #334, #338, #339, #340. Décisions du mainteneur M564 (D5 (a)), M565. Branche `claude/ecart-minimal-suites`, PR #347.

## Annotation du 23 novembre 2026 — seconde annotation du 10/11/2026, (d) 3 et 4 : garde du total des expositions à l'étape `exposition`, motif nouveau `exposition_hors_plage` (#353, M579)

Rédigée par `architect` (fiche de routine, brief borné de la session) sur la branche `claude/statuts-independance` (B35, PR #358), tête `1d8b48a`, avant l'étape (4) de la branche, qui l'implémente. Rien de ce qui précède n'est réécrit : la seconde annotation du 10/11/2026, (d) 3 et (d) 4, et l'annotation du 11/11/2026, (c) 2, se lisent avec la présente. Sources : spécification (0') d'`actuary-approfondi` versée en commentaire de #353 (https://github.com/Gerard-Garey/outil_tables/issues/353#issuecomment-7103024220, 23/11/2026) ; décision du mainteneur du 23/11/2026 (**M579**, P1 de la fiche de B35, option (a) ; *rapportée* par la session).

**Contexte.** Sous la recette agrégats, des expositions déclarées finies mais voisines du plus grand double (1e308) atteignent l'étape `homogeneite` par `construire_table()` : erreur de R « no positive probabilities » dans `rmultinom()` quand deux expositions d'une même cellule s'ajoutent, z = ∓7,98e152 et T = 6,37e305 à l'état « produite » quand elles s'ajoutent dans un même segment (corps de #353 ; reproductions *rapportées* à `1d8b48a` par la spécification, § 1). Chaque cellule pouvant rester finie, le débordement vient des sommes entre cellules ; une garde par cellule, sur le modèle de `evenements_hors_plage`, ne le voit pas. M397 a fixé, pour les événements, une garde du **total** à l'étape `exposition`, au motif que les sommes des étapes en aval portent sur des sous-ensembles des cellules ((d) 3 et (d) 4). Le plan de B35 proposait la même forme pour les expositions, sous une *hypothèse* d'arithmétique (« le total majore toute somme partielle », § 1.38 de la feuille de route à `73feb29`).

**Hypothèse infirmée en flottant** (*rapporté*, spécification, § 3 ; non remesuré par `architect`). Vraie en arithmétique exacte, elle ne l'est plus près de `.Machine$double.xmax` : `sum()` accumule en long double, `rowsum()` (`somme_par()`, `somme_par_cellule()`) et l'accumulation séquentielle en double. Sur 39 533 tirages adverses à total fini, 398 donnent une somme par groupe `rowsum()` infinie ; le sens inverse existe aussi. Une garde « total non fini » seule ne protège donc pas toutes les sommes en aval. **Marge** : refuser dès que le total dépasse `.Machine$double.xmax / 2`. Fondement : résultat exact (analyse d'erreur de la sommation récursive de termes positifs : toute somme partielle calculée reste finie si le total calculé est au plus `xmax / 2` et le nombre de termes inférieur à 2⁵¹, quel que soit l'ordre) ; constat de simulation concordant (32 889 cas à total au plus `xmax / 2`, aucune somme partielle non finie).

**Décision (M579, option (a)).**
1. **Lieu.** `exposition_cellules()` (`R/exposition.R`), juste après la garde du total des événements (`evenements_total <- denombrement_entier(...)`, l. 759 à `1d8b48a`, *vérifié* par `sed -n`) : pour chaque exposition déclarée, le total des sommes par cellule.
2. **Motif nouveau** `exposition_hors_plage`, à l'étape `exposition` ; condition `!(total <= LIMITE)` (le `NaN` et l'infini sont refusés), `LIMITE = .Machine$double.xmax / 2` ; détails `role`, `valeur`, `limite` ; texte selon la spécification, § 4, soumis à `tests/controles/messages_refus.R` et au catalogue des refus.
3. **Gardes défensives** (erreurs de programmation, inatteignables par `construire_table()` après (1)) : `calculer_homogeneite()` (exposition agrégée non finie ou somme hors de la plage), `replications_multinomiales()` (poids non finis, somme de groupe non finie), `portee()` (`NA` dans la variance).
4. **Place de la constante** (avis de forme d'`architect`) : `R/outils.R`, qui porte déjà les constantes de plateforme (`GENERATEUR`, `MOTIF_CODE_REFUS`) ; elle est lue par deux modules (`exposition`, `validation`), et `outils` n'appelle aucun module (graphe inchangé). Une définition locale à `R/exposition.R`, que `validation` pourrait lire selon `ORDRE_MODULES`, rangerait une constante de plateforme dans un module métier.

**Options écartées.**
- (a′) même refus au seul total non fini, sans marge : les 398 cas adverses montrent qu'une somme en aval peut encore déborder, et une erreur de programmation resterait atteignable par une entrée.
- (c) gardes d'erreur de programmation seules : l'erreur serait levée par une entrée de l'utilisateur (D4 du § 1.38).
- Réemploi de `denombrement_hors_plage` (avis d'`architect`) : ce code désigne la plage des entiers du moteur et range un dénombrement en `integer` ((d) 1 et 2) ; l'exposition est un réel, et sa limite est d'une autre nature.
- Garde par cellule seule, sur le modèle de `evenements_hors_plage` : ne voit pas le débordement des sommes entre cellules (constat (iv) du § 1.38).

**Conséquences.**
- **Changement de comportement** : une construction dont une seule cellule porte une exposition de 1e308, produite aujourd'hui (z = ∓3,496, p exacte 3,4e-4, *rapporté*), sera refusée (1e308 > `xmax / 2`) ; effet signalé au mainteneur et accepté par M579.
- **Références** : R1 à R17 identiques attendus, aucune exposition des plans n'approchant la limite (*hypothèse* de la spécification, à tenir par la batterie de reproductibilité au commit de l'étape (4)) ; aucune clé de `TOLERANCES` touchée.
- **Couverture** : la garde couvre les sommes d'expositions des étapes qui travaillent sur les cellules de la construction (pour `homogeneite` : `E_a`, `Es`, exposition de segment, poids d'un groupe de tirage). **Hors couverture** (constat par lecture, non mesuré) : produits E^c·μ (attendus de `validation` et de `positionnement`), E^c² dans `rapport_variance`, expositions des lignes exclues d'`importance_exclusions` : issue **#360** (M581), hors B35.
- Codes existants inchangés : `exposition/evenements_hors_plage`, `exposition/denombrement_hors_plage`, `importance_exclusions/evenements_retires_hors_plage`.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code. L'implémentation suit à l'étape (4) de B35 (`coder-approfondi`, `audit` léger, visa d'`actuary`), avec ses tests (spécification, § 6).

Issues : #353, #360. Décision du mainteneur M579 (23/11/2026) ; précédent M397. Branche `claude/statuts-independance`, PR #358.

## Annotation du 26 novembre 2026 — points 3.3 à 3.6, 7.1 et 9.3 : règle de comparaison absolue à une échelle déclarée (`ECHELLES_ABSOLUES`, classes `abs_1e-10` et `abs_1e-12`) ; trois clés de `coherence_regularite` reclassées de 1e-14 à 1e-10 ; règle (d) 4 de l'annotation du 12/11/2026 arrêtée : comparaison stricte sur la plateforme de référence seule, constat ailleurs (`CONSTATS_HORS_PLATEFORME`) (#243, M429, M604)

Rédigée par `architect-approfondi` sous le modèle Fable (D12 (b), M604 ; `docs/agents/routage.md`, § 4.1, sur accord du mainteneur ; une consultation Fable sur trois pour la branche), à l'étape (0″) de la branche `claude/lissage-consolidation` (B39, PR #384), tête `1597145`, **avant le code** (M231) : l'étape (1) de la branche (#243, `coder-approfondi`, harnais seul, aucune régénération) l'implémente et doit y être conforme. Annotation de **décision** ; le constat des objets effectivement déclarés et celui de la régénération (R) suivront à l'étape (10) (point (h)). Rien de ce qui précède n'est réécrit : les points 3.3 à 3.6, 7.1 et 9.3, l'annotation du 12/11/2026, (d) 4 et (d) 5, et la seconde annotation du 12/11/2026, (c), se lisent avec la présente.

**Examinée et amendée le 26/11/2026.** La présente annotation a été examinée par `actuary-approfondi` sous le modèle Fable (consultation 2/3 de B39, sur accord du mainteneur ; commentaire 7186513421 de la PR #384, sur le texte de `2480a55`), puis amendée selon les décisions du mainteneur du 26/11/2026 (M606) : onze chemins exacts par plan pour R16 et R17, vingt-six lignes et invariant de complétude ((f) 2, (g) 3, (i) 2) ; condition de cause du constat, qui précise la lettre de D11 en restreignant la relaxation ((f) 4, (g) 3, (i) 4) ; verrou étendu à `GITHUB_ACTIONS` ((g) 3) ; compléments de (f) 6, (c) 2 à (c) 4, (d) 1, (e) 2 et (h) 5. Les textes de remplacement sont repris mot pour mot de l'examen ; le reste est inchangé.

Sources : corps de #243 ; avis de forme d'`architect-approfondi` du 15/11/2026 (commentaire 6902775158 de #243 ; § 3.2, § 3.3, § 9.2 et § 9.3) ; remesure de l'étape (0′) par `actuary-approfondi` du 26/11/2026, sur le code de `148893c` (commentaire 7185041450 de la PR #384, § 1 et § 3), qui vaut avis d'`actuary` au sens des points 3.4 et 9.3 ; décisions du mainteneur M429 (12/11/2026) et M604 (26/11/2026 : D11 (a), adoption en bloc des recommandations des avis du 15/11/2026 — Q1 (a), Q2, Q3) ; décision du mainteneur du 26/11/2026 sur la lecture de la borne de D11 (P1 de la fiche de B39 ; *rapportée* par le brief de la session, à consigner par elle dans `docs/feuille-de-route.md`, § 4). Statut des chiffres : *rapporté* (repris de la remesure (0′) ou d'un avis, non remesuré par `architect`) ; *vérifié* (mesuré par `architect` le 26/11/2026 à `1597145`, commande citée) ; *recalculé* (arithmétique d'`architect` sur des chiffres rapportés ou vérifiés). Numéros de ligne relevés à `1597145` ; le nom de l'objet fait foi (M77, (b)). Les noms `CLASSES_ABSOLUES`, `CONSTATS_HORS_PLATEFORME` et `regime_comparaison()` sont indicatifs ; `ECHELLES_ABSOLUES` est fixé par le plan (`docs/feuille-de-route.md`, § 1.42) ; les rôles sont le contrat.

**(a) Motif.**
1. **La règle 3.3 est le modèle d'erreur d'un produit ou d'un quotient**, non celui d'une différence. Pour une différence de termes voisins, l'erreur absolue est bornée par l'échelle des opérandes, non par la valeur du résultat ; une grandeur nulle par construction n'en est que le cas limite, l'annulation complète (avis du 15/11/2026, § 2). Sous la règle 3.3, relative et à signe égal, ces grandeurs ne passent la comparaison qu'au bit près, quelle que soit leur classe : c'est la limite écrite de l'annotation du 12/11/2026, (d) 5, et le point laissé ouvert par la seconde annotation du 12/11/2026, (c), pour les chemins à 1e-14 de `coherence_regularite` (M429).
2. **« Nul par construction » dépend du plan, « différence » n'en dépend pas.** La ligne `smr`/`ecart` de `validation/resultat/statistiques/valeur` vaut −123,494 dans R8, −112,943 dans R9, 0 dans R10, 1,244 dans R15, −2,47e-7 dans R16 et −1,65e-9 dans R17 (*vérifié*, lecture des lignes `statistique`, `grandeur` et `valeur` de `tests/reference/R{8,9,10,15,16,17}.tsv`). Une déclaration « nulle » serait conditionnée à la méthode, ce qu'écartent le point 3.4 et l'ADR 0017, point 8.4 (b) ; une déclaration « différence, jugée à l'échelle de ses opérandes » se fait **par chemin**, comme `TOLERANCES` (Q2, D11).
3. **Portée** (Q1 (a), D11) : le texte de #243 et son extension M429, soit six chemins sous la règle absolue (b) et trois clés reclassées en relatif (d). Les résidus de la validation (`residu_reponse`, `residu_pearson`, `residu_deviance`), de la même famille, sont **hors de la présente décision** : option Q1 (b), issue #385, hors périmètre de B39 (décision du mainteneur du 26/11/2026 ; point (i)).

**(b) Règle absolue à une échelle déclarée (points 3.3 et 3.4).** Lieu : le harnais seul, `tests/reference/outils_reference.R` ; aucun fichier de `R/` ni de `tests/reference/*.tsv` n'est modifié. `tests/reference/comparer_references.R` et `tests/reference/produire_references.R` héritent de la règle, puisqu'ils appellent `comparer_references()`.
1. **Classes absolues.** Une constante nouvelle, `CLASSES_ABSOLUES <- c("abs_1e-10" = 1e-10, "abs_1e-12" = 1e-12)`, **distincte de `CLASSES_TOLERANCE`** : `nom_classe()` (`tests/reference/outils_reference.R:392`) retrouve une classe relative par sa valeur, et 1e-10 comme 1e-12 sont déjà les valeurs de deux classes relatives ; les verser dans le même vecteur rendrait ce nom ambigu. `CLASSES_TOLERANCE` (cinq classes, l. 98) et l'invariant d'appartenance de `TOLERANCES` sont inchangés.
2. **Déclaration.** Une table `ECHELLES_ABSOLUES`, `data.frame` placé à côté de `TOLERANCES`, de cinq colonnes (`cle`, `selection`, `echelle` et `classe` de type `character`, `facteur` de type `double`) et de **six lignes** :

| `cle` | `selection` | `echelle` | `facteur` | `classe` |
|---|---|---|---|---|
| `lissage/resultat/segments/residu_conservation_0` | `NA` | `evenements` | 1 | `abs_1e-10` |
| `lissage/resultat/segments/residu_conservation_1` | `NA` | `evenements` | 120 | `abs_1e-10` |
| `validation/resultat/statistiques/valeur` | `statistique=smr;grandeur=ecart` | `statistique=smr;grandeur=observes` | 1 | `abs_1e-10` |
| `coherence_regularite/resultat/ages/delta1` | `NA` | `qx` | 2 | `abs_1e-12` |
| `coherence_regularite/resultat/ages/delta2` | `NA` | `qx` | 4 | `abs_1e-12` |
| `coherence_regularite/resultat/ordre_segments/ecart` | `NA` | `g_superieure` | 2 | `abs_1e-12` |

   - `cle` : clé qualifiée par l'étape ; elle couvre un chemin si elle en est un suffixe, segment par segment (résolution de `cles_de()`, l. 1088).
   - `selection` vaut `NA` : tous les éléments du vecteur sont couverts ; `echelle` est alors le nom d'une **colonne sœur** (même table, même nombre de lignes), et S_i est la valeur de cette colonne à la ligne i.
   - `selection` ne vaut pas `NA` : une ou plusieurs égalités `colonne=valeur` séparées par `;`, sur des colonnes sœurs de type `character`, comparées en chaînes exactes ; elle désigne **un élément et un seul** du vecteur. `echelle` s'écrit alors dans la même grammaire et désigne un élément et un seul **du même vecteur**, dont la valeur est l'échelle scalaire S. (La remesure (0′) écrit `statistique == "smr"`, `grandeur == "ecart"` : même contenu.)
   - Les deux colonnes sont découpées par `strsplit()`, jamais évaluées (`eval()`, `parse()` exclus, comme au point 2.4) ; aucune expression R, aucun chemin composé.
3. **Règle**, élément par élément, a côté référence et b côté obtenu, pour un élément couvert par une déclaration de classe τ :
   - identique au sens d'`identiques_elements()` (l. 1108) : « identique » ;
   - sinon, a et b finis et |a − b| ≤ τ · `facteur` · S_i : « sous tolérance », **quels que soient les signes et la présence d'un zéro** ;
   - sinon : « écart ».

   S_i est **lue du côté de la référence**, qui fait foi (l'échelle n'a pas à être identique des deux côtés : `ages/qx` est elle-même une recopie comparée par sa propre clé). La position des valeurs non finies reste un écart structurel (point 3.1). Les éléments **non couverts** du même vecteur (les 61 autres lignes de `statistiques/valeur` dans R16, *vérifié*, `@lignes` = 62) et tous les autres chemins gardent la règle 3.3 sous la classe de leur clé. La classe relative d'une clé déclarée (`optimisation` pour les deux résidus, 1e-14 pour les trois différences, 1e-12 pour `statistiques/valeur` ; *vérifié*, mesure de (d) 2) reste dans `TOLERANCES` pour la complétude du point 3.4 et pour les éléments non couverts ; elle n'est **jamais un repli** pour un élément couvert. Le verdict d'un vecteur est le plus défavorable de ceux de ses éléments.
4. **Invariants de la déclaration**, contrôlés par la batterie indépendamment de toute donnée :
   - (i) toute `cle` est un nom de `TOLERANCES` ;
   - (ii) toute `classe` est un nom de `CLASSES_ABSOLUES` ;
   - (iii) tout `facteur` est fini et strictement positif ;
   - (iv) aucun couple (`cle`, `selection`) n'est répété, et les colonnes `selection` et `echelle` respectent la grammaire du 2 ;
   - (v) chaque ligne couvre au moins un chemin d'au moins un fichier de `tests/reference/` (aucune déclaration morte) ;
   - (vi) l'ensemble des clés déclarées (six lignes) et le nombre de classes absolues (deux) sont fixés par un test : une ligne ou une classe ajoutée ou retirée sans annotation fait échouer la batterie (précédent : seconde annotation du 08/11/2026, (b)).
5. **Invariants de l'échelle**, contrôlés à chaque comparaison **du côté de la référence** — ce sont des propriétés du fichier commité, donc les mêmes sur toute plateforme :
   - (vii) la colonne sœur existe, de type `double` ou `integer` (`lissage/resultat/segments/evenements` est `integer` dans R15 à R17, *vérifié*), de même longueur que le vecteur couvert ;
   - (viii) S_i est finie et strictement positive pour tout élément couvert dont la valeur de référence est finie ;
   - (ix) une sélection désigne exactement un élément, et son échelle exactement un autre élément du même vecteur ;
   - (x) pour tout plan dont la référence porte `…/segments/residu_conservation_1`, la borne supérieure de `etapes/lissage/parametres/plage_ages` est au plus 120 (le facteur 120 n'est une borne que sous cette condition ; ajout de la remesure (0′)).

   Une violation de (vii) à (x) donne au vecteur le verdict « déclaration d'échelle invalide », qui met le plan en échec avec la raison imprimée : **jamais un repli silencieux** sur la règle relative, jamais un élément ignoré. État à `1597145` (*vérifié*, lecture des fichiers) : `evenements` = 1 667 et 2 541 dans R15, R16 et R17 ; ligne `smr`/`observes` = 4 208 (R8, R10, R15, R16, R17) et 4 149 (R9), une seule ligne `smr`/`ecart` et une seule ligne `smr`/`observes` dans chacun des six plans ; `ages/qx` : 284 éléments finis, aucun ≤ 0 ; `ordre_segments/g_superieure` : 142 éléments finis, aucun ≤ 0 ; `plage_ages` = 20 à 90 dans R15, R16 et R17. Plans couverts (*vérifié*, `grep -l` sur `tests/reference/*.tsv`) : les deux résidus, R15 à R17 ; `statistiques/valeur`, R8, R9, R10, R15, R16, R17 ; les trois chemins de `coherence_regularite`, R15 seul.

**(c) Facteurs, classes et marges.**
1. **Facteurs** (*rapporté*, remesure (0′), § 1 : « somme des valeurs absolues des coefficients de la différence »). Quand l'échelle est un opérande : `delta1` = g_(x+1) − g_x, facteur 2 ; `delta2` = g_(x+2) − 2 g_(x+1) + g_x, facteur 4 ; `ordre_segments/ecart`, différence de deux taux, facteur 2. Quand l'échelle est déjà le total des opérandes : `residu_conservation_0` (somme des w (g − q̂) sous (a), des (m̂ − D) sous (b) ; `R/lissage.R:403` et `:536`, *vérifié* par `grep`) rapporté à Σ D du segment, facteur 1 ; ligne `smr`/`ecart` (O − A, `R/validation.R:1269`) rapportée à O, facteur 1 ; `residu_conservation_1` (moment d'ordre 1, poids x), facteur 120, par Σ x D ≤ 120 Σ D pour des âges au plus égaux à 120 (invariant (x)). Lecture d'`architect` (`R/validation.R:3095-3096` et `:3178`) : l'échelle de `delta1` et de `delta2` est le `qx` de la ligne, g_x, le plus petit des opérandes quand la table croît ; `facteur` · S sous-estime donc un peu la somme des opérandes, ce que la marge absorbe (*non mesuré* séparément).
2. **Mesure** (*rapportée*, remesure (0′), § 1) : lignes de l'entrée permutées, graines 22028701 à 22028703, hors dépôt, comparées à l'objet nominal ; maximum sur les trois graines. **Constat de simulation** : la permutation tient lieu de changement de plateforme, elle n'en est pas un ; elle est sans effet sur R17 (entrée d'agrégats). La dernière colonne est τ · `facteur` / (|Δ| / S) sur les vingt-trois permutations (*rapportée*, (c) 4 ; elle remplace la marge *recalculée* sur trois permutations).

| Clé | Échelle S | \|Δ\| / S maximal | 20 permutations de plus ((c) 4) | Classe | Marge |
|---|---|---|---|---|---|
| `…/segments/residu_conservation_0` | `segments/evenements` | R15 3,0e-18 ; R16 1,25e-12 | R16 1,55e-12 | `abs_1e-10` | 64 |
| `…/segments/residu_conservation_1` | `segments/evenements` | R15 2,0e-16 ; R16 7,23e-11 | R16 9,67e-11 | `abs_1e-10` | 124 |
| ligne `smr`/`ecart` | ligne `smr`/`observes` | R15 6,05e-15 ; R16 6,57e-13 ; R9 2,2e-16 ; R8, R10, R17 : 0 | R15 1,84e-14 ; R16 7,59e-13 | `abs_1e-10` | 132 |
| `…/ages/delta1` | `ages/qx` | R15 2,86e-14 | R15 6,15e-14 | `abs_1e-12` | 33 |
| `…/ages/delta2` | `ages/qx` | R15 4,40e-15 | R15 6,69e-15 | `abs_1e-12` | 598 |
| `…/ordre_segments/ecart` | `ordre_segments/g_superieure` | R15 4,70e-14 | R15 8,21e-14 | `abs_1e-12` | 24 |

3. **Classes.** Règle de la troisième annotation du 11/11/2026, (b) : la plus petite classe décimale au moins égale à dix fois l'écart maximal mesuré, ici rapporté à `facteur` · S. Une classe par famille, fixée par son cas le plus défavorable : `abs_1e-10` par `residu_conservation_0` (10 × 1,55e-12 = 1,55e-11) ; `abs_1e-12` par `ordre_segments/ecart` (10 × 8,21e-14 / 2 = 4,1e-13). Pris isolément, `residu_conservation_1`, la ligne `smr`/`ecart` et `delta2` admettraient une classe dix fois plus petite ; ils reçoivent celle de leur famille pour ne pas multiplier les classes (deux classes, remesure (0′)). Statut des deux valeurs de τ : **constat de mesure** sur vingt-trois permutations, non borne démontrée.
4. **Marges confirmées par `actuary-approfondi`** (26/11/2026). Le « de 70 à 900 » de la remesure (0′) omettait `ordre_segments/ecart` : 70 et 909 sont les marges de `delta1` et `delta2` ; le recalcul sur les objets de la remesure donne 42,6 pour `ordre_segments/ecart`. Vingt permutations supplémentaires de R15 et de R16 (graines 22028711 à 22028730, hors dépôt, code de `148893c`, hors plateforme de référence ; **constat de simulation**) portent les maxima à 1,55e-12 (`residu_conservation_0`), 9,67e-11 (`residu_conservation_1`), 7,59e-13 (ligne `smr`/`ecart`), 6,15e-14 (`delta1`), 6,69e-15 (`delta2`) et 8,21e-14 (`ordre_segments/ecart`) ; marges sur les vingt-trois permutations : 64, 124, 132, 33, 598 et 24. Les deux classes tiennent (10 × 1,55e-12 = 1,55e-11 ≤ 1e-10 ; 10 × 8,21e-14 / 2 = 4,1e-13 ≤ 1e-12). La marge la plus mince est celle de `ordre_segments/ecart` ; le bruit de q sous (a), 2,15e-13 en relatif, la ramènerait à 4,7 dans le pire cas d'erreurs opposées sur les deux opérandes (*calcul*, non mesure) : la condition de réexamen du 5 s'y applique.
5. **Condition de réexamen** : une mesure (sur la plateforme de référence, sur une autre, ou sous permutation après la régénération (R)) qui porte un écart au-delà du dixième de τ · `facteur` · S sur un élément déclaré — une marge inférieure à 10 — rouvre la classe par annotation (point 9.3), jamais par un ajustement au commit.

**(d) Reclassement relatif de trois clés (points 3.4 et 9.3 ; M429).**
1. `coherence_regularite/resultat/regularite/regularite`, `…/r_estime` et `…/regularite_r` passent de **1e-14 à 1e-10** dans `TOLERANCES` (l. 388 à 390). Ce sont des agrégats (sommes de carrés de différences), non des différences élément par élément : ils restent sous la règle relative 3.3 et ne relèvent pas de la règle absolue. Mesure (*rapportée*, remesure (0′), § 1, même protocole qu'en (c) 2) : écarts relatifs 2,0e-13, 2,95e-13 et 2,87e-13 ; la classe 1e-12 ne couvrirait que 3,4 fois le plus grand, la règle « dix fois » donne 1e-10 (marge *recalculée* : 339) ; sur vingt permutations supplémentaires, 6,68e-13, 8,68e-13 et 9,65e-13 : la classe 1e-12 ne couvrirait que 1,04 fois le plus grand, marge de 104 à 1e-10.
2. **Décompte attendu de `TOLERANCES`** après l'étape (1) : 196 clés, inchangé ; exacte 63 ; 1e-14 **39** (42 à `1597145`) ; 1e-12 75 ; 1e-10 **8** (5) ; `optimisation` 11. Aucune clé ajoutée ni retirée, aucun autre reclassement. État de départ *vérifié* (R 4.3.3 : `parse()` de `tests/reference/outils_reference.R`, évaluation des seules affectations de `CLASSES_TOLERANCE` et `TOLERANCES`, classe lue par `match()` ; 196 clés, aucun doublon).

**(e) Élargissement du critère (point 9.3).** La règle (b) et le reclassement (d) rendent le critère plus permissif pour les seuls éléments ci-dessous ; l'avis d'`actuary` exigé par le point 9.3 est la remesure (0′), § 1, et la décision est D11 (Q1 (a), Q2). Bandes *recalculées* à partir des valeurs des fichiers commités (*vérifiées*) :

| Élément | Plans | Avant | Après |
|---|---|---|---|
| ligne `smr`/`ecart` | R8 ; R9 | 1e-12 en relatif, soit 1,2e-10 ; 1,1e-10 en absolu | 4,2e-7 ; 4,1e-7 en absolu (1e-10 × O) |
| | R10 | exacte de fait (0 dans la référence : tout non nul est un écart) | 4,2e-7 |
| | R15 ; R16 ; R17 | 1,2e-12 ; 2,5e-19 ; 1,7e-21, à signe égal | 4,2e-7 |
| `residu_conservation_0` | R15 à R17 | 1e-3 en relatif, à signe égal | 1,7e-7 (F) ; 2,5e-7 (H) |
| `residu_conservation_1` | R15 à R17 | 1e-3 en relatif, à signe égal | 2,0e-5 (F) ; 3,0e-5 (H) |
| `delta1` ; `delta2` ; `ordre_segments/ecart` | R15 | 1e-14 en relatif | 2e-12 ; 4e-12 ; 2e-12 fois l'échelle |
| `regularite`, `r_estime`, `regularite_r` | R15 | 1e-14 en relatif | 1e-10 en relatif |

1. **Portée devant le plus petit changement significatif** : un décès de plus déplace O − A et Σ D d'une unité ; la bande de la ligne `smr`/`ecart` est plus de six ordres de grandeur en dessous. L'élargissement de R8 à R10, où cette ligne n'est pas nulle par construction, est la conséquence assumée de la déclaration par chemin (Q2).
2. **Conséquence à connaître** : sous Whittaker-Henderson (b), le résidu commité est déjà de l'ordre de la bande. Dans R16, `residu_conservation_0` du segment H vaut 0,98 τ S (2,49e-7 pour 2 541 décès), la ligne `smr`/`ecart` 0,59 τ S, `residu_conservation_1` du segment H 0,26 τ · 120 · S (*recalculé* sur `tests/reference/R16.tsv`). Pour ces éléments, la comparaison ne juge plus que l'ordre de grandeur du résidu de convergence ; elle ne prouve pas la nullité. Elle borne en revanche le résidu obtenu : |b| ≤ |a| + τ · `facteur` · S, soit au plus 1,98e-10 Σ D pour `residu_conservation_0` du segment H de R16, cinquante fois sous la borne de A1. Ce que la bande ne voit plus est un déplacement du résidu en deçà de 2,5e-7 décès sur 2 541, sans portée (un décès est six ordres de grandeur au-dessus) ; un changement du régime de convergence se lit ailleurs, sur `segments/iterations` (`integer`, exact sur toute plateforme ; identique sous vingt permutations de R16, *vérifié* par `actuary-approfondi`, 26/11/2026) et sur les chemins de classe `optimisation`. La promesse de reproductibilité (`CLAUDE.md` : résultats identiques au bit près sur une même machine) n'est pas touchée : « identique » précède toute règle ((e) 3). Ni facteur, ni classe, ni échelle ne sont à changer : `abs_1e-11` ne laisserait qu'une marge de 6,4 sur le bruit mesuré ; une échelle tirée du seuil de convergence dépendrait de la méthode (Q2). La propriété elle-même reste portée par les tests unitaires (|résidu| ≤ 1e-8 Σ D, critère A1 de #225 ; *rapporté*, corps de #243), borne cent fois plus lâche que la bande de `residu_conservation_0` : la comparaison reste le contrôle le plus serré. Aucun témoin de nullité n'entre dans la comparaison (avis du 15/11/2026, § 3.5) : c'est ce qui permet une déclaration indépendante du plan.
3. **Sur la plateforme de référence, aucun verdict ne change** (*hypothèse* à tenir par la batterie au commit de l'étape (1)) : toutes les grandeurs de R1 à R17 y sont identiques au bit près, et « identique » précède toute règle.

**(f) Règle (d) 4 arrêtée : comparaison stricte sur la plateforme de référence seule, constat ailleurs (Q3, D11).** Des trois options que l'annotation du 12/11/2026, (d) 4, soumettait au mainteneur, D11 retient la première ; « retrait de la validation `lissee` de R16 » et « retour sur (δ) » sont écartées. La règle (δ) de M416 est **inchangée sur la plateforme de référence** : les chemins de la validation y gardent 1e-12 ou leur classe exacte.
1. **Deux lectures de « ces seuls chemins ».**
   - *Lecture étroite, à la lettre* : `qx_table` et la statistique `smr` de R16 et R17 (annotation du 12/11/2026, (d) 4), plus les chemins exacts de R15 (seconde annotation du 12/11/2026, (c)).
   - *Lecture par l'objet de la règle* : tout ce que (δ) laisse à 1e-12 ou en classe exacte alors qu'il hérite du bruit de λ̂, soit la validation de la table lissée des plans sous (b).

   **La seconde est retenue.** (i) La lettre de (d) 4 est une *hypothèse non mesurée*, qui cite les premiers chemins à céder, non un inventaire ; le sujet de la règle est donné par (d) 1 : « les chemins de la validation sont […], de fait, des références au bit près ». (ii) La mesure contredit la lecture étroite (*rapporté*, remesure (0′), § 1, Q3) : sous permutation, après la règle (b) et le reclassement (d), R16 reste en écart sur **onze** chemins de `validation/` — `parametres/ddl_effectifs/{ddl_effectifs, ddl_effectifs_retenus}`, `resultat/cellules/{attendus, qx_table, taux_table, residu_reponse, residu_pearson, residu_deviance}`, `resultat/sous_groupes/{attendus, smr}`, `resultat/statistiques/valeur` —, de 3,9e-8 à 1,2e-5 en relatif. (iii) Sous la lecture étroite, l'option retenue par D11 serait sans effet : neuf de ces chemins renverraient à la règle ordinaire (point 9.3), c'est-à-dire à un soupçon de régression qu'aucune régénération ne peut lever hors de la CI.
2. **Portée : par plan, déclarée.** Une table `CONSTATS_HORS_PLATEFORME`, à côté d'`ECHELLES_ABSOLUES`, de deux colonnes `character` et de **vingt-six lignes** ; `chemin` est un chemin complet de l'objet aplati, exact (aucun préfixe) :

| `plan` | `chemin` |
|---|---|
| R15 | `etapes/coherence_regularite/resultat/ages/qx` |
| R15 | `etapes/coherence_regularite/resultat/ordre_segments/g_superieure` |
| R15 | `etapes/coherence_regularite/resultat/ordre_segments/g_inferieure` |
| R15 | `etapes/validation/resultat/cellules/qx_table` |
| R16 | `etapes/validation/parametres/ddl_effectifs/ddl_effectifs` |
| R16 | `etapes/validation/parametres/ddl_effectifs/ddl_effectifs_retenus` |
| R16 | `etapes/validation/resultat/cellules/qx_table` |
| R16 | `etapes/validation/resultat/cellules/taux_table` |
| R16 | `etapes/validation/resultat/cellules/attendus` |
| R16 | `etapes/validation/resultat/cellules/residu_reponse` |
| R16 | `etapes/validation/resultat/cellules/residu_pearson` |
| R16 | `etapes/validation/resultat/cellules/residu_deviance` |
| R16 | `etapes/validation/resultat/statistiques/valeur` |
| R16 | `etapes/validation/resultat/sous_groupes/attendus` |
| R16 | `etapes/validation/resultat/sous_groupes/smr` |
| R17 | `etapes/validation/parametres/ddl_effectifs/ddl_effectifs` |
| R17 | `etapes/validation/parametres/ddl_effectifs/ddl_effectifs_retenus` |
| R17 | `etapes/validation/resultat/cellules/qx_table` |
| R17 | `etapes/validation/resultat/cellules/taux_table` |
| R17 | `etapes/validation/resultat/cellules/attendus` |
| R17 | `etapes/validation/resultat/cellules/residu_reponse` |
| R17 | `etapes/validation/resultat/cellules/residu_pearson` |
| R17 | `etapes/validation/resultat/cellules/residu_deviance` |
| R17 | `etapes/validation/resultat/statistiques/valeur` |
| R17 | `etapes/validation/resultat/sous_groupes/attendus` |
| R17 | `etapes/validation/resultat/sous_groupes/smr` |

   - **Par plan, non par chemin seul.** Ces chemins sont communs aux quatre relations de la validation : `validation/resultat/cellules/qx_table` figure aussi dans R8, R9 et R10 (*vérifié*, `grep -l`), où il recopie une table de référence, sans lissage. Une déclaration par chemin relâcherait ces plans sans besoin établi. Ce qui est déclaré ici n'est pas une tolérance, propriété de la grandeur, mais une propriété du **fichier de référence** d'un plan — sa validation hérite du bruit de λ̂ ((d) 1 de l'annotation du 12/11/2026) : elle se déclare par plan, comme `SANS_REFERENCE` et `tables_reference` (annotation du 07/11/2026). Le point 3.4 (clés par chemin) n'est pas touché.
   - **Onze chemins énumérés pour R16 et R17, non le sous-arbre.** Les onze chemins que la permutation fait bouger dans R16 sont aussi, par la structure, tous les `double` de `etapes/validation/` qui portent une valeur finie et se calculent à partir de la table lissée, dans R16 comme dans R17 (*vérifié* par `actuary-approfondi` le 26/11/2026 sur les objets nominaux de la remesure (0′)) : des 34 chemins `double`, douze sont entièrement non finis (les quatre `cellules/fluctuation_*`, `sous_groupes/borne_{inf,sup}_exacte`, les six `sous_groupes/p_*` ; leur position relève de la structure, point 3.1) ; onze ne dépendent pas de la table lissée (les six échos du plan sous `parametres/`, `diagnostics/exposition_hors_plage`, `resultat/cellules/{exposition_centrale, taux_brut, probabilite_brute}`, `resultat/monte_carlo/replications`) ; restent les onze. La mesure confirme la liste sur R16 ; la structure l'établit pour R17, que la permutation ne peut pas mesurer ((c) 2). Un préfixe de sous-arbre relâcherait en plus quatre grandeurs sans lien avec λ̂, sans besoin établi, et d'avance toute grandeur nouvelle : l'énumération garde le défaut strict.
   - **Quatre chemins énumérés pour R15, non le sous-arbre.** Sous (a), rien n'est itéré : l'écart mesuré sous permutation est d'ordre arithmétique (1,19e-13 sur les quatre recopies de q en classe exacte ; *rapporté*). La classe exacte d'une recopie est juste sur la plateforme de référence ; la reclasser en relatif relâcherait R8 à R10 par le même chemin. Les trois résidus de la validation de R15, qui dépassent aussi leur classe sous permutation (jusqu'à 6,5e-12 ; *rapporté*), ont une règle propre à recevoir, celle de #385 : ils ne sont **pas** déclarés ici (point (i)).
   - **Invariants**, contrôlés par la batterie : tout `plan` est un identifiant de `plans_reference()` ; tout `chemin` est un chemin `double` du fichier de son plan ; **complétude pour R16 et R17** : tout chemin `double` de `etapes/validation/` du fichier qui porte au moins une valeur finie est soit déclaré, soit l'un des onze chemins indépendants de la table lissée, nommés dans une constante voisine (nom indicatif `VALIDATION_HORS_TABLE_LISSEE`) ; un `double` nouveau, ou un chemin aujourd'hui entièrement non fini qui recevrait une valeur, fait échouer la batterie tant qu'il n'est pas classé par annotation ; l'ensemble des plans déclarés (R15, R16, R17) et le nombre de lignes (vingt-six) sont fixés par un test. Toute modification de la table est une modification du critère : annotation datée, avec l'avis d'`actuary` (point 9.3).
3. **Détection de la plateforme.** Fonction pure `regime_comparaison(plateforme, entete)`, où `plateforme` est `identifiant_plateforme(RACINE)` (l. 1248), relevé une fois par la batterie, et `entete` celui du fichier lu. Le **régime de constat** s'applique à un plan si et seulement si les trois conditions sont réunies ; sinon le régime est **strict** :
   - (i) `plateforme$defauts` n'est pas vide : la plateforme d'exécution n'est pas la plateforme de référence au sens de l'ADR 0008, point 5 — le prédicat même que l'étape « Plateforme (mode strict) » du job « Tests (R 4.3.3) » impose avant les batteries (`.github/workflows/ci.yml:123-124`, avant `:130-132`, *vérifié*) ;
   - (ii) l'en-tête porte au moins une ligne `plateforme :` ;
   - (iii) ces lignes diffèrent de `plateforme$controle` (`identical()`, extraction de `produire_references.R:168`, celle de `controle_bascule()`).

   Toute indétermination vaut régime strict. La relaxation demande donc **deux preuves indépendantes** que l'exécution est ailleurs : la plateforme ne se déclare pas de référence, et le fichier nomme une autre plateforme.
   - *L'égalité des en-têtes seule est écartée* : après un changement d'empreinte de l'image sans bascule, ou une dérive de format des lignes d'identifiant, elle mettrait la CI en régime de constat — une relaxation silencieuse sur la plateforme de référence, la seule faute que cette règle ne doit pas permettre. Elle n'a du reste jamais été exercée sur la CI hors de témoins synthétiques (`controle_bascule()`, `tests/test_reproductibilite.R:2201`).
   - *La conformité seule est écartée* : elle ne lirait pas le fichier, et relâcherait un fichier sans en-tête de plateforme.
   - *Un interrupteur déclaré* (option ou variable d'environnement) *est écarté* : le régime se constate, il ne se configure pas.
   - Cas mixte (plateforme conforme, en-tête différent : bascule en cours, point 5.2) : régime strict, mention imprimée, **aucun échec nouveau** — les verdicts de la CI restent ceux d'aujourd'hui.

   Mesures (*vérifiées*, 26/11/2026). Poste de session (cloud), R 4.3.3, BLAS et LAPACK 3.12.0, `TABLEXP_IMAGE` non définie : deux défauts (« La_version() : 3.12.0 au lieu de 3.10.0 », image non définie), `controle` différent des neuf lignes `plateforme :` de R1, R15, R16 et R17 : le régime y serait « constat ». Les neuf lignes `plateforme :` sont identiques dans les dix-sept fichiers (`md5sum` des lignes) et leur image est celle de `TABLEXP_IMAGE` (`.github/workflows/ci.yml:90`). Un relevé fictif portant les valeurs de l'en-tête donne zéro défaut et des lignes `lignes_identifiant()` identiques à l'en-tête de R16 : l'aller-retour de format tient. **L'égalité réelle sur la CI reste une *hypothèse*** ; la règle n'en dépend pas, par (i).
4. **Verdict.** En régime de constat, un vecteur `double` dont le chemin est couvert par une ligne de son plan et dont le verdict, après les règles 3.3 et (b), serait « écart » par des paires de valeurs finies, reçoit le verdict **« constat hors plateforme de référence »** si, dans la même comparaison, au moins un vecteur `double` de `etapes/lissage/resultat/` n'est pas « identique » (**condition de cause** : ce que (f) 2 déclare est l'héritage du bruit du lissage ; quand le lissage du plan est reproduit au bit près, la validation n'hérite de rien, et l'écart relève de la règle ordinaire, comme dans R8 à R10). Ce verdict :
   - ne s'applique **jamais** à un écart structurel (chemin manquant ou en trop, type, longueur, position des valeurs non finies ou manquantes ; point 3.1), à une entrée différente (point 3.2), à un `double` sans tolérance déclarée, à une déclaration d'échelle invalide, ni à un chemin d'un autre type que `double` — entiers, chaînes, donc **tout texte de verdict ou de statut**, restent exacts partout ;
   - ne remplace jamais « identique » ni « sous tolérance » : il requalifie un écart, en dernier ;
   - est **compté à part** : la ligne de bilan du point 3.5 (a) gagne « n constat(s) hors plateforme de référence », distinct des grandeurs sous tolérance et des grandeurs en écart ; chaque constat est imprimé en (c) avec son écart relatif maximal, avant et après ; le plan n'est pas en échec par lui ;
   - **n'est pas borné** : hors de la plateforme de référence, la batterie ne juge pas ces chemins, elle les relève. Une borne relative serait fausse pour les résidus O − A (écart relatif sans majorant, changement de signe) tant qu'ils n'ont pas leur échelle (#385) ; une borne partielle créerait un troisième régime. La batterie l'écrit en clair : un plan qui porte des constats est imprimé « non jugé hors plateforme de référence sur n chemin(s) : le critère de non-régression est celui de la CI ».
5. **Où le régime s'applique.** `comparer_references()` reçoit deux arguments nouveaux, `echelles = ECHELLES_ABSOLUES` et `constats = character(0)` : **strict par défaut**. Seule la batterie calcule le régime, une fois par plan, d'après l'en-tête du fichier commité, et passe les chemins du plan à ses deux comparaisons de l'objet recalculé à ce fichier : la comparaison ordinaire (`comparer_au_fichier()`, `tests/test_reproductibilite.R:1361`) et, sous transition (point 9.5), celle de la référence alignée (`seul_ecart()`, l. 688, qui reçoit le même argument facultatif, vide par défaut). Tout autre appel de `comparer_references()` et de `seul_ecart()` — témoins, contrôle de permutation — reste strict. `produire_references.R` (tous modes, `releve` compris) et `comparer_references.R` ne passent jamais `constats` : le workflow de régénération et le tableau avant / après sont toujours stricts. Le contrôle de permutation ((d) 3 de l'annotation du 12/11/2026) n'est pas étendu.
6. **Point 7.1 amendé.** « La batterie, elle, ne lit pas l'en-tête » se lit désormais : la batterie lit les seules lignes `plateforme :` de l'en-tête, pour choisir le régime ; elles restent hors comparaison. Elles ne peuvent jamais faire échouer un plan, et ne peuvent en relâcher la comparaison que hors de la plateforme de référence (condition (i) de (f) 3) : sur elle, l'en-tête reste sans effet sur aucun verdict. Les lignes `plateforme consignée :` (processeur, glibc, système) et `fiche$…` ne sont pas lues.
7. **Ce que la règle ne dit plus.** « La décision revient au mainteneur, entre trois options » ((d) 4) et « leur sort hors plateforme de référence n'est pas tranché ici » (seconde annotation du 12/11/2026, (c)) sont dépassés : les chemins à 1e-14 de `coherence_regularite` sont réglés par (b) et (d), les recopies exactes de R15 et la validation de R16 et R17 par le présent point. Reste vrai : **un écart hors de ces déclarations relève de la règle ordinaire** (point 9.3), sur toute plateforme.

**(g) Impression et témoins (points 3.5 et 3.6) ; critères d'acceptation de l'étape (1).**
1. **Impression.** Point 3.5 (b) : aux cinq lignes des classes relatives s'ajoute **une ligne par classe absolue**, toujours imprimée, même nulle : le maximum de |a − b| / (`facteur` · S) sur les éléments couverts. Point 3.5 (c) : une grandeur jugée par la règle absolue l'indique, avec S, `facteur` et sa classe. Point 3.5 (a) : compteurs « constat hors plateforme de référence » et « déclaration d'échelle invalide » ; une ligne donne le régime du plan. Le témoin d'impression fixe cinq classes relatives et deux absolues.
2. **Témoins de la règle absolue**, sur des copies temporaires, chacun devant échouer pour passer sauf ceux qui attendent « sous tolérance » : élément déclaré altéré de 0,9 τ · `facteur` · S : « sous tolérance » ; de 1,1 τ · `facteur` · S : « écart » ; changement de signe, et zéro contre non nul, sous la borne : « sous tolérance » ; autre ligne du même vecteur (`smr`/`smr`) altérée au-delà de 1e-12 en relatif : « écart » ; valeur non finie : écart structurel inchangé ; sélection vide ; sélection ambiguë ; échelle absente, nulle, négative ou non finie ; `plage_ages` au-delà de 120 : « déclaration d'échelle invalide », plan en échec ; clé absente de `TOLERANCES`, classe inconnue, déclaration morte : invariants (i), (ii) et (v) en échec.
3. **Témoins du régime**, sur des copies temporaires :
   - table de vérité de `regime_comparaison()` : défauts vides et en-tête identique, défauts vides et en-tête différent, défauts non vides et en-tête identique, défauts non vides et en-tête sans ligne `plateforme :` : « strict » ; défauts non vides et en-tête différent : « constat » ;
   - **sur la plateforme de référence, aucune relaxation** : en régime strict, un élément d'un chemin déclaré de R16 altéré au-delà de sa classe donne « écart » et le plan échoue ; la même altération en régime de constat, **un `double` de `etapes/lissage/resultat/` étant altéré sous sa tolérance**, donne « constat hors plateforme de référence », compté à part, plan non en échec ; **en régime de constat, lissage identique au bit près, elle donne « écart » et le plan échoue** ;
   - en régime de constat : altération sous la classe : « sous tolérance », non constat ; altération d'un chemin non déclaré (`etapes/lissage/resultat/table_lissee/qx` au-delà de 1e-3 ; un écho du plan sous `etapes/validation/parametres/`) : « écart » ; sur un chemin déclaré, type changé, chemin retiré, chemin ajouté, position d'une valeur non finie déplacée, empreinte des données altérée : échec, jamais constat ; `double` non déclaré de `etapes/validation/resultat/` (`cellules/taux_brut`) altéré : « écart » ;
   - **verrou en conditions réelles** : quand `TABLEXP_IMAGE` est définie ou que `GITHUB_ACTIONS` vaut `true` (exécution qui se déclare sur l'image de référence, ou exécution de la CI), la batterie vérifie que le régime de chaque plan est strict et échoue sinon. Ce test lie la déclaration de l'exécution au régime calculé ; il ne peut que faire échouer, jamais relâcher ; il est sans objet sur un poste.
4. **Critères d'acceptation de l'étape (1)** (ceux du § 1.42, C1, précisés) : `git diff --stat main -- tests/reference/*.tsv` vide, aucun fichier de `R/` modifié ; `Rscript tests/test_reproductibilite.R` : mêmes bilans qu'avant pour R1 à R17 sur la CI, toutes grandeurs identiques, aucun constat, aucun échec ; `TRANSITIONS_EN_COURS` vide à ce commit ; `Rscript tests/controles/identite_batteries.R` conforme ; décompte de `TOLERANCES` égal à celui de (d) 2. **Mesure hors CI, demandée à `coder-approfondi`** (script sous `tests/mesures/`, hors batteries, graines soumises à `tests/controles/graines.R`) : rejouer la permutation de (c) 2 sous la règle codée et citer la sortie au commit. Attendu (*hypothèse* tirée de la remesure (0′), qui précise « non mesuré : règle non codée ») : les six chemins de (b) et les trois clés de (d) identiques ou sous tolérance ; en régime strict, R16 en écart sur les onze chemins de (f) 1 et eux seuls, R15 sur les quatre recopies et les trois résidus ; en régime de constat, R16 sans écart, R15 en écart sur les trois résidus seuls. Un résultat différent arrête l'étape et revient à `actuary`.

   *Complément du 26/11/2026* (`architect`, étape (1 bis) de B39 ; texte visé par `actuary` le 26/11/2026 sur l'étape (1), #243, `31b51cd`, reporté mot pour mot). Il précise la lecture de l'attendu ; il ne change pas le critère de non-régression des batteries. Renvois : (c) 2, (c) 4, (b) et (h) 5 sont des points de la présente annotation ; Q2 est la recommandation adoptée par M604 (déclaration par chemin), citée en (a) 2 et (e) 1.

   > **Lecture de l'attendu (visa d'`actuary` du 26/11/2026 sur l'étape (1)).** L'attendu se lit, pour chaque plan et chaque régime, en trois conditions : (1) sur les trois permutations de (c) 2 (graines 22028701 à 22028703), l'ensemble des chemins en écart est **égal** à l'ensemble attendu ; (2) sur toute permutation mesurée ((c) 2 et (c) 4), il y est **inclus** : aucun chemin en écart hors des déclarations ; (3) sur l'ensemble des permutations mesurées, chaque chemin attendu en écart l'est **au moins une fois** : aucune déclaration sans besoin établi. Un chemin attendu qui reste identique au bit près sous une permutation donnée n'arrête pas l'étape : sous Whittaker-Henderson (a), la permutation peut laisser au bit près l'agrégation d'un segment, donc sa table lissée et ses recopies (constat de simulation : graines 22028711, 22028712 et 22028717, segment F ou H de R15 identique sur ses 70 ou 71 âges ; mesure d'`actuary`, 26/11/2026). Pour les six chemins de (b), « identiques ou sous tolérance » se lit sur les éléments couverts par la déclaration (Q2). Ces conditions valent pour la mesure rejouée après (R) ((h) 5).
5. **Surface documentaire** (règle 9, `docwriter` en fin de branche, à relever par `coder` dans le commit proposé) : règle de comparaison et tableau des classes de `docs/latex/doc_outil_tables.tex`. `CONTEXT.md`, « Classe de tolérance » (classe relative ou classe absolue à une échelle déclarée ; « constat hors plateforme de référence ») : à préciser par `architect` ; non modifié par la présente consultation, bornée à ce fichier.

**(h) Lien avec la régénération unique de R15 à R17 (étape (R)) et constat de fin de branche.**
1. **L'étape (1) ne régénère rien** : les fichiers de R1 à R17 sont inchangés, la règle est en place **avant** tout changement de valeur (M434 : #243 avant #249, point 1), de sorte que le tableau avant / après de l'étape (4) se lit sous elle.
2. **Effet attendu de #249, point 1, sur R16** (*rapporté*, remesure (0′), § 3 ; harnais actuel) : 22 grandeurs changent, 9 sous tolérance (classe `optimisation`), 13 en écart. Sous la règle (b), les trois grandeurs nulles par construction passent sous tolérance : |Δ| / Σ D = 4,7e-13 pour `residu_conservation_0`, |Δ| / (120 Σ D) = 1,3e-13 pour `residu_conservation_1`, |Δ| / O = 1,5e-13 pour la ligne `smr`/`ecart` (*recalculé* à partir des valeurs avant et après rapportées et de `evenements` = 1 667, O = 4 208 : 4,7e-13, 1,33e-13, 1,49e-13), toutes sous τ = 1e-10. Restent **dix écarts, tous sous `validation/`** : c'est (δ) qui joue comme prévu par l'annotation du 12/11/2026, (d) 2 — transition déclarée (point 9.5), tableau avant / après dont chaque ligne s'explique par la précision de λ̂, visa du mainteneur lui-même sur la table lissée de R16 (D11), puis régénération. **Le régime de constat n'y a aucune part** : la CI et le workflow sont stricts.
3. **Tableau avant / après.** Les grandeurs dont l'écart n'est pas nul mais reste sous tolérance (les neuf de la classe `optimisation`, les trois de la règle absolue) y figurent aussi, marquées « sous tolérance » : la régénération réécrit leurs valeurs. Borne de D11, lue selon la décision du mainteneur du 26/11/2026 : « aucune p-valeur changée **au-delà du plancher de bruit**, aucun verdict changé » ; les deux p asymptotiques de R16 qui changent (1,56e-7 et 1,04e-7 en relatif ; *rapporté*) sont des lignes du tableau, sous le même visa.
4. **Étape (R).** Une seule régénération, mode `regeneration`, plans R15, R16 et R17, après les visas ; elle absorbe la structure de #242, les textes de #242, #247, #248 et #249, et les valeurs de #249, point 1 ; R1 à R14 « comparaison réussie » dans le même job ; `TRANSITIONS_EN_COURS` vide ensuite. Les échelles déclarées (`evenements`, ligne `smr`/`observes`, `qx`, `g_superieure`) sont lues dans les fichiers régénérés : les invariants (vii) à (x) sont à tenir sur eux.
5. **Constat de fin de branche** (étape (10), annotation datée de `architect`, sur le modèle de la seconde annotation du 11/11/2026) : objets effectivement déclarés (`CLASSES_ABSOLUES`, lignes d'`ECHELLES_ABSOLUES` et de `CONSTATS_HORS_PLATEFORME`, décompte de `TOLERANCES` par classe avant / après) ; exécution du workflow, commit calculé, commit de référence, plateforme consignée, visas ; lignes du corps changées par fichier et identité de R1 à R14 ; maxima imprimés des deux classes absolues sur la CI ; sortie de la mesure hors CI de (g) 4, **rejouée après (R)** (les marges de (c) ont été mesurées sur le code de `148893c`, avant #249) ; marges de (c) 4 rejouées après (R) ; et si le régime de constat a été exercé sur une plateforme réelle, lesquels des chemins et de combien.

**(i) Limites, et ce qui reste ouvert pour #385.**
1. **Résidus de la validation.** `validation/resultat/cellules/residu_{reponse, pearson, deviance}` dépassent leur classe 1e-12 sous permutation dans R8 (1,92e-11 ; 1,27e-12 ; 1,28e-12 pour `residu_deviance`, `residu_pearson`, `residu_reponse`), R9 (`residu_deviance` 3,48e-12), R10 (`residu_deviance` 3,50e-11, les deux autres 1,29e-12 ; `fluctuation_inf_asymptotique` 2,23e-12) et R15 (jusqu'à 6,5e-12) (*rapporté*, remesure (0′), § 1). Hors plateforme de référence, ces plans peuvent donc encore échouer sur ces chemins, que la présente annotation ne couvre ni par la règle (b) ni par un constat : **R8, R9, R10 et R15 ne sont pas rendus comparables hors plateforme sur leurs résidus**. C'est l'objet de #385 (option Q1 (b) : échelle déclarée des résidus, sur un inventaire mesuré).
2. **À réexaminer avec #385.** Une échelle déclarée par chemin vaudra aussi pour R16 et R17 : #385 dira si les onze chemins de (f) 2 peuvent alors être resserrés ou le constat borné ((f) 4), et si les quatre recopies de R15 gardent leur ligne. Tant que #385 n'est pas traitée, la portée de (f) 2 ne s'étend pas : ni R8 à R10, ni les résidus de R15 n'entrent dans `CONSTATS_HORS_PLATEFORME` pour « faire passer » une batterie sur un poste (point 9.3).
3. **Aucune plateforme réellement différente n'a exercé ces règles.** Les marges de (c) et l'inventaire de (f) viennent d'une perturbation de substitution. Sur le poste de session, hors plateforme de référence, R8, R9, R10, R15, R16 et R17 sont identiques au bit près aux fichiers commités (*rapporté*, remesure (0′), contrôle d'entrée ; même constat à la seconde annotation du 12/11/2026, (d) 3) : ni la règle absolue ni le régime de constat n'y auraient rien absorbé. La réserve sur la `libm` (ADR 0008 ; seconde annotation du 12/11/2026, (d)) n'est pas levée.
4. **Hors de la plateforme de référence, la batterie ne protège la validation de R16 et R17 que si le lissage du plan y est reproduit au bit près** (condition de cause, (f) 4) : c'est le cas constaté sur le poste de session ((i) 3), où un changement de ces chemins reste un écart. Dès qu'un `double` du lissage diffère, les onze chemins sont relevés, non jugés, vecteur entier : dans `statistiques/valeur`, les lignes qui ne dépendent pas de la table (`smr`/`observes`, effectifs des tests des signes et de Wilcoxon) ne le sont pas davantage. Le critère de non-régression est celui de la CI (`CLAUDE.md`, « Changements de résultats et reproductibilité ») ; c'est le sens de l'option retenue par D11, écrit ici pour qu'un constat ne soit jamais lu comme une comparaison réussie.

**Options écartées** (outre celles de (f) 1 à (f) 3) : un témoin de nullité dans la comparaison (dépendrait du plan ; (a) 2) ; une activation de la règle absolue par plan, à la manière de `SANS_REFERENCE` (Q2 : la différence ne dépend pas du plan) ; les classes absolues dans `CLASSES_TOLERANCE` ((b) 1) ; un repli sur la règle relative quand l'échelle est invalide ((b) 5) ; le reclassement relatif des recopies exactes de R15 ((f) 2) ; l'extension de la classe `optimisation` aux chemins de la validation hors plateforme (ce serait le « retour sur (δ) » écarté par D11, sous un autre nom, et faux pour les résidus).

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence. À l'étape (1) : aucun fichier de `tests/reference/` modifié, R1 à R17 identiques ; le critère de non-régression change pour les seuls éléments de (e) et, hors plateforme de référence, pour les chemins de (f) 2. **Contrat partagé touché** : critère de non-régression (`docs/agents/routage.md`, § 4.2). ADR 0017, points 5.5 et 8.3 : non modifiés ; ils continuent de renvoyer à l'annotation du 12/11/2026, que la présente complète.

Issues : #243, #385 ; #249, #242, #247, #248 (régénération (R)) ; #225, #39. Décisions du mainteneur M416, (3), M429, M434, M604 (D11 (a), D12 (b)), décision du 26/11/2026 (lecture de la borne de D11 ; #385 hors périmètre) et M606 (amendements de l'examen). Avis d'`architect-approfondi` du 15/11/2026 (commentaire 6902775158) ; remesure d'`actuary-approfondi` du 26/11/2026 (commentaire 7185041450 de la PR #384) ; examen d'`actuary-approfondi` sous Fable du 26/11/2026 (commentaire 7186513421 de la PR #384). ADR 0008, point 5 ; ADR 0017, point 8. Branche `claude/lissage-consolidation`, PR #384.

## Annotation du 27 novembre 2026 — constat de fin de B39 (annotation du 26/11/2026, (h) 5) : objets déclarés, régénération unique (R) de R15 à R17, marges rejouées après (R) ; rectification de (a) 2 et alignement de (c) 1

Rédigée par `architect` (fiche de routine) à la consignation de fin de la branche `claude/lissage-consolidation` (B39, PR #384), étape (10) du § 1.42 de la feuille de route, tête `f92aaa2` (relevés faits à `d8c2c1d`, dont `f92aaa2` ne diffère que par une retouche de `docs/latex/`). Annotation de **constat**, annoncée par l'annotation du 26/11/2026, (h) 5. Le texte ci-dessus, annotations comprises, n'est pas réécrit. Statuts : *vérifié* (mesuré par `architect` le 27/11/2026, commande citée) ; *rapporté* (message de commit ou rapport de la session, non refait).

**(a) Objets déclarés** (*vérifiés* : `sys.source("tests/reference/outils_reference.R")` sous R 4.3.3, puis lecture des objets) :
1. `CLASSES_ABSOLUES` = `c("abs_1e-10" = 1e-10, "abs_1e-12" = 1e-12)` (`tests/reference/outils_reference.R:421`) ; `CLASSES_TOLERANCE` inchangé (cinq classes).
2. `ECHELLES_ABSOLUES` : six lignes, identiques à la table de (b) 2 (clés, sélections, échelles, facteurs 1, 120, 1, 2, 4, 2, classes).
3. `CONSTATS_HORS_PLATEFORME` : vingt-six lignes (R15 4, R16 11, R17 11), ensemble des couples (`plan`, `chemin`) **identique** à la table de (f) 2 (`diff` des deux listes triées : vide) ; `VALIDATION_HORS_TABLE_LISSEE` : onze chemins.
4. `TOLERANCES` : **196 clés**, aucun doublon ; par classe, exacte **63**, 1e-14 **39**, 1e-12 **75**, 1e-10 **8**, `optimisation` **11** ; à `148893c` : 196 clés, 63 / 42 / 75 / 5 / 11 (même mesure sur `git show 148893c:tests/reference/outils_reference.R`). Décompte de (d) 2 tenu : trois clés de 1e-14 à 1e-10, aucune ajoutée ni retirée.

**(b) Régénération unique (R)** : plans R15, R16 et R17, workflow « Références de non-régression », **exécution 45867016143**, mode `regeneration`, **commit calculé `972a0c5`** (dernier commit de la branche qui touche `R/`, *vérifié* `git log -1 -- R/`), **commit de référence `c63e524`** par la session, après les visas (M607 sur la table lissée de R16, M608 sur `coherence_portee`, visa d'`actuary` du 26/11/2026 sur la régénération ; *rapportés* par le message de `c63e524`). Plateforme consignée (*vérifiée* : journal de l'exécution, `gh run view 45867016143 --log`, et en-tête de `tests/reference/R16.tsv`, l. 4 à 21) : image `rocker/r-ver:4.3.3@sha256:732d1502…`, R 4.3.3, BLAS et LAPACK de référence 3.10.0, monothread, Ubuntu 22.04.5, **Intel Xeon 6975P-C (fma, avx2, avx512f)**, glibc 2.35, `GITHUB_SHA` `972a0c5…`, « Plateforme conforme à la plateforme de référence ». R1 à R14 : « comparaison réussie » dans le même job (*vérifié*, journal) et fichiers identiques à `148893c` (`git diff --quiet 148893c HEAD -- tests/reference/R{1..14}.tsv` réussit, *vérifié*). Lignes du corps changées (hors en-tête, *vérifié* par `diff` des lignes non `#` entre `148893c` et `d8c2c1d`) : R15, 8 changées et 1 ajoutée ; R16, 28 et 1 ; R17, 7 et 1 (la ligne ajoutée est `segments/dimension_non_penalisee`, #242). Chaque ligne est expliquée par le tableau avant / après du message de `c63e524`. `TRANSITIONS_EN_COURS <- list()` (`tests/test_reproductibilite.R:476`, *vérifié*) ; `tests/concordance_attente.csv` réduit à son en-tête (*vérifié*).

**(c) Maxima imprimés des deux classes absolues sur la CI** (comparaison des objets de `972a0c5` aux références d'avant (R), même journal, *vérifié*) : R1 à R15 et R17, 0 pour `abs_1e-10` et `abs_1e-12` ; R16, `abs_1e-10` **4,7e-13** (trois grandeurs couvertes), `abs_1e-12` 0. Conforme à (h) 2 (4,7e-13 pour `residu_conservation_0`).

**(d) Mesure hors CI rejouée après (R)** ((g) 4 et (h) 5 ; *rapportée*, message de `c63e524`, script `tests/mesures/regle_absolue_permutation.R`, vingt-trois graines, hors plateforme de référence, **constat de simulation**) : égalité sur les graines de (c) 2, 6 / 6 ; inclusion 46 / 46 ; chaque chemin attendu en écart au moins une fois ; éléments couverts sous leur borne : conforme aux attendus de (g) 4. Sortie inchangée après la correction de la condition de cause du script en `046792b` (*rapporté*). **Marges de (c) 4 rejouées après (R)** : `residu_conservation_0` (R16) **93** au lieu de 64 ; `residu_conservation_1` (R16) **143** au lieu de 124 ; ligne `smr`/`ecart` (R16) **198** au lieu de 132 ; inchangées : `delta1` 33, `delta2` 598, `ordre_segments/ecart` 24, `regularite_r` 104 ((d) 1). Aucune marge sous 10 : la condition de réexamen de (c) 5 n'est pas déclenchée ; la plus mince reste celle de `ordre_segments/ecart`.

**(e) Régime de constat.** Il n'a été exercé sur **aucune plateforme réelle autre que les postes** de session : sur la CI, le régime est strict (verrou de (g) 3) ; sur le poste de la session, hors plateforme de référence, le régime calculé est « constat », mais R15, R16 et R17 y sont identiques au bit près aux fichiers régénérés (503, 395 et 404 grandeurs ; batterie de reproductibilité 667 tests, 0 échec, 0 attendu ; *rapporté*, message de `c63e524`) : aucun chemin n'a reçu le verdict « constat hors plateforme de référence ». (i) 3 reste vrai ; la réserve sur la `libm` n'est pas levée.

**(f) Rectification de (a) 2.** La ligne `smr`/`ecart` de R16 valait −2,47e-7 à `1597145` (−2,4718792701605707e-07) ; **depuis (R), elle vaut −2,478e-7** (−2,4781456886557862e-07, effet de #249, point 1, sous le visa M607). R8, R9, R10, R15 et R17 inchangés (*vérifié* : lecture des lignes `statistique`, `grandeur`, `valeur` de `tests/reference/R{8,9,10,15,16,17}.tsv` à `972a0c5` et à `d8c2c1d`). Le raisonnement de (a) 2 n'en dépend pas.

**(g) Alignement de (c) 1 sur le commentaire des facteurs** visé par `actuary` et commité en `046792b` (`tests/reference/outils_reference.R`, commentaire qui précède `ECHELLES_ABSOLUES` ; facteurs inchangés). (c) 1 se lit désormais : le facteur est une borne de l'erreur d'arrondi de la différence, exprimée en multiples de S, chaque opérande porteur d'une erreur d'arrondi comptant pour |coefficient| × |opérande| / S ; pour une différence de taux calculés dont l'échelle est un opérande et dont les autres opérandes sont du même ordre, somme des |coefficients| (2 pour `delta1` et `ordre_segments/ecart`, 4 pour `delta2`) ; pour une différence entre un total calculé et un total observé pris pour échelle, 1, le total calculé étant de l'ordre de S (Σ m = Σ D à la convergence pour `residu_conservation_0` ; A = O / SMR pour la ligne `smr`/`ecart`, approximation absorbée par la marge) ; 120 pour le moment d'ordre 1 (invariant (x)). **Statut : majoration heuristique, non borne démontrée** ; τ reste un constat de mesure ((c) 3). La formule « quand l'échelle est déjà le total des opérandes » de (c) 1 est remplacée par cette lecture.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence. Les changements de R15 à R17 sont ceux du tableau avant / après de `c63e524`. `VERSION_FICHE` inchangée (6, `R/rapport.R:91`, *vérifié*).

Issues : #243, #242, #247, #248, #249 ; #385, #388. Décisions du mainteneur M604, M606, M607, M608, M609. Branche `claude/lissage-consolidation`, PR #384.

## Annotation du 29 novembre 2026 — #385 : échelle déclarée des résidus de la validation (annotation du 26/11/2026, (i)) ; quatre lignes d'`ECHELLES_ABSOLUES` en classe `abs_1e-10` ; invariant (xi) des facteurs de cellule ; `CONSTATS_HORS_PLATEFORME` inchangé

Rédigée par `architect` (fiche de routine), étape (4b) de la branche `claude/lissage-consolidation-2` (B43, PR brouillon #406, plan `docs/feuille-de-route.md`, § 1.46), à HEAD `46e1635`. Elle répond à l'annotation du 26/11/2026, (i) 1 et (i) 2, et fixe la forme que l'étape (4c) implémente (`tests:`, circuit 1, `coder-approfondi` : harnais seul, aucune régénération). Le texte ci-dessus, annotations comprises, n'est pas réécrit. Source de fond : avis d'`actuary` de l'étape (4a), rendu le 29/11/2026, mesuré à `46e1635` (*rapporté* par le brief de la session ; non remesuré par `architect`, aucune exécution de R pendant la présente consultation). Statuts : *rapporté* (avis (4a)) ; *vérifié* (lu par `architect` le 29/11/2026 à `46e1635`, commande citée) ; *recalculé* (arithmétique d'`architect` sur des chiffres rapportés). Numéros de ligne relevés à `46e1635` ; le nom de l'objet fait foi.

**(a) Qualification des écarts (avis (4a), *rapporté*).**
1. Les écarts de `validation/resultat/cellules/residu_{reponse, pearson, deviance}` et de `…/fluctuation_inf_asymptotique` sous permutation de l'entrée (R8, R9, R10, R15 ; annotation du 26/11/2026, (i) 1) sont du **bruit d'arrondi**, non une sensibilité réelle : le point de décision P4 du § 1.46 n'est pas atteint. La seule entrée de ces grandeurs qui varie est `attendus` (A), d'un écart relatif η ≤ 4,2e-15 dans R8 à R10 et de 1,7e-13 dans R15, où il vient du lissage (a). Les résidus sont des applications de A bien conditionnées **en absolu** ; la règle relative 3.3 les amplifie d'un facteur A / |D − A| près de D = A, jusqu'au changement de signe — c'est le motif de l'annotation du 26/11/2026, (a) 1, appliqué à des différences élément par élément (r = D − A et ses transformées). `residu_deviance` porte en outre un bruit d'évaluation par annulation : sur la cellule D = 94, A = 93,848777820079505 de R10, d bouge de −9,11e-13 pour un ulp de A, contre une pente exacte de +1,47e-15 (expérience ulp exacte).
2. Aucun `integer`, aucun `character`, aucun verdict ne change sous permutation. Une formule stable (`log1p`) n'est pas retenue : elle changerait les références (circuit de régénération, sans besoin établi).
3. Statuts : écarts et marges, **constats de simulation** (huit permutations, graines 22028701 à 22028708, hors plateforme de référence) ; facteurs F_P et F_D, expérience ulp, π maximal, **exacts** ; facteur 16 de (c) 2, **heuristique**.

**(b) Quatre lignes ajoutées à `ECHELLES_ABSOLUES`** (`tests/reference/outils_reference.R:446`, *vérifié*), selon la forme de l'annotation du 26/11/2026, (b) 2 (sélection `NA`, échelle colonne sœur de la même table `validation/resultat/cellules`, S_i lue côté référence) :

| `cle` | `selection` | `echelle` | `facteur` | `classe` |
|---|---|---|---|---|
| `validation/resultat/cellules/residu_reponse` | `NA` | `attendus` | 1 | `abs_1e-10` |
| `validation/resultat/cellules/residu_pearson` | `NA` | `attendus` | 6 | `abs_1e-10` |
| `validation/resultat/cellules/residu_deviance` | `NA` | `attendus` | 6 | `abs_1e-10` |
| `validation/resultat/cellules/fluctuation_inf_asymptotique` | `NA` | `fluctuation_sup_asymptotique` | 1 | `abs_1e-10` |

1. **Couverture** (*vérifié*, `cut -f1 tests/reference/R*.tsv | grep -E 'residu_(reponse|pearson|deviance)$|fluctuation_(inf|sup)_asymptotique$' | sort | uniq -c`) : chacun des cinq chemins `etapes/validation/resultat/cellules/{residu_reponse, residu_pearson, residu_deviance, fluctuation_inf_asymptotique, fluctuation_sup_asymptotique}` est présent dans six fichiers, R8, R9, R10, R15, R16 et R17 ; aucune autre étape ne porte un chemin dont ces clés soient un suffixe. Les colonnes sœurs `attendus` (`double`) et `evenements` (`integer`) existent sous `etapes/validation/resultat/cellules/` (*vérifié*, `grep -o '^etapes/validation/resultat/cellules/[a-z_]*' tests/reference/R8.tsv | sort -u`). Chaque nouvelle ligne couvre un vecteur distinct et entier : aucune règle d'exclusion de `echelle_de()` (`outils_reference.R:1312`) n'est sollicitée.
2. **Facteurs** (*rapportés*, avis (4a) ; lecture de l'annotation du 27/11/2026, (g) : le facteur borne, en multiples de S, la propagation de l'erreur des opérandes). Avec δA = ηA :
   - `residu_reponse` = D − A : δ = −δA, |δ| / A = η, facteur 1 ;
   - `residu_pearson` = (D − A) / √A : |δ| / A = η F_P, F_P = (D + A) / (2 A^{3/2}) (dérivée exacte) ; maximum sur les cellules de R8 à R17 : 5,41, en R16 (D = 1, A = 0,235) ; facteur 6 ;
   - `residu_deviance` : |δ| / A = η F_D, F_D = |A − D| / (A |r_D|) (dérivée exacte, r_D² = 2 (D log(D/A) − (D − A))) ; maximum 4,36, en R17 (D = 0, A = 0,026) ; à quoi s'ajoute le bruit d'évaluation par annulation, majoré heuristiquement par 16 ε max(D, A) / (τ A |r_D|), soit au plus 1,11 pour τ = 1e-12 (*rapporté*) et **0,0111** pour τ = 1e-10 (*recalculé*, même majoration, τ cent fois plus grand) ; facteur 6 ;
   - `fluctuation_inf_asymptotique` : |δ| ≤ η u_a, u_a = `fluctuation_sup_asymptotique` de la cellule, si π ≤ 1/3 (π maximal mesuré : 0,049) ; facteur 1, échelle u_a.
3. **Validité des déclarations** (invariants (vii) et (viii) ; *rapportée*, avis (4a)) : `attendus` fini et strictement positif partout où un résidu est fini, sur R8, R9, R10, R15, R16 et R17 (A minimal 0,026) ; `fluctuation_sup_asymptotique` non fini exactement là où l'est `fluctuation_inf_asymptotique` (dans R16 et R17, les quatre `cellules/fluctuation_*` sont entièrement non finis, annotation du 26/11/2026, (f) 2 : la quatrième ligne n'y couvre aucun élément fini, ce qui reste conforme à (viii)). Le contrôle « (b) 5, échelles valides du côté de la référence dans chaque fichier commité » (`tests/test_reproductibilite.R:1222`, *vérifié*) le tiendra mécaniquement au commit de (4c).
4. **`TOLERANCES` inchangé** : les quatre clés y restent en classe relative 1e-12 (`outils_reference.R:213` à `:215` et `:218`, *vérifié*), pour la complétude du point 3.4 ; elles ne sont **jamais un repli** pour un élément couvert (annotation du 26/11/2026, (b) 3). Décompte attendu après (4c) : 196 clés, exacte 63, 1e-14 39, 1e-12 75, 1e-10 8, `optimisation` 11, comme à l'annotation du 27/11/2026, (a) 4. Seul le commentaire des quatre clés est complété (renvoi à la présente annotation). `fluctuation_sup_asymptotique` et toutes les autres colonnes de `cellules` gardent la règle 3.3.
5. **Invariant (vi) amendé** : `ECHELLES_ABSOLUES` compte **dix lignes** (six de l'annotation du 26/11/2026, (b) 2, quatre de la présente), `CLASSES_ABSOLUES` **deux classes**, inchangées ; facteurs, dans l'ordre des dix clés : 1, 120, 1, 2, 4, 2, 1, 6, 6, 1 ; classes : `abs_1e-10` pour les trois premières et les quatre dernières, `abs_1e-12` pour `delta1`, `delta2` et `ordre_segments/ecart`. Le test de (vi) (`tests/test_reproductibilite.R:1212`, constante `CLES_ECHELLES_ATTENDUES`, l. 1205, *vérifié*) suit ; la ligne d'impression par classe absolue ((g) 1 de l'annotation du 26/11/2026) et son témoin (deux classes, `tests/test_reproductibilite.R:2000`) sont inchangés.

**(c) Classe : `abs_1e-10`, non `abs_1e-12`** — décision de forme d'`architect`, qui **s'écarte de la recommandation de l'avis (4a)**, **acceptée par `actuary`** (avis du 29/11/2026, qui vaut avis au sens du point 9.3 ; voir le 5).
1. **Motif : la règle des classes de l'annotation du 26/11/2026, (c) 3, et sa condition de réexamen, (c) 5.** L'avis (4a) mesure un rapport |Δ| / (τ · `facteur` · S) de **0,17** au plus sous `abs_1e-12` (`residu_reponse` de R15), soit une marge, au sens de (c) 2, de **5,9** (*recalculé* : 1 / 0,17). La classe se choisit comme la plus petite classe décimale au moins égale à dix fois l'écart maximal rapporté à `facteur` · S : 10 × 1,7e-13 = 1,7e-12, donc 1e-11 au moins. Déclarer `abs_1e-12` déclencherait d'emblée (c) 5 (marge inférieure à 10), qui rouvre la classe par annotation : la déclaration serait née caduque. Le bruit de R15 vient du lissage (a), comme celui de `ordre_segments/ecart`, dont la marge pire cas était déjà estimée à 4,7 (annotation du 26/11/2026, (c) 4) : la réserve est la même, il n'y a pas lieu de la reproduire.
2. **Une classe par famille** ((c) 3) : `residu_reponse` est, cellule par cellule, la différence O − A dont la ligne `smr`/`ecart` est l'agrégat, déclarée en `abs_1e-10` à l'échelle O ; `residu_pearson`, `residu_deviance` et `fluctuation_inf_asymptotique` sont des transformées de la même paire (D, A), en nombre d'événements. Elles rejoignent la famille `abs_1e-10` (« différence entre un total calculé et un total observé »), non la famille `abs_1e-12` (« différences de taux calculés »).
3. **Marges attendues** (*recalculées* sur l'avis (4a) : rapport maximal 0,17 × 1e-12 / 1e-10 = 0,0017) : au moins **588** sur les huit permutations, pour les quatre clés et les quatre plans R8, R9, R10, R15. Le terme heuristique de `residu_deviance` tombe à 0,0111 ((b) 2), ce qui rend la réserve d'une unité de l'invariant (xi) très large.
4. **Élargissement du critère** (point 9.3 ; à lire avec l'annotation du 26/11/2026, (e)) : avant, 1e-12 en relatif, à signe égal, pour un élément couvert ; après, 1e-10 · `facteur` · A_i en absolu (1e-10 · u_a pour `fluctuation_inf_asymptotique`), quels que soient les signes. Exemple (*recalculé* sur la cellule de (a) 1, R10, D = 94, A = 93,848777820079505) : `residu_reponse` ≈ 0,1512, bande avant 1,5e-13, après 9,4e-9 ; `residu_pearson` ≈ 0,0156 et `residu_deviance` ≈ 0,0156, bande avant 1,6e-14, après 5,6e-8. Portée : un résidu est d'ordre un en unité d'écart-type ; la bande est huit ordres de grandeur en dessous d'un événement. La comparaison ne perd pas de vue A : `validation/resultat/cellules/attendus` reste jugé à 1e-12 en relatif et `evenements` est exact ; une modification de A au-delà du bruit reste un écart sur `attendus`, et une modification de la formule d'un résidu, d'ordre r, dépasse la bande sauf pour un résidu lui-même de l'ordre de 1e-10 A.
5. **Avis d'`actuary` du 29/11/2026** (*rapporté* par la session) : `abs_1e-10` est accepté ; `actuary` retire sa recommandation `abs_1e-12`, faute d'y avoir appliqué la règle de (c) 3 de l'annotation du 26/11/2026 ; marges recalculées sous `abs_1e-10` : **588 au moins** (cohérent avec le 3). Le même avis valide l'invariant (xi) de (d) et les critères de (f), sous la réserve mineure, non bloquante, consignée en (d) 4.

**(d) Invariant (xi), contrôlé côté référence : décision sur les facteurs 6.**
1. **Décision : invariant contrôlé**, non majoration heuristique documentée. Les facteurs 6 ne sont des bornes que pour la grille mesurée : F_P croît comme D / A^{3/2} et F_D comme A^{-1/2} quand A tend vers 0 (cellule de D = 1 et A = 0,05 : F_P = 47, *recalculé*). Un plan futur sur une base plus mince (âges extrêmes, autre risque, base modeste : `CLAUDE.md`, « Contexte », et `docs/exigences.md`, E2.15) rendrait faux, sans bruit, ce que la déclaration affirme. Le précédent est l'invariant (x) (facteur 120 conditionné à `plage_ages`) : même nature, même lieu, même verdict. Le coût est de quelques lignes dans `echelle_de()`, sur des colonnes déjà dans le fichier. L'échec est le bon : un plan qui viole (xi) échoue dès sa première comparaison, ce qui force une annotation, avec l'avis d'`actuary` (point 9.3) — jamais une relaxation, jamais un repli.
2. **Énoncé**, ajouté à la liste de l'annotation du 26/11/2026, (b) 5 :
   - (xi) pour tout vecteur couvert par la clé `validation/resultat/cellules/residu_pearson`, et pour tout élément i de valeur de référence finie : F_P,i = (D_i + A_i) / (2 A_i^{3/2}) ≤ `facteur` de la ligne ; pour tout vecteur couvert par la clé `validation/resultat/cellules/residu_deviance`, et pour tout élément i de valeur de référence finie : F_D,i ≤ `facteur` − 1, avec F_D,i = |A_i − D_i| / (A_i |r_D,i|) si r_D,i ≠ 0, et sa limite 1 / √A_i si r_D,i = 0 ; A_i lu dans la colonne sœur `attendus`, D_i dans la colonne sœur `evenements`, r_D,i dans le vecteur lui-même, toutes du côté de la référence.
   - L'unité retranchée du facteur de `residu_deviance` est la réserve du bruit d'évaluation par annulation ((b) 2 : au plus 0,0111 sous `abs_1e-10`, heuristique, non contrôlé par (xi)).
   - Une colonne sœur `evenements` absente, d'un type autre que `integer` ou `double`, de longueur différente, ou non finie là où le résidu est fini, est une violation de (xi).
   - Les bornes se lisent sur la ligne d'`ECHELLES_ABSOLUES` (« `facteur` » et « `facteur` − 1 »), non sur des constantes dupliquées : un facteur modifié par annotation emporte l'invariant.
3. **Effet**. Une violation de (xi) rend le vecteur entier « déclaration d'échelle invalide », plan en échec, raison imprimée, comme (vii) à (x) (annotation du 26/11/2026, (b) 5) ; elle est contrôlée à chaque comparaison, même si le vecteur est identique (`outils_reference.R:1452-1455`, *vérifié*). État attendu (*rapporté*, avis (4a)) : max F_P = 5,41 ≤ 6 et max F_D = 4,36 ≤ 5 sur R8 à R17. Noms indicatifs : `CLE_RESIDU_PEARSON`, `CLE_RESIDU_DEVIANCE`, `COLONNE_EVENEMENTS_CELLULE`, à côté de `CLE_MOMENT_AGE` (`outils_reference.R:461`) ; les rôles sont le contrat.
4. **Limite connue** (réserve mineure, non bloquante, de l'avis d'`actuary` du 29/11/2026, *rapportée* ; elle ne modifie pas l'énoncé de (xi)). (xi) ne contrôle pas le terme heuristique d'arrondi de `residu_deviance` ; ce terme dépasserait sa réserve d'une unité si |r_D| descendait sous 16 ε max(D, A) / (τ A), soit environ 4e-5 sous τ = 1e-10, y compris pour r_D = 0 obtenu par l'écrêtage `pmax(0, …)`, où le bruit peut atteindre √(2 ε D), de l'ordre de 1e-7. Le cas produirait un « écart » visible à la comparaison, jamais une erreur silencieuse : la limite rend la règle trop stricte, non trop lâche. Le plus petit |r_D| des références commitées vaut 0,0032, soit environ quatre-vingts fois au-dessus du seuil.

**(e) `CONSTATS_HORS_PLATEFORME` inchangé ; réponse à (i) 2 de l'annotation du 26/11/2026.**
1. **Les onze chemins de R16 et de R17 restent**, résidus compris, et le constat **reste non borné** ((f) 4) : dans R16, l'écart sous permutation vient de la convergence PIRLS/LAML en amont (η = 1,38e-6 sur A, *rapporté*), six ordres de grandeur au-dessus de toute bande arithmétique. Le borner demanderait une classe de type `optimisation` sur la validation, soit le « retour sur (δ) » écarté par D11. La règle absolue jugera ces résidus « écart » ; la condition de cause ((f) 4) les requalifiera en constat hors plateforme de référence ; les déclarations restent valides sur R16 et R17 ((b) 3), condition pour que le constat s'applique ((f) 4 exclut une déclaration d'échelle invalide).
2. **Les quatre recopies de R15 gardent leur ligne** : #385 ne leur donne aucune échelle (copies exactes de q, en classe exacte) ; rien dans l'avis (4a) ne les touche.
3. **(i) 1 de l'annotation du 26/11/2026 est levé pour les résidus** : R8, R9, R10 et R15 deviennent comparables hors plateforme sur leurs résidus et sur `fluctuation_inf_asymptotique`, par la règle absolue, non par un constat (*hypothèse* tirée de l'avis (4a), à établir par la mesure de (f) 3). R8 à R10 et les résidus de R15 n'entrent pas dans `CONSTATS_HORS_PLATEFORME` ((i) 2 de l'annotation du 26/11/2026). L'attendu de la mesure de (g) 4 de l'annotation du 26/11/2026 se lit désormais : en régime strict, R15 en écart sur les quatre recopies et elles seules ; en régime de constat, R15 sans écart.

**(f) Ce que l'étape (4c) doit prouver** (critères d'acceptation ; C6 et C7 du § 1.46).
1. **Batteries et non-régression** : `git diff --stat main -- tests/reference/*.tsv` vide, aucun fichier de `R/` modifié ; `Rscript tests/test_reproductibilite.R` : R1 à R17 « comparaison réussie », toutes grandeurs identiques, aucun constat, aucune déclaration d'échelle invalide ; `TRANSITIONS_EN_COURS` vide ; décompte de `TOLERANCES` de (b) 4 ; les trois batteries de `CLAUDE.md` vertes ; `Rscript tests/controles/identite_batteries.R` conforme.
2. **Témoins**, sur des copies temporaires de R10 (ou R8) et de R16, chacun devant échouer pour passer sauf ceux qui attendent « sous tolérance », sur le modèle de (g) 2 de l'annotation du 26/11/2026 :
   - **la règle et son facteur** : un élément de `residu_reponse` altéré de 0,9 τ · 1 · A_i : « sous tolérance » ; de 1,1 τ · A_i : « écart » ; un élément de `residu_pearson` (puis de `residu_deviance`) altéré de 0,9 τ · 6 · A_i : « sous tolérance » ; de 1,1 τ · 6 · A_i : « écart » (le facteur 6 est appliqué, ni 1 ni omis) ; un élément de `fluctuation_inf_asymptotique` altéré de 0,9 τ u_a puis de 1,1 τ u_a : « sous tolérance », puis « écart » (l'échelle est la colonne sœur, non `attendus`) ;
   - changement de signe, et zéro contre non nul, sous la bande, sur `residu_reponse` : « sous tolérance » ;
   - colonne non couverte du même tableau (`fluctuation_sup_asymptotique`, `attendus`) altérée au-delà de 1e-12 en relatif : « écart » ;
   - `attendus` mis à 0, à une valeur négative ou non finie sur une cellule où un résidu est fini ; `fluctuation_sup_asymptotique` non fini où `fluctuation_inf_asymptotique` est fini : « déclaration d'échelle invalide », plan en échec ((viii)) ;
   - **(xi)** : une copie où une cellule porte D et A tels que F_P > 6 (par exemple D = 1, A = 0,05 : F_P = 47), une autre où F_D > 5 (par exemple D = 0, A = 0,01 : F_D = 1 / √0,02 = 7,1, *recalculé*), l'une et l'autre avec un résidu fini : « déclaration d'échelle invalide », plan en échec, raison citant (xi) ; une copie où r_D = 0 sur une cellule (limite 1 / √A) ne fait pas échouer si 1 / √A ≤ 5 ; colonne `evenements` retirée : invalide ;
   - **(vi)** : `ECHELLES_ABSOLUES` amputée d'une des quatre lignes, ou portant un facteur 6 changé en 1 : le test de (vi) échoue.
   - **Mutation** (C6) : au moins le témoin 0,9 τ · `facteur` · S et le témoin de changement de signe échouent sur l'état antérieur du harnais (règle relative 1e-12) ; les témoins de (xi) échouent sur un `echelle_de()` privé de (xi). Le compte rendu de `coder-approfondi` cite ces deux exécutions.
3. **Mesure hors CI** (script sous `tests/mesures/`, hors batteries, graines 22028701 à 22028708 soumises à `tests/controles/graines.R` ; extension de `tests/mesures/regle_absolue_permutation.R` admise) : rejouer les huit permutations sous la règle codée et citer la sortie au commit. Attendu (*hypothèse*, avis (4a)) : R8, R9 et R10 sans écart dans les deux régimes ; R15, en régime strict, en écart sur les quatre recopies et elles seules, sans écart en régime de constat ; R16, en régime strict, en écart sur les onze chemins de (f) 2 et eux seuls, sans écart en régime de constat ; R17 sans effet ; rapport maximal |Δ| / (τ · `facteur` · S) des quatre nouvelles clés sur R8, R9, R10 et R15 au plus de l'ordre de 0,0017, soit une marge d'au moins 588. Les trois conditions de la « lecture de l'attendu » (complément du 26/11/2026 à (g) 4) s'appliquent. Un résultat différent arrête l'étape et revient à `actuary`.
4. **Surface documentaire** (règle 9 ; `docwriter` en fin de branche) : règle de comparaison et tableau des déclarations d'échelle de `docs/latex/doc_outil_tables.tex` (six lignes → dix ; invariant (xi)).

**Options écartées.** `abs_1e-12`, recommandée par l'avis (4a) : marge de 5,9, contraire à (c) 3 et à (c) 5 de l'annotation du 26/11/2026 ((c) 1). Une troisième classe `abs_1e-11` : elle satisferait la règle des dix fois, mais multiplierait les classes (invariant (vi), ligne d'impression, témoin) sans gain mesurable, contre la règle « une classe par famille » ((c) 2). Une classe relative élargie (1e-10 en relatif) : fausse près de D = A, où l'écart relatif n'a pas de majorant ((a) 1). Une formule stable (`log1p`) : elle changerait les références ((a) 2). Une majoration heuristique des facteurs 6, sans contrôle : elle serait fausse en silence sur une grille plus mince ((d) 1). Des constats hors plateforme pour R8 à R10 ou pour les résidus de R15 : exclus par (i) 2 de l'annotation du 26/11/2026, et sans objet une fois l'échelle déclarée.

**Effet sur les résultats : aucun** par la présente annotation, qui ne modifie aucun code ni aucune référence ; à l'étape (4c), aucun fichier de `tests/reference/` ni de `R/` n'est modifié et R1 à R17 restent identiques. Le critère de non-régression change pour les seuls éléments de (c) 4 (quatre clés, six plans). **Contrat partagé touché** : critère de non-régression (`docs/agents/routage.md`, § 4.2). `CONTEXT.md` (« Classe de tolérance ») : aucun terme nouveau.

Issues : #385 ; #243 (règle absolue, annotation du 26/11/2026). Décisions du mainteneur M604 (D11), M606, M610, M623. Avis d'`actuary` de l'étape (4a), 29/11/2026, à `46e1635`, et son avis du 29/11/2026 sur la présente annotation ((c) 5, (d) 4). Branche `claude/lissage-consolidation-2`, PR #406.

## Annotation du 30 novembre 2026 — clôture de l'annotation du 29/11/2026 (#385) : marge des quatre clés de `validation/resultat/cellules` mesurée (466) ; rectification de (b) 3 et (e) 3 ; (b) 2, condition π ≤ 1/3 suffisante, non nécessaire ; (f) 1 lu sur la base `4a552d2` ; script de mesure à entrée propre par plan

Rédigée par `architect` (fiche de routine), étape (8) de la branche `claude/lissage-consolidation-2` (B43, PR brouillon #406, plan `docs/feuille-de-route.md`, § 1.46), à HEAD `499b9ef`, sur le modèle de « Marges de (c) 4 rejouées » de l'annotation du 27/11/2026, (d). L'annotation du 29/11/2026 n'est pas réécrite ; la présente la complète et la rectifie point par point. Statuts : *rapporté* (message de `61f1f4c`, avis d'`actuary` du 30/11/2026, brief de la session ; non remesuré par `architect`, aucune exécution de R pendant la présente consultation) ; *vérifié* (lu par `architect` le 30/11/2026, commande citée) ; *recalculé* (arithmétique d'`architect` sur des chiffres rapportés).

**(a) Marge des quatre clés `validation/resultat/cellules/{residu_reponse, residu_pearson, residu_deviance, fluctuation_inf_asymptotique}`** (annotation du 29/11/2026, (c) 3 et (f) 3 ; *rapportée*, message de `61f1f4c`, script `tests/mesures/regle_absolue_permutation.R`, **constat de simulation**, hors plateforme de référence : R 4.3.3, BLAS et LAPACK 3.12.0 ; marges remesurées par `actuary` le 30/11/2026 sur `499b9ef`, *rapporté* par le brief de la session).
1. **Huit permutations de (f) 3** (graines 22028701 à 22028708 ; plans R8, R9, R10, R15) : rapport maximal |Δ| / (τ · `facteur` · S) de **0,0017**, soit une marge de **588**, atteint par `residu_reponse` de R15 ; conforme à l'attendu recalculé de (c) 3.
2. **Vingt-trois permutations du mode par défaut** (graines de (c) 2 et (c) 4 de l'annotation du 26/11/2026 ; plan R15) : rapport maximal **0,00215** (valeur arrondie ; 1 / 466 = 0,002146, *recalculé*), soit une marge de **466**, même clé, même plan.
3. **Marge retenue : 466**, qui **remplace** « 588 au moins » de (c) 3 et de (c) 5 de l'annotation du 29/11/2026 (avis d'`actuary`) : la marge recalculée sur huit permutations ne bornait pas l'échantillon plus large. Statut : constat de simulation, non borne démontrée ; l'erreur ne se lit pas comme une erreur d'estimation.
4. **Seuil de réexamen** ((c) 5 de l'annotation du 26/11/2026 : marge inférieure à 10) : **non atteint**. La classe `abs_1e-10` de (c) de l'annotation du 29/11/2026 est confirmée.
5. Résultat de la mesure de (f) 3 (*rapporté*, message de `61f1f4c`) : égalité 15 / 15 sur les graines de (c) 2, inclusion 40 / 40 ; R8 à R10 sans écart dans les deux régimes ; R15 en régime strict, en écart sur les quatre recopies et elles seules ; R16 en régime strict, en écart sur les onze chemins de (e) 1 et eux seuls ; aucun écart en régime de constat. Les attendus de (e) 3 et de (f) 3 de l'annotation du 29/11/2026 sont tenus.

**(b) Rectification de (b) 3 et de (e) 3 de l'annotation du 29/11/2026.** (b) 3 écrit que, « dans R16 et R17, les quatre `cellules/fluctuation_*` sont entièrement non finis » ; **R15 l'est aussi** pour `fluctuation_inf_asymptotique` et `fluctuation_sup_asymptotique` : 142 `NA` sur 142 éléments chacun (*vérifié*, `git show 4a552d2:tests/reference/R15.tsv`, décompte des `NA` des deux lignes par `awk` ; même décompte : 0 `NA` sur 142 dans R8, R9 et R10 ; 142 sur 142 dans R16 et R17). La quatrième ligne d'`ECHELLES_ABSOLUES` (`fluctuation_inf_asymptotique`, échelle `fluctuation_sup_asymptotique`) **ne couvre d'éléments finis que dans R8, R9 et R10** ; (e) 3 se lit en conséquence : R15 devient comparable hors plateforme sur ses trois résidus par la règle absolue, sa ligne `fluctuation_inf_asymptotique` n'ayant aucun élément fini à comparer. La déclaration reste valide sur R15 ((viii) : non fini exactement là où l'est la colonne sœur). **Le choix de `abs_1e-10` n'est pas affecté** : la marge de (a) est atteinte par `residu_reponse`.

**(c) (b) 2 de l'annotation du 29/11/2026 : la condition π ≤ 1/3 est suffisante, non nécessaire** (avis d'`actuary` du 30/11/2026, *rapporté* ; vérifié par `actuary` au moyen de deux scripts, maximum du rapport égal à 1 atteint seulement en π = 1, *rapporté*). L'énoncé « |δ| ≤ η u_a si π ≤ 1/3 » venait d'une majoration découplée des écarts de A et de π. Or π = A / A_s varie avec les attendus ; au premier ordre, avec la = A − z √g, u_a = A + z √g et g = A (1 − π), variance binomiale de la cellule (`R/validation.R:1370`, *vérifié* à `499b9ef`), η_c l'écart relatif de A, η̄ celui de A_s − A (somme des attendus des autres cellules), η leur majorant commun (notations de l'avis ; la première formule ci-dessous est *recalculée* par `architect` en dérivant g = A (A_s − A) / A_s) :
- δg = A (1 − π) [(1 − π) η_c + π η̄], d'où |δg| ≤ η g ;
- |δ√g| ≤ η √g / 2 ;
- |δ la| ≤ η (A + z √g / 2) ≤ η u_a,
**pour tout π ∈ [0 ; 1]**. Le facteur 1 et l'échelle u_a de la quatrième ligne sont donc justifiés sans condition sur π ; le π maximal mesuré (0,049) n'est plus une condition de validité. Statut : majoration au premier ordre (exacte au premier ordre en η, non une borne d'arrondi complète).

**(d) (f) 1 de l'annotation du 29/11/2026 lu sur la base `4a552d2`.** (f) 1 demandait `git diff --stat main -- tests/reference/*.tsv` vide ; la régénération unique (R) de B43 (`4a552d2`, exécution 46318342653), postérieure à l'annotation, a changé R15 à R17 par rapport à `main`. Le critère s'entend sur la base de l'étape (4c) : `git diff --stat 4a552d2 61f1f4c -- R/ 'tests/reference/*.tsv'` est **vide** (*vérifié* le 30/11/2026), et `git diff --stat 4a552d2 499b9ef -- R/ tests/reference/` ne liste que `tests/reference/outils_reference.R` (*vérifié*).

**(e) Script de mesure : entrée propre à chaque plan.** `tests/mesures/regle_absolue_permutation.R` construit désormais chaque plan sur **sa propre entrée**, comme la batterie (`entrees_des_plans()` ; R9 sur `reference_defauts`, les autres sur `reference` ; *vérifié*, `tests/mesures/regle_absolue_permutation.R:111-114` à `499b9ef`), avec contrôle d'entrée (objet recalculé contre le fichier commité) ; changement visé par `actuary` (*rapporté*, message de `61f1f4c`). **Mesures antérieures non affectées** : elles ne portaient que sur R15 et R16, construits sur l'entrée `reference` (annotations du 26/11/2026, (c) 2 et (c) 4, et du 27/11/2026, (d)).

**Effet sur les résultats : aucun** (aucun code ni aucune référence modifiés par la présente annotation). Critère de non-régression inchangé depuis `61f1f4c` ; seule la marge documentée change (588 → 466). `CONTEXT.md` : aucun terme nouveau au titre de la présente annotation.

Issues : #385 ; #243. Décisions du mainteneur M604 (D11), M610, M623 ; visas de la session accordés a priori par le mainteneur, à valider a posteriori à la session suivante (`docs/feuille-de-route.md`, § 4, note du 30/11/2026). Avis d'`actuary` du 30/11/2026 ((a), (c), (e)). Commits `4a552d2`, `61f1f4c`. Branche `claude/lissage-consolidation-2`, PR #406.

## Annotation du 1er décembre 2026 — vocabulaire des statuts : « constat de mesure » et « constat de simulation » (#414, M640)

Rédigée par `architect-approfondi`, étape (2b) de la branche `claude/lissage-degeneres` (B45, PR brouillon #424, plan `docs/feuille-de-route.md`, § 1.48), à HEAD `ff000e7`, avant le code de l'étape (3). *Sources* : avis d'`actuary-approfondi` sur #414 (https://github.com/Gerard-Garey/outil_tables/issues/414#issuecomment-7309098030, ci-après « l'avis ») ; décision Q3 (a) du mainteneur du 01/12/2026 (M640). Les deux termes sont définis dans `CONTEXT.md` à la même date. **Rien de ce qui précède n'est réécrit** : les lignes citées se lisent avec la présente annotation. Numéros de ligne *vérifiés* par `grep -n -i 'constat de mesure\|constats\? de simulation'` à `ff000e7` ; ils sont ceux de l'avis.

**(a) Règle de lecture.** Un maximum, un minimum ou une liste d'écarts sur un ensemble fini d'entrées fixées (perturbations, permutations des lignes de l'entrée sous des graines consignées, plateformes) est un **constat de mesure** : déterministe, valable pour les conditions mesurées, sans erreur Monte-Carlo ni erreur d'estimation, borne inférieure du maximum sur toutes les entrées possibles et non borne démontrée. Le **constat de simulation** (E2.20) est réservé à l'estimation d'une propriété statistique par réplications sous une loi vraie, avec son erreur Monte-Carlo. Une permutation qui « tient lieu de changement de plateforme » n'est pas une simulation : aucune loi n'est supposée sur les entrées, rien n'est inféré sur une loi, et la cible n'est pas une permutation aléatoire (avis).

**(b) Lignes qui se lisent « constat de mesure »** (là où elles écrivent « constat de simulation ») :
1. ligne **1191** (annotation du 12/11/2026, (a) ; écart maximal 3,88e-5 sur un nombre fini de perturbations) : elle contredisait la ligne 1193 du même point, qui qualifie déjà la valeur de la classe de « constat de mesure », et le titre de l'annotation (ligne 1181) ; la contradiction est levée en faveur de la ligne 1193 ;
2. lignes **1500** et **1512** (annotation du 26/11/2026, (c) 2 et (c) 4 ; maxima sur trois, puis vingt-trois permutations) ;
3. ligne **1645** (annotation du 27/11/2026, (d) ; mesure hors CI rejouée sur vingt-trois graines) ;
4. ligne **1664** (annotation du 29/11/2026, (a) 3) : les **écarts et les marges** se lisent « constat de mesure » ; les facteurs F_P et F_D, l'expérience ulp et π maximal restent **exacts**, le facteur 16 **heuristique** ;
5. lignes **1730** et **1733** (annotation du 30/11/2026, (a) et (a) 3 ; marge 466) ; la phrase « l'erreur ne se lit pas comme une erreur d'estimation » reste vraie, et l'erreur n'est pas non plus une erreur Monte-Carlo.

**(c) Lignes qui restent « constat de simulation »** : ligne **198** (#16, constats de simulation hors références) et ligne **821** (annotation du 08/11/2026, (d) ; `tests/mesures/constat_positionnement.R`).

**(d) Ligne 341.** La remarque de vocabulaire renvoyait aux statuts de `CLAUDE.md`, « Rigueur », qui ne définit pas le terme ; elle renvoie désormais à `CONTEXT.md`, « Constat de mesure ». Sa seconde phrase (distinction d'avec le « Constat » d'un vérificateur) est inchangée et reprise par `CONTEXT.md`.

**(e) Hors du présent ADR, pour mémoire** (avis, « Harmonisation ») : commentaires de tests `tests/mesures/permutation_parametre_lissage.R:10`, `tests/mesures/regle_absolue_permutation.R:15`, `tests/reference/outils_reference.R:415` et `:427` (domaine `tests:`, *vérifiés* par `grep -n` à `ff000e7`) ; texte de statut de `segments/parametre_lissage` (`R/lissage.R:224-226`, #415 fondue dans #414 ; plateforme citée « R 4.3.3, BLAS et LAPACK 3.12.0, hors plateforme de référence », Q3 (a)), étape (3) ; documentation LaTeX, étape (7). Le statut des lignes de l'ADR 0011 n'est pas reclassé (annotation du 01/12/2026 de l'ADR 0011).

**Effet sur les résultats : aucun** (vocabulaire seul ; aucun critère, aucune tolérance, aucune marge, aucune référence modifiés). Le texte de statut de R16 change à l'étape (3), avec son propre tableau avant / après.

Issues : #414 (#415 fondue). Décisions : M639 (D1 (a), D4 (a)), M640 (Q3 (a)). Branche `claude/lissage-degeneres`, PR #424.

## Annotation du 2 décembre 2026 — étape (R1) de B46 (#430) : création de R18, régénération de R10, R13, R15 à R17 (chemin `table` seul) ; 33 clés de `TOLERANCES` nouvelles (`table/`, `fermeture/`), classe provisoire `optimisation` confirmée par constat de mesure ; `ECHELLES_ABSOLUES` inchangé ; (f) 2 de l'annotation du 26/11/2026 étendu à R18

Rédigée par `architect` (fiche de routine), à la clôture de l'étape (R1) de la branche `claude/fermeture` (B46, PR brouillon #429, plan `docs/feuille-de-route.md`, § 1.49), à HEAD `d0b9d2a`, sur l'avis d'`actuary` du 02/12/2026 sur les tolérances de R18 (Q1 à Q4). Elle écrit ce que l'ADR 0020 renvoie à la présente annotation (point 16.5, R5 ; « Conséquences », ADR 0009, point 1.3). **Rien de ce qui précède n'est réécrit.** Statuts : *rapporté* (messages des commits `a1e3677`, `3ed6d6e` et `d0b9d2a`, avis d'`actuary` du 02/12/2026, brief de la session ; non remesuré par `architect`, aucun script de mesure rejoué pendant la présente consultation) ; *vérifié* (lu ou exécuté par `architect` le 02/12/2026, commande citée).

**(a) Références.**
1. **Création de R18** (commit `d0b9d2a`). Plan : celui de R15 complété d'une fermeture de Denuit-Goderniaux (x* 80 et 82, x_max 90, x_r 86 et 88, ω 125 et 130, niveau 0,95), table finale fermée et nature `finale` de `coherence_regularite` ; entrée `reference` (`tables_reference_r8`) ; graine Monte-Carlo de R15 réemployée (`GRAINE_MONTE_CARLO_R15`, déclaration A1 ; M655, P3) (*vérifié*, `tests/reference/outils_reference.R:918-926`). Workflow « Références de non-régression », exécution **46824162007**, mode `creation`, plan R18, sur `3ed6d6e`, le 02/12/2026 à 06:23 UTC ; plateforme de référence `rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309`, R 4.3.3, BLAS et LAPACK de référence 3.10.0, un thread, Ubuntu 22.04.5, glibc 2.35 ; R1 à R17 « comparaison réussie » (*rapporté*, message de `d0b9d2a`). `tests/reference/R18.tsv` : 678 lignes, MD5 `c4df1de74aff8d1942fec69cf2220e6a`, égal au `MD5SUMS` de l'artefact (*vérifié* pour le fichier commité, `wc -l` et `md5sum` ; égalité au `MD5SUMS` *rapportée*). **Visa du mainteneur** : 01/12/2026, en séance (**M656**). R18 est retiré de `SANS_REFERENCE`, désormais vide (*vérifié*, `tests/test_reproductibilite.R:369`).
2. **Régénération de R10, R13, R15, R16 et R17** (commit `3ed6d6e`). Exécution **46823436791**, mode `regeneration`, sur `a1e3677`, le 02/12/2026 à 06:17 UTC, même plateforme ; seul change le **chemin `table`** (feuille `NULL` → table finale recopiée de la table construite, sans fermeture au plan ; D4 (a), ADR 0020) : **23 écarts de structure par plan** (la feuille `NULL` retirée, 22 chemins nouveaux), aucune grandeur `double` en écart, toutes les autres grandeurs identiques au bit près, empreintes des données identiques (*rapporté*, message de `3ed6d6e`). Rectification : le message de `3ed6d6e` écrit « 17 fichiers OK » ; l'artefact compte **18** entrées dans `MD5SUMS` (dont la R18 candidate, non recopiée), toutes vérifiées par `md5sum -c` (audit léger du 02/12/2026, constat M1 ; *vérifié* par `audit`). Visa du mainteneur : M656.
3. **Un mode par exécution.** Le script de régénération n'admet qu'un mode par exécution : (R1) s'est fait en **deux temps**. Le premier (régénération) finit en échec par la **seule règle de mode** sur R18 (« mode regeneration, plan non visé : fichier commité absent »), les cinq plans régénérés étant « comparaison en écart ; admis oui » ; le second (création de R18) part du commit des cinq références régénérées. L'échec du premier temps est attendu et sans effet sur les fichiers recopiés (*rapporté*, message de `3ed6d6e`). Aucun changement de la règle de mode n'est proposé : deux natures de changement, deux exécutions, deux commits, chacun avec son tableau avant / après.

**(b) Clés nouvelles de `TOLERANCES`** (point 3.4 ; *vérifiées*, `source("tests/reference/outils_reference.R")` puis `table(as.character(TOLERANCES))` et filtrage des noms par préfixe, le 02/12/2026 à `d0b9d2a` ; déclaration `tests/reference/outils_reference.R:421-456`).
1. **`table/`** (4 clés) : `table/valeurs/qx`, `table/valeurs/intensite` et `table/zone_fermee/l_fin_sur_l_raccordement` en classe `optimisation` (1e-3) ; `table/sorties/pas` exacte (pas déclaré de la sortie).
2. **`fermeture/`** (29 clés) : **11 exactes** (paramètres déclarés et leurs échos : `niveau`, `age_raccordement`, `age_fin_table`, `age_min_ajustement`, `age_max_ajustement`, sous `parametres/` et en écho, plus `parametres/plage_table_construite`) ; **3 en 1e-14** (expositions recopiées ou sommées : `resultat/segments/exposition_au_dela_fin_table`, `resultat/observations_ages/exposition_centrale` et `exposition_initiale`, comme `exposition/resultat/exposition/exposition_centrale`) ; **15 en `optimisation`** (grandeurs calculées sur la table construite, lissée sous R18 : `c_estime`, `r2_centre`, `q_raccordement`, `q_avant_raccordement`, `discontinuite`, `ages_fermes/qx`, les trois colonnes de `remplacement`, `attendus` et `rapport_oa` des observations par âge et par groupe, `borne_inf`, `borne_sup`). Les décès restent en `integer`, sans clé (point 9.6).
3. **Décompte actuel : 229 clés** — exacte 75, 1e-14 42, 1e-12 75, 1e-10 8, `optimisation` 29 (*vérifié*, même commande). Les 33 clés de (b) 1 et (b) 2 sont nouvelles à #430 (exacte 12, 1e-14 3, `optimisation` 18) ; hors `table/` et `fermeture/`, 196 clés (exacte 63, 1e-14 39, 1e-12 75, 1e-10 8, `optimisation` 11, toutes sous `lissage/`) (*vérifié*, même commande, décompte par préfixe).
4. **Relâchement pour les tables finales tirées d'un positionnement** (ADR 0020, point 16.5, R5) : `table/valeurs/qx` est en `optimisation`, la plus large des classes des producteurs, alors que `positionnement/resultat/table_positionnee/qx` est en 1e-12 ; dans R10 et R13, la table finale est donc comparée plus largement que la table positionnée qu'elle recopie. Le relâchement est acceptable : l'identité de la recopie (ADR 0020, point 2.3 (vii)) est contrôlée par le code, et le chemin du producteur garde sa classe, de sorte qu'un écart de la table positionnée au-delà de 1e-12 reste détecté sur son propre chemin.

**(c) Classe provisoire `optimisation` confirmée** (annotation du 12/11/2026, (a) : protocole de la classe ; *rapporté*, message de `a1e3677` et avis d'`actuary` du 02/12/2026). Mesure `LC_ALL=C.UTF-8 Rscript tests/mesures/tolerance_optimisation.R R18`, cinq perturbations de l'ordre de l'arrondi : h × (1 ± 2⁻⁵²), niveau de la fermeture × (1 ± 2⁻⁵²), une permutation des lignes (graine 22028709). **Écart relatif maximal des 18 clés provisoires** (3 de `table/`, 15 de `fermeture/resultat/`) : **2,84e-13**, atteint par `table/zone_fermee/l_fin_sur_l_raccordement` sous h × (1 − 2⁻⁵²) ; seuil d'arrêt de 1e-4 non atteint ; la classe 1e-3 est **confirmée**.
1. **La classe mesurée (1e-11, soit l'écart maximal × 10 arrondi à la classe supérieure) n'est pas retenue** : la classe se fixe par clé et une seule classe `optimisation` est admise (annotation du 12/11/2026) ; `table/valeurs/qx` est en `optimisation` par décision (R5) et `table/valeurs/intensite` n'est **jamais plus stricte** que `qx` (ADR 0020, point 16.5) ; les grandeurs de `fermeture/resultat/` dépendent de la table lissée, elle-même en `optimisation`.
2. **Réserve** (avis d'`actuary`, Q2) : un écart relatif de 1e-3 est **peu discriminant pour `r2_centre`**, proche de 1 sur certains jeux (0,3475 et 0,4524 sur R18, *rapporté*, mais non borné en général). La force de détection d'une régression de la fermeture ne vient pas de la référence : elle vient des **tests unitaires** (`tests/unitaires/test_fermeture.R`) et de la **contre-vérification hors CI** (ELT, M655, P4).

**(d) `ECHELLES_ABSOLUES` inchangé** (*vérifié*, dix lignes, `tests/reference/outils_reference.R:501` et suivantes ; marges *rapportées*, message de `a1e3677`). Les lignes de nature `finale` de `coherence_regularite` (`ages/delta1`, `ages/delta2`, `ordre_segments/ecart`) sont couvertes par les lignes existantes (classes `abs_1e-12`, facteurs 2, 4, 2), déclaration valide. Mesure `LC_ALL=C.UTF-8 Rscript tests/mesures/regle_absolue_permutation.R 430`, vingt-trois permutations sur R18 : **marges 33, 598 et 24** (sur la zone fermée seule : 979, 2950 et 67), toutes au moins égales à 10 (seuil de réexamen, annotation du 26/11/2026, (c) 5). Aucune ligne nouvelle.

**(e) Extension de (f) 2 de l'annotation du 26/11/2026 : `CONSTATS_HORS_PLATEFORME` porte R18** (commit `d0b9d2a` ; *vérifié*, `tests/reference/outils_reference.R:560-567` : 30 lignes, R15 4, R16 11, R17 11, R18 4). Les quatre lignes de R18 sont les **quatre recopies de q** (`CHEMINS_RECOPIES_Q`, vecteur partagé avec R15 : `coherence_regularite/resultat/ages/qx`, `ordre_segments/g_superieure`, `ordre_segments/g_inferieure`, `validation/resultat/cellules/qx_table`), **même motif que R15** : recopies, en classe exacte, du q de la table lissée, chemin comparé en classe `optimisation` dont la valeur varie sous permutation des lignes hors plateforme de référence (annotation du 26/11/2026, (f) 2). La mesure de (d), en régime strict, met R18 en écart sur ces quatre chemins et eux seuls, comme R15 (*rapporté*). Les **résidus de la validation restent exclus** du constat (annotation du 29/11/2026, (e) 3 ; (i) 2 de l'annotation du 26/11/2026 ; #385) : ils sont comparés par la règle absolue. Avis d'`actuary` du 02/12/2026, Q1.

**(f) Classe exacte des recopies de q étendue aux lignes `finale`.** Dans `coherence_regularite`, les lignes de nature `finale` recopient le q de la table finale sans opération, comme les lignes de la table construite recopient celui de la table évaluée : la clé exacte existante (`coherence_regularite/resultat/ages/qx`, et `ordre_segments/g_superieure`, `g_inferieure` ; `tests/reference/outils_reference.R:398-400`, *vérifié*) s'applique telle quelle, par le même argument que les différences `delta` de (d), couvertes sans ligne nouvelle. **Aucune clé nouvelle.**

**(g) Statut.** Les écarts de (c) et les marges de (d) sont des **constats de mesure** (annotation du 01/12/2026, (a)) obtenus **hors plateforme de référence** (R 4.3.3, BLAS et LAPACK de référence 3.12.0, un thread), non des bornes démontrées ; commandes : `LC_ALL=C.UTF-8 Rscript tests/mesures/tolerance_optimisation.R R18` et `LC_ALL=C.UTF-8 Rscript tests/mesures/regle_absolue_permutation.R 430`, sorties citées au message de `a1e3677`.

**(h) Graines** (`tests/controles/graines_admises.csv`, commit `a1e3677` ; *vérifié* par `grep -n '22028709\|R18'`). 22028709 : permutation des lignes du plan R18 dans la mesure de la classe `optimisation`, réserve k = 7 de la plage de B19 ; motifs des graines **22028701 à 22028730** étendus à R18 (mesure hors CI de la règle absolue, mode 430). Aucune graine nouvelle hors plage.

**Effet sur les résultats** : celui des commits `3ed6d6e` (tables finales de R10, R13, R15 à R17 ajoutées, valeurs identiques) et `d0b9d2a` (R18 créée), visés par le mainteneur (M656) ; la présente annotation ne modifie ni code ni référence. **Contrat partagé touché** : critère de non-régression (`docs/agents/routage.md`, § 4.2), par les 33 clés de (b) et l'extension de (e). `CONTEXT.md` : aucun terme nouveau.

Issues : #430 ; #243, #385. Décisions du mainteneur M652 (R5), M655 (P3, P4), M656. Avis d'`actuary` du 02/12/2026 (Q1 à Q4). Commits `dcbc41c`, `a1e3677`, `3ed6d6e`, `d0b9d2a`. Branche `claude/fermeture`, PR #429.

## Annotation du 2 décembre 2026 (seconde) — point 4.3 : extension d'un plan de référence existant sous le même identifiant, imposée par la grammaire du plan (M667 ; #432)

Rédigée par `architect` à l'étape (4) de la branche `claude/fermeture` (B46, PR brouillon #429, plan `docs/feuille-de-route.md`, § 1.49), à HEAD `14cdd8f`, sur la décision du mainteneur du 02/12/2026 (**M667**, réponse donnée en séance à la question Q6 de la spécification de #432 par `actuary-approfondi`, https://github.com/Gerard-Garey/outil_tables/issues/432#issuecomment-7344943365 ; *rapportée* par la session). **Rien de ce qui précède n'est réécrit.**

**(a) Exception au point 4.3.** La phrase « Un identifiant n'est jamais réemployé : un plan modifié reçoit un nouvel identifiant et l'ancien fichier est retiré dans le même commit » admet une exception : un plan existant est **étendu sous son identifiant** quand les quatre conditions suivantes sont réunies :
1. l'extension est imposée par un changement de la grammaire du plan (paramètre devenu requis pour une étape déjà présente), sans retrait ni changement de valeur d'un paramètre existant ;
2. les chemins `table/` et ceux des autres étapes restent identiques ; les seuls changements portent sur `fiche/plan/` de l'étape concernée, sur les restitutions de cette étape et sur les empreintes ;
3. la transition est déclarée dans `TRANSITIONS_EN_COURS` (point 9.5, troisième annotation du 19/10/2026), et la régénération porte son tableau avant / après et son visa ;
4. le mainteneur l'a décidé : ici **M667**, par lequel il a choisi le 02/12/2026 la transition déclarée puis la régénération de R18 à (R2), c'est-à-dire R18 gardée sous son identifiant.

Hors de ces conditions, le point 4.3 tient.

**(b) Motifs.**
- L'objet de la règle est tenu : un identifiant ne change pas en silence ce qu'il couvre (point 1.3 : un plan modifié est détecté comme écart exact). La couverture de R18 (jeu et graine de R15, lissage puis Denuit-Goderniaux, nature `finale` de `coherence_regularite`) est inchangée.
- La continuité de la preuve est gardée : la protection « seul écart » de R18 joue entre le commit de #432 et la régénération, et le tableau avant / après compare R18 chemin par chemin. Un nouvel identifiant aurait laissé le plan étendu sans référence jusqu'à (R2), puis fait de (R2) une création sans « avant ».
- Sinon, chaque paramètre devenu requis renommerait toutes les références qui portent l'étape, sans information de plus.

**(c) Premier cas : R18, à #432** (ADR 0020, troisième annotation du 02/12/2026, (g) et (h)). Le plan de R18 reçoit les paramètres requis de la sensibilité (M663) et de la variante (M662) ; R18 est régénérée à (R2) de B46, avec la création de R19. C'est la première extension d'un plan de référence dans l'histoire visible du dépôt (*vérifié* dans la limite du clone superficiel, racine `940b041` : lignes `fiche/plan` des `.tsv` modifiées seulement à la création de R18, `d0b9d2a` ; *non vérifié* avant).

**Effet sur les résultats** : aucun par la présente annotation. **Contrat partagé touché** : critère de non-régression (`docs/agents/routage.md`, § 4.2). `CONTEXT.md`, « Plan de référence », est précisé dans le même passage.

## Annotation du 2 décembre 2026 (troisième) — étape (R2) de B46 (#431, #432, #433) : régénération de R18, création de R19 et de R20 ; `CONSTATS_HORS_PLATEFORME` étendu à R19 et R20 ; ligne `fermeture/resultat/sensibilite/ecart` d'`ECHELLES_ABSOLUES` (onze lignes) ; `fermeture/resultat/ajustement_ages/exposition_centrale` de 1e-14 à 1e-12 ; classes provisoires de #431, #432 et #433 définitives

Rédigée par `architect` (fiche de routine), à la clôture de l'étape (R2) de la branche `claude/fermeture` (B46, PR brouillon #429, plan `docs/feuille-de-route.md`, § 1.49), à HEAD `a65b850`, sur l'avis d'`actuary` du 02/12/2026 (mesures de `caebf60`, vingt-trois permutations) et les décisions du mainteneur du 02/12/2026 (**M670**, **M671**). Elle écrit ce que renvoient à « l'annotation de l'ADR 0009 de (R2) » l'annotation du 02/12/2026 ((R1)), les messages de `caebf60`, `0a653d7` et `a65b850`, et les commentaires de `tests/reference/outils_reference.R` (« annotation de l'ADR 0009 à venir »). **Rien de ce qui précède n'est réécrit.** Statuts : *rapporté* (messages des commits `caebf60`, `0a653d7` et `a65b850`, avis d'`actuary` du 02/12/2026, brief de la session ; non remesuré par `architect`, aucun script de mesure rejoué pendant la présente consultation) ; *vérifié* (lu ou exécuté par `architect` le 02/12/2026 à `a65b850`, commande citée).

**(a) Références.**
1. **Régénération de R18** (commit `0a653d7`). Workflow « Références de non-régression », exécution **46939815716**, mode `regeneration`, plan R18, sur `caebf60`, le 02/12/2026 à 18:25 UTC ; plateforme de référence `rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309`, R 4.3.3, BLAS et LAPACK de référence 3.10.0, un thread, Ubuntu 22.04.5 ; `MD5SUMS` de l'artefact vérifié (20 fichiers) ; R1 à R17 « comparaison réussie ; admis oui » ; R18 « comparaison en écart ; admis oui » : 55 écarts de structure et une grandeur en écart (`statuts/@lignes`, 11 → 17), conformes au relevé de l'étape (4) (plan étendu sous son identifiant, seconde annotation du 02/12/2026, point 4.3 ; restitutions de la sensibilité, #432) ; `table/` et les 634 autres grandeurs identiques au bit près (*rapporté*, message de `0a653d7`). `tests/reference/R18.tsv` : MD5 `cc0eeb7bb2c3b42ebcb8ed7e1d7996bf` (*vérifié*, `md5sum` ; égalité au `MD5SUMS` de l'artefact *rapportée*). **La transition `#432` est close** dans le même commit : `TRANSITIONS_EN_COURS` vaut `list()` (*vérifié*, `tests/test_reproductibilite.R:493`).
2. **Un mode par exécution, deux temps**, comme au premier temps de (R1) (`3ed6d6e` ; annotation du 02/12/2026, (a) 3) : le job de 46939815716 finit en échec par la **seule règle de mode** sur R19 et R20 (« mode regeneration, plan non visé : fichier commité absent ») ; échec attendu, sans effet sur le fichier recopié (*rapporté*). Aucun changement de la règle de mode.
3. **Création de R19 et de R20** (commit `a65b850`). Exécution **46941375623**, mode `creation`, plans R19 et R20, sur `0a653d7`, le 02/12/2026 à 18:33 UTC, même plateforme ; **job en succès** ; R1 à R18 « comparaison réussie ; admis oui » ; corps identiques, hors lignes « # », au relevé local (*rapporté*). R19 : plan de R15 avec une fermeture de Kannisto K2 et la sensibilité (#431, #432) ; R20 : procédure de type Coale-Kisker et sensibilité (#433). MD5 `cf7f98799124a416598d51c2590cc5fe` (R19) et `98ef81e3710e27a61b4199b64fe43b4a` (R20) ; 720 et 706 lignes hors lignes « # » (*vérifiés*, `md5sum`, `grep -vc '^#'`). **`SANS_REFERENCE` est vidé** (*vérifié*, `tests/test_reproductibilite.R:379`). **Visa du mainteneur** du 02/12/2026, tables finales de R19 et R20 comprises (**M670**).

**(b) `CONSTATS_HORS_PLATEFORME` étendu à R19 et R20** (extension de (f) 2 de l'annotation du 26/11/2026, après celle de (R1), (e)). Les quatre lignes de chacun des deux plans sont les **quatre recopies de q** (`CHEMINS_RECOPIES_Q`, vecteur partagé avec R15 et R18), même motif. **38 lignes** : R15 4, R16 11, R17 11, R18 4, R19 4, R20 4 (*vérifié*, `source("tests/reference/outils_reference.R")` puis `table(CONSTATS_HORS_PLATEFORME$plan)` ; déclaration `tests/reference/outils_reference.R:672`). Mesure (*rapportée*, message de `caebf60` et de `a65b850`) : `LC_ALL=C.UTF-8 Rscript tests/mesures/regle_absolue_permutation.R 431 | 433`, vingt-trois permutations : en régime strict, les quatre recopies de q, **et elles seules**, en écart, sur R19 comme sur R20 ; aucun écart en régime de constat ; condition de cause 23 / 23. **La question Q6 de #431** (lignes de R19 au constat) est **tranchée par cette mesure de permutation**, sur l'avis d'`actuary` du 02/12/2026. Les résidus de la validation restent hors du constat (annotation du 29/11/2026, (e) 3).

**(c) Changement du critère (a) : ligne `fermeture/resultat/sensibilite/ecart` d'`ECHELLES_ABSOLUES`** (points 3.4 et 9.3 ; avis d'`actuary` du 02/12/2026 ; **visa du mainteneur du 02/12/2026, M671**).
1. **Déclaration** (*vérifiée*, `tests/reference/outils_reference.R:606-622`, impression de `ECHELLES_ABSOLUES`) : `cle` `fermeture/resultat/sensibilite/ecart`, `selection` `NA`, `echelle` `valeur_table_finale` (colonne sœur : espérance de vie ou facteur de rente de la table finale), `facteur` 2, `classe` `abs_1e-12`.
2. **Motif** : `ecart` = valeur de la variante − `valeur_table_finale` est la **différence de deux grandeurs voisines** ; la règle relative 3.3 n'en suit pas l'annulation (annotation du 26/11/2026, (a) 1 et (a) 2). Mesure (*rapportée*, `caebf60`) : écart relatif sous perturbation jusqu'à 1,38e-07 sous R19 (avis d'`actuary`, vingt-trois permutations), pour un écart absolu de l'ordre d'un ulp de la valeur. Facteur 2 : somme des valeurs absolues des coefficients d'une différence de deux opérandes de l'ordre de S (annotation du 26/11/2026, (c) 1).
3. **Marges** sur vingt-trois permutations, contre les fichiers commités (*rapportées*, message de `a65b850` : max |a − b| / S) : **R18 31** (6,5e-14), **R19 1499** (1,33e-15), **R20 88** (2,26e-14) ; toutes au moins égales à 10 (annotation du 26/11/2026, (c) 5). Classe : 10 × 6,5e-14 / 2 = 3,3e-13, d'où `abs_1e-12` par la règle de (c) 3 de l'annotation du 26/11/2026 (*recalculé*).
4. **`TOLERANCES`** : la clé y garde **1e-3** (`optimisation`), pour la complétude du point 3.4, **jamais comme repli** pour un élément couvert (annotation du 26/11/2026, (b) 3) (*vérifié*, `tests/reference/outils_reference.R:549`).
5. **Effet sur le critère : mixte, en bandes**, comme le (e) de l'annotation du 26/11/2026. Avant : 1e-3 · |a| en relatif, à signe égal ; après : 2e-12 · `valeur_table_finale` en absolu, quels que soient les signes. Le critère devient **plus strict** pour |écart| > 2e-9 · `valeur_table_finale`, **plus large en dessous**, y compris pour les **lignes « table finale », nulles par construction** (variante égale à la table finale), jugées jusqu'ici au bit près (*recalculé*). Ces lignes sont 40 par plan, sur 200 (R18, R20) et 160 (R19) ; `valeur_table_finale` y est strictement positive, au moins 1,45 (*vérifié*, `lire_reference()` sur `tests/reference/R1{8,9}.tsv` et `R20.tsv`, décompte de `ecart == 0` et minimum de `valeur_table_finale`).
6. **Invariant (vi) amendé** : `ECHELLES_ABSOLUES` compte **onze lignes** ; facteurs, dans l'ordre des onze clés : 1, 120, 1, 2, 4, 2, 1, 6, 6, 1, 2 ; classes : `abs_1e-10` pour les trois premières et les septième à dixième, `abs_1e-12` pour `delta1`, `delta2`, `ordre_segments/ecart` et `sensibilite/ecart` ; `CLASSES_ABSOLUES` inchangé (deux classes) (*vérifié*, impression de `ECHELLES_ABSOLUES` ; test `tests/test_reproductibilite.R:1184-1193`). Les mentions « dix lignes » de l'annotation du 29/11/2026, (b) 5, et de l'annotation du 02/12/2026 ((R1)), (d), sont **historiques** : elles se lisent « onze lignes » à compter de `a65b850`.

**(d) Changement du critère (b) : `fermeture/resultat/ajustement_ages/exposition_centrale` de 1e-14 à 1e-12** (point 9.3 ; avis d'`actuary` du 02/12/2026 ; **visa du mainteneur du 02/12/2026, M671**).
1. **Motif** : somme dont la valeur dépend de l'ordre des lignes. Écart relatif maximal sur vingt-trois permutations : **2,89e-15** (avis d'`actuary` ; 2,83e-15 par la mesure du codeur) (*rapportés*) ; marge **3,5** à 1e-14, sous la règle des dix fois (troisième annotation du 11/11/2026, (b)) ; **346** à 1e-12 (*recalculés*). **1e-13 n'est pas une classe admise** (`CLASSES_TOLERANCE`, cinq classes).
2. **Clés voisines gardées à 1e-14, à marge mince, à suivre** : `fermeture/resultat/observations_ages/exposition_centrale` (marge 11,3) et `fermeture/resultat/segments/exposition_ajustement` (15) (*rapportées* ; classes *vérifiées*, `tests/reference/outils_reference.R:471` et `:475`). Une marge inférieure à 10 les rouvre par annotation.
3. **Décompte de `TOLERANCES`** : **291 clés** — exacte 100, 1e-14 43, 1e-12 78, 1e-10 8, `optimisation` 62 (*vérifié*, `table(as.character(TOLERANCES))`) ; par rapport à `19ad222`, 1e-14 44 → 43 et 1e-12 77 → 78 (*rapporté*, message de `a65b850`).

**(e) Conditions de réexamen** (avis d'`actuary` du 02/12/2026), en plus de (c) 5 de l'annotation du 26/11/2026 :
1. `fermeture/resultat/sensibilite/ecart_relatif` ou `part_zone_fermee` non nuls sous 1e-11, ou une marge inférieure à 10 sous perturbation : **extension de la grammaire d'`ECHELLES_ABSOLUES`** (échelle unité), par issue ;
2. |`courbure`| (procédure de type Coale-Kisker, #433) inférieure à 1e-10, ou une marge inférieure à 10 : réexamen de sa classe ;
3. `valeur_table_finale` nulle (âge de sensibilité ω − 1) : **déclaration d'échelle invalide, échec explicite** (invariants (vii) et (viii) de l'annotation du 26/11/2026, (b) 5), jamais un repli.

**(f) Classes définitives** (annotation du 12/11/2026, (a) : protocole de la classe `optimisation` ; *rapporté*, message de `caebf60` et avis d'`actuary`). Les **17 clés de #431**, les **9 de la sensibilité (#432)** et les **17 de #433** (10 exactes, 7 en `optimisation`, 1e-3) **ne sont plus provisoires**. Mesure `LC_ALL=C.UTF-8 Rscript tests/mesures/tolerance_optimisation.R R18 | R19 | R20` : écart relatif maximal des clés de la classe `optimisation` 4,56e-13 (R18), 2,54e-13 pour #431 sous R19, 4,46e-14 pour #433 sous R20 (`courbure` ; 8,57e-14 sur vingt-trois permutations selon l'avis d'`actuary`) ; hors `sensibilite/ecart` et `ecart_relatif` (annulation, (c)), seuil d'arrêt de 1e-4 non atteint. Comme en (R1), (c) 1, la classe mesurée n'est pas retenue en lieu de 1e-3 : une seule classe `optimisation` est admise.

**(g) Protocole de `tests/mesures/tolerance_optimisation.R`** (*rapporté*, `caebf60` ; avis d'`actuary`).
1. La perturbation **(viii)**, m_{x_T} × (1 ± 2⁻⁵²), est **gardée** pour tout plan de type Coale-Kisker : elle sollicite la dépendance à m_{x_T} ; la recopie `segments/force_terminale` est exclue de sa lecture.
2. Le **contrôle par propriété de `age_troncature_serie`** (séries de Kannisto non tronquées : T identique sous chaque perturbation, `majorant_reste_relatif` ≤ 2⁻⁵², rapport majorant / 2⁻⁵² entre 0,43 et 0,63) est ajouté. La minimalité de T reste hors de ce contrôle : #439 (M672).

**(h) Rejeu (h) 5 de `tests/mesures/regle_absolue_permutation.R`** (annotation du 26/11/2026, (h) 5). Dans les modes 430, 431 et 433, l'objet nominal est **le fichier commité** quand il existe, avec un **contrôle d'entrée** (objet recalculé contre le fichier commité) (`a65b850` ; *vérifié*, `tests/mesures/regle_absolue_permutation.R:29`, `:97-99`, `:182-187`). Ce choix est **soumis à la validation d'`actuary` à l'étape (7)** de B46. Réserve : un contrôle d'entrée en échec **n'arrête pas le script** (constat mineur M1 de l'audit léger de `a65b850`, comportement antérieur pour R15 et R16, étendu ; reporté) (*rapporté*).

**(i) Décompte de la batterie de reproductibilité.** Il dépend de la locale : T1 est sauté hors UTF-8 (*rapporté*, réserve de l'audit léger de `caebf60`), d'où 773 contre 774 dans le message de `caebf60`, avant la clôture de la transition `#432`. À `a65b850` : **773 tests en C.UTF-8, 0 échec, 0 échec attendu, 0 succès inattendu** (R19 720 / 0 / 0 / 0, R20 706 / 0 / 0 / 0) (*rapporté*, message de `a65b850`, hors plateforme de référence).

**(j) Statut.** Écarts et marges de (b) à (f) : **constats de mesure** (annotation du 01/12/2026), obtenus **hors plateforme de référence** (R 4.3.3, BLAS de référence, LAPACK 3.12.0, un thread), non des bornes démontrées.

**Effet sur les résultats** : celui des commits `0a653d7` (R18 régénérée, table finale et verdicts inchangés) et `a65b850` (R19 et R20 créées), visés par le mainteneur (M670) ; les deux changements du critère de (c) et (d) ne changent aucun résultat du moteur ni aucune référence (M671). La présente annotation ne modifie ni code ni référence. **Contrat partagé touché** : critère de non-régression (`docs/agents/routage.md`, § 4.2), par (b), (c) et (d). `CONTEXT.md` : aucun terme nouveau.

Issues : #431, #432, #433 ; #243, #385 ; #438, #439 (M672). Décisions du mainteneur M659, M667, M670, M671, M672. Avis d'`actuary` du 02/12/2026. Commits `caebf60`, `0a653d7`, `a65b850`. Branche `claude/fermeture`, PR #429.

## Annotation du 2 décembre 2026 (quatrième) — lecture de la condition de réexamen (e) 1 de la troisième annotation du 02/12/2026 (« non nuls sous 1e-11 ») (D3 de l'étape (7) de B46, M675)

Rédigée par `architect` (fiche de routine), à l'étape (7) de la branche `claude/fermeture` (B46, PR brouillon #429), à HEAD `f849f8c`, sur la discordance D3 relevée par les validations de l'étape (7) et la lecture d'`actuary-approfondi` du 02/12/2026 (*rapportée* par la session). **La troisième annotation du 02/12/2026 n'est pas réécrite** ; la présente annotation en fixe la lecture.

(a) **Lecture.** La condition (e) 1 de la troisième annotation du 02/12/2026, « `fermeture/resultat/sensibilite/ecart_relatif` ou `part_zone_fermee` non nuls sous 1e-11 », se lit : **un élément de `ecart_relatif` ou de `part_zone_fermee` non nul et de valeur absolue strictement inférieure à 1e-11 dans un plan de référence**. Motif : en deçà, la règle relative 3.3 ne suivrait plus l'arrondi de la différence dont l'élément est tiré (même motif que la ligne `sensibilite/ecart` d'`ECHELLES_ABSOLUES`, troisième annotation, (c) 2). Les éléments **nuls** (lignes « table finale », variante égale à la table finale) n'entrent pas dans la condition. Le second membre de (e) 1 (marge inférieure à 10 sous perturbation) et la suite prévue (extension de la grammaire d'`ECHELLES_ABSOLUES`, échelle unité, par issue) sont inchangés.

(b) **Mesure** (*vérifiée* par `architect` le 02/12/2026 à `f849f8c`, lecture des lignes `etapes/fermeture/resultat/sensibilite/ecart_relatif` et `…/part_zone_fermee` de `tests/reference/R18.tsv`, `R19.tsv` et `R20.tsv`, `grep -P` puis `awk` : plus petite valeur absolue non nulle et nombre d'éléments non nuls de valeur absolue inférieure à 1e-11). Aucun cas : 0 élément dans les six vecteurs. Plus petits `ecart_relatif` non nuls : 3,92e-3 (R18), **1,35e-9** (R19), **3,21e-10** (R20) ; plus petites `part_zone_fermee` non nulles : 5,19e-2 (R18), 6,35e-2 (R19), 5,80e-2 (R20). Ces valeurs concordent avec celles d'`actuary-approfondi` (1,35e-9 pour R19, 3,21e-10 pour R20, *rapportées*). La condition n'est pas déclenchée ; la classe des deux clés est inchangée.

**Effet sur les résultats** : aucun ; ni code ni référence modifiés. **Contrat partagé** : lecture d'une condition du critère de non-régression, sans changement du critère. `CONTEXT.md` : aucun terme nouveau.

Issues : #432, #433. Décisions du mainteneur : M671 ; M675 (visa accordé a priori pour la session, à valider a posteriori). Branche `claude/fermeture`, PR #429.
