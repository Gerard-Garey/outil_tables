---
status: accepted
date: 2026-12-30
---

# Suivi d'expérience (E2.18) : point d'entrée `suivre_experience()`, table suivie reçue en `table_reference` ou en objet `construction`, objet `suivi`, fiche de suivi ; rapport figé et rejeu par les fonctions existantes

**Résumé.** (1) Un seul export nouveau : `suivre_experience(donnees, roles, plan, provenance, tables_reference, construction)`, dans l'orchestration. Il exécute un **plan de suivi** d'un bloc et rend un objet de classe `suivi`. (2) La **table suivie** entre sous deux formes, jamais en fichier : un objet `table_reference`, ou l'objet `construction` qui l'a produite. Deux adapters les ramènent à une forme interne commune. (3) Une construction faite sous une **version de fiche antérieure** reste suivie tant que les chemins lus n'ont changé ni de structure ni de sens : liste fermée de versions, liste fermée de chemins, intégrité puis forme contrôlées avant lecture. (4) Le calcul est dans `validation`, sur les briques de la validation ; `construire_table()` n'est ni appelée, ni modifiée. (5) Les refus de la validation deviennent, pour le suivi seul, des **décomptes** de cellules non comparées, donnés pour chaque table. (6) La fiche de suivi a sa propre version. `ecrire_fiche()`, `lire_fiche()`, `rejouer_fiche()` et `ecrire_rapport()` servent les deux natures d'objet : aucun autre export. (7) Aucun module nouveau, aucun fichier nouveau sous `R/`. (8) L'axe de génération et une table par sexe sont prévus dans les formes, et codés avec #663.

*Proposé par `architect-approfondi` le 30/12/2026, à l'étape (0″) de `claude/suivi-experience` (B78, PR brouillon #665, tête `36237a8`), sur Fable (consultation 1/3 de la branche ; `docs/agents/routage.md`, § 4.1, cas 3). Aucun code de #658 à #661 n'a été écrit avant l'acceptation.*

***Statut : proposé (30/12/2026) ; accepté le même jour (M1304 à M1308), voir « Acceptation » ci-dessous.*** *Examiné au fond par `actuary-approfondi` le même jour : validé avec corrections, intégrées au texte par `architect-approfondi` (Opus) ; voir « Examen de fond », en fin d'ADR.*

***Acceptation du 30/12/2026 (M1304 à M1308).*** *Accepté par le mainteneur dans l'état de `647c6dc`, avec les annotations des ADR 0004, 0006, 0007, 0009, 0011, 0012, 0015, 0020 et 0025 : réponses aux questionnaires de la session (*rapportées*), toutes conformes aux recommandations. **P1** : M1304 ; **P2** : M1305 ; **P3** : M1306 ; **P4** : M1307 ; **P5** : M1308. Consignée par `architect-approfondi` (Opus, sans Fable). Seules les mentions d'attente du corps sont levées ; aucune règle ne change.*

*Sources. Mandat : `docs/feuille-de-route.md`, § 1.81. Spécification d'`actuary-approfondi`, `docs/recherche/2026-12-30-suivi-experience-specification-actuary.md` (« la spécification »), qui **fait foi sur le fond**, sauf au point 5.4, qui la corrige : formules, statuts, textes des refus et des mentions ne sont pas recopiés ici. Lecture des textes : `…-textes-regulatory.md` (exigences XS). Avis d'`actuary-approfondi` sur les mentions : `…-notice-avis-actuary.md`. Avis de fond sur le présent ADR : `…-adr0029-avis-actuary.md` (« l'avis »). Décisions M1289 à M1294 et M1299 à M1303, non rouvertes. Issues #658 à #663. Noms de fonctions, de constantes et de colonnes **indicatifs** ; sont **fixés** : la signature, la classe `suivi`, les champs de premier et de second niveau de l'objet, les champs du plan et leurs valeurs, les codes de refus et d'avertissement. Renvois au code relevés à `36237a8` ; le nom de l'objet fait foi.*

*Mesures propres à cet ADR (R 4.3.3, package installé depuis l'arbre de `36237a8`, hôte de session, hors plateforme de référence ; scripts au bloc-notes de la session, non versés ; graines 22 710 001 et 22 710 002) :*
- ***A, construction ancienne.** Objet du plan de R25 produit par le code de `5438e3d` (13/12/2026, `VERSION_FICHE` 7), sauvé puis relu sous le code courant. `ecrire_rapport()`, `ecrire_table_finale()` et `rejouer_fiche()` le refusent : `version_fiche_non_admise`. `lire_fiche()` relit le texte de sa fiche. L'empreinte du résultat recalculée par le code courant est égale à celle de l'objet. Sur 25 chemins que lirait l'adapter du point 2, 24 ont la même forme dans les deux versions ; `table/ponderation` est absent de l'objet ancien. Un objet courant relu par `readRDS()` passe.*
- ***B, étapes.** Sur le plan de R8 mis par année : `controler_plan_roles()` puis `executer_etape()` pour `donnees` et `exposition`, sans `construire_table()`, rendent deux étapes `identical()` à celles de la construction.*
- ***C, cas commun** (un seul jeu ; ordre des sommes : point 5.5)**.** Même plan. Cellules formées par `apparier_table(refuser_sans_valeur = FALSE)` sur l'étendue des âges exposés (20 à 94 ; table de 20 à 90), puis `attendus_cellules()` sur les cellules à valeur. Attendus et états `identical()` à ceux de l'étape `validation`. Attendus du global et des dix lignes par année `identical()`, sommés dans l'ordre de la grille ; bornes `identical()` ; écart relatif nul avec `poisson.test()`. 80 cellules sans valeur de table, 20 décès, exposition 123,5 ; décès : 4 228 reçus = 4 208 comparés + 20 non comparés.*
- ***R, refus d'aujourd'hui.** `attendus_cellules()` refuse q = 1 exposé (`taux_table_egal_un`) et rend l'état `evenement_sous_taux_nul` pour un décès sous q = 0. Une plage plus large que la table : `plage_ages_hors_table`. TGH05 : `table_generation_non_admise`. L'étape « suivi » est inconnue des briques (erreur de programmation). `ecrire_rapport()` refuse un objet d'une autre classe (`rapport_objet_invalide`) ; `rejouer_fiche()` refuse une fiche sans `version_fiche` (`fiche_non_conforme`) ; `ecrire_fiche()` et `lire_fiche()` écrivent et relisent une liste sans ce champ.*
- ***O, objet `construction`.** R25 pèse 10,8 Mo, dont 10,4 sous `etapes/donnees` (copie des lignes et observations) ; 107 Mo à 10⁶ têtes, 321 Mo à 3·10⁶. `x$table$valeurs` ne porte pas la table avant marge : elle est dans `etapes/marge/resultat/valeurs_marge` (`qx_avant`), alignée ligne à ligne sur `valeurs` (R25, R26, R36). `table/ponderation` est une liste sur R33, `NULL` ailleurs. États des âges : `estimee`, `remplacee`, `extrapolee`, `fin_de_table`.*
- ***V, volume*** *(jeu simulé, 10 ans, exposition par année, deux sexes ; durée et pic de mémoire de `construire_table()` réduite aux étapes `donnees` et `exposition`) :*

| Têtes | Sans clé de génération | Année de naissance en clé de segment | Table d'exposition | Grille `grille_plage()` |
|---|---|---|---|---|
| 10⁶ | 9,4 s ; 1,46 Go | 9,6 s ; 1,64 Go | 1 690, puis 17 580 lignes | 1 700, puis 144 500 cellules |
| 3·10⁶ | 27,2 s ; 4,24 Go | 27,8 s ; 4,79 Go | 1 690, puis 17 590 lignes | 1 700, puis 144 500 cellules |

*Appariement, attendus et `statistiques_validation()` à 999 réplications sur le cumul : 0,1 s chacun. Recalcul de l'empreinte du résultat d'un objet `construction` : 1,9 s à 10⁶ têtes, 5,8 s à 3·10⁶.*

## Contexte

- **E2.18** demande de comparer « n'importe quelle table (construite, homologuée, certifiée) » à de nouvelles observations. **E3.5** demande un rapport figé dédié. Le nom `suivre_experience()` est réservé depuis le 16/10/2026 (ADR 0007, point 3.3), « de même forme » que la construction (ADR 0004, point 2).
- **Le calcul central existe** (spécification, § 1 et § 3) : appariement, attendus, rapport O/A et bornes exactes, tests par Monte-Carlo. Il manque l'entrée de la table, le décompte de ce qui n'est pas comparé, l'exposition par ligne, la fiche et le rapport.
- **La table finale n'est pas une `table_reference`** (ADR 0015, annotation du 01/12/2026, (b) ; ADR 0020, point 3.7 (d)) : ses clés sont des segments, elle porte des états et une marge. La conversion était laissée « à la branche qui la consommera » : c'est celle-ci.
- **Un suivi se fait un an ou plus après la construction.** Or tous les lecteurs d'un objet `construction` n'admettent que la version courante de la fiche (ADR 0012, points 2.5 et 3.5 ; mesure A). La spécification ne traite pas ce cas.
- **Deux conditions de réouverture sont atteintes** : celle d'un lecteur de l'export (ADR 0025, point 8.2) et celle du module `rendu` (ADR 0012, annotation du 16/12/2026, (a)). L'ADR les tranche (points 2.7 et 11.2).

## Décision

### 1. Signature (question 1)

1.1. **`suivre_experience(donnees, roles, plan, provenance = NULL, tables_reference = NULL, construction = NULL)`**, dans `R/construire_table.R`, exportée. Les cinq premiers arguments sont ceux de `construire_table()`, dans le même ordre.
- `donnees`, `roles`, `provenance` : contrats de la construction, inchangés (ADR 0007, points 3.1 et 4.1 ; E4.4). Ce sont les **observations du suivi**.
- `plan` : le plan de suivi (point 9), liste nommée, validée en entier avant toute exécution, sans défaut.
- `tables_reference` : contrat de l'ADR 0015, point 1.1. Liste nommée par clé d'objets `table_reference` ; chaque clé est citée par le plan ; contrôle 1.3 réemployé (`controler_tables_reference()`, avec la liste des paramètres du plan de suivi qui citent une clé). C'est le mode d'entrée annoncé par l'ADR 0015, point 7.5.
- `construction` : `NULL`, ou **un** objet de classe exacte `construction`.

1.2. **Une origine, déclarée.** Le plan dit d'où vient la table suivie (`suivi/table/origine`, point 3). Sous `reference`, `tables_reference` est requis et `construction` vaut `NULL`. Sous `construction`, l'inverse. Refus : `table_suivie_absente`, `table_suivie_inattendue`.

1.3. **Retour** : un objet de classe `suivi` (point 6). Un refus est une condition `refus_tablexp` (ADR 0007, point 6.4). Les refus propres au suivi portent `module = "suivi"` ; un refus délégué garde son module (`donnees`, `exposition`, `construire_table`, `rapport`).

1.4. **Test de suppression.** Sans cet export, E2.18 n'a pas de point d'entrée. **Aucun autre export** : ni validateur du plan de suivi (aucun appelant hors du package tant que `app/` n'existe pas ; il sera exporté avec l'application, #571), ni lecteur, ni rendu, ni rejeu propres (points 10 et 11).

### 2. Table suivie, et sa conservation d'une année sur l'autre (question 2)

2.1. **Forme interne commune, deux adapters** (ADR 0006, point 5 : « une représentation interne commune »). La forme interne est une liste nue, non exportée, sans classe :
- `valeurs` : `data.frame` nu, une ligne par (clés, [génération,] âge) ; colonnes : les clés, `age`, `qx`, `qx_avant_marge` (`NA` si inconnue), `etat_age` (`NA` si inconnu) ;
- `cles` : noms des clés d'appariement que la table porte, pris dans `ROLES_SEGMENTATION` (`sexe`, `segment`) ; vide pour une table qui vaut pour tous ;
- `axe` : `aucun` ou `generation` ;
- `marge` : `sans_marge`, `avec_marge` ou `non_declare` ; `avant_marge_connue` (logique).

2.2. **Adapter « référence »**. Il reçoit un objet `table_reference` contrôlé. Clé : `sexe`, ou aucune si la table ne porte que la modalité `ensemble`. États des âges : inconnus. Marge : déclarée par le plan (point 3.3).

2.3. **Adapter « construction »**. Il lit une **liste fermée de chemins**, tenue dans une constante (indicatif `CHEMINS_CONSTRUCTION_SUIVIE`), et rien d'autre :
- `table/cles`, `table/axes`, `table/valeurs` (clés, `age`, `qx`, `etat`), `table/zone_fermee`, `table/marge`, `table/ponderation` ;
- `etapes/marge/resultat/valeurs_marge` (clés, `age`, `qx_avant`), si `table/marge` n'est pas `NULL` ;
- `etapes/exposition/resultat/exposition` (structure du portefeuille de construction ; **décès observés pendant la construction**, somme de ses événements ; spécification, § 2.3 et § 4.3) ;
- `fiche/version_fiche`, `fiche/versions/tablexp`, six champs de `fiche/empreintes` (`algorithme`, `representation`, `donnees`, `representation_resultat`, `resultat`, `code`), `fiche/plan/periode`, `fiche/plan/segmentation`, `fiche/fin_effective`, `fiche/transition_code`, `fiche/convention/retenue`, `fiche/unite_observation`, les trois champs déclarés de `fiche/validite_usage`.

La table principale est `table/valeurs$qx` : la table **après marge** quand il y en a une (M1292). La table avant marge est `qx_avant`. Les états viennent de `table/valeurs$etat`. L'adapter ne calcule rien d'autre que cette somme.

2.4. **Contrôle avant lecture**, dans le module `rapport`, par la fonction de contrôle que partagent déjà le rapport figé et l'export (`controler_rapport()`, paramétrée par le livrable ; aucune copie, ADR 0025, point 3.2). Dans l'ordre :
1. classe exacte `construction`, fiche qui est une liste : `rapport_objet_invalide` ;
2. `fiche/version_fiche` dans `VERSIONS_FICHE_SUIVIES` : sinon `version_fiche_non_admise` ;
3. `fiche/empreintes/representation_resultat` égale à `REPRESENTATION_RESULTAT` : sinon `representation_resultat_non_admise` (un recalcul sous une autre définition échouerait avec un motif trompeur) ;
4. empreinte du résultat recalculée égale à celle de la fiche : sinon `objet_modifie` ;
5. lignes conservées présentes, avec leurs colonnes de rôle (`controler_lignes_conservees()` ; hors de l'empreinte) : sinon `objet_modifie`.

Puis, par le suivi (`module = "suivi"`) : table finale absente (`table_suivie_sans_table`) ; forme d'un chemin lu autre que la forme attendue (`construction_forme_non_admise`, point 2.5) ; transition de la construction différente de celle du suivi (`table_transition_incompatible`) ; convention d'âge retenue différente (`table_convention_incompatible`). Une **unité d'observation différente** donne un avertissement, qui cite les deux unités (`suivi_unite_differente`), et non un refus : l'effet dépend du portefeuille.

2.5. **Versions de fiche admises pour une table suivie.** Constante `VERSIONS_FICHE_SUIVIES`, dans `R/rapport.R`, à côté de `VERSIONS_FICHE_REJEU`. Valeur initiale : `8L`, la version courante.
- **Règle.** À chaque incrément de `VERSION_FICHE`, les versions déjà admises **restent** dans la liste, sauf si un chemin de la liste du point 2.3 a changé de structure ou de sens. Dans ce cas, une annotation datée du présent ADR décide : l'adapter lit l'ancienne forme par une branche explicite, ou la version sort de la liste.
- **Le numéro de fiche ne suffit pas.** La structure d'un chemin lu peut changer sans lui : `table/ponderation` a été ajouté le 24/12/2026 (`04829ca`) sous la fiche 8, qui date du 14/12 (`8ea868c`). La forme de chaque chemin de la liste (présence, type, colonnes) est donc contrôlée à la lecture, et un test la compare à un relevé figé : tout écart impose la décision, que `VERSION_FICHE` change ou non.
- **Seul cas connu** : `table/ponderation` absent sous la fiche 8 se lit « sans pondération ». La règle est écrite dans l'adapter ; elle est sûre, car la table finale pondérée (`1600284`) est postérieure à cet élément.
- **`REPRESENTATION_RESULTAT`** : la changer rendrait insuivables toutes les constructions passées (contrôle 3 du point 2.4). Elle relève de la même décision annotée.
- **Tests** : `VERSION_FICHE` est dans la liste ; toute version de 8 à `VERSION_FICHE` est dans la liste ou dans une constante de versions exclues, vide aujourd'hui ; formes égales au relevé figé.

2.6. **Construction ancienne : le cas est tranché ainsi.**
- **Ce que l'utilisateur conserve** : l'objet `construction`, par ses propres moyens (`saveRDS()`), avec la fiche et les données. Le package n'écrit ni ne lit de fichier. À défaut, il le refait par `rejouer_fiche()` sous le code de la fiche (E3.7 ; ADR 0012, point 3.5). **Cet objet contient la copie des lignes individuelles** (10,4 Mo sur 10,8 pour R25), et on ne peut pas les en retirer : sans `lignes_conservees` (contrôle 5) ou sans `observations` (contrôle 4), il est refusé (*mesuré* sur R25). Seules les colonnes sans rôle peuvent l'être. L'objet `suivi` porte de même les lignes du suivi. Leur durée de conservation revient à l'entreprise.
- **Une table construite sous la fiche 8 ou une version ultérieure reste suivie par les versions suivantes du code.** C'est l'usage normal ; en sortir est une décision annotée (point 2.5).
- **Les fiches 1 à 7 ne sont pas admises.** Aucune version de l'outil n'est livrée à ce jour (feuille de route, § 6), et leurs chemins n'ont pas été comparés, sauf pour un objet de fiche 7 (mesure A).
- **Version, représentation ou forme non admise : refus nommé, jamais une erreur brute.** Le message cite ce qui est lu et ce qui est admis, et nomme la voie restante : faire entrer les valeurs de la table en objet `table_reference` de statut `importee`. Il demande de déclarer la marge et la période de construction, et dit ce qui est alors perdu : segments autres que le sexe, états des âges, table avant marge, structure de la construction, contrôle du recouvrement par l'empreinte ; et ce qui n'est plus contrôlé : **convention d'âge**, unité, pondération, transition, intégrité. L'outil ne sait pas qu'une table importée vient d'une construction : **pour toute table importée, le rapport écrit que ces éléments sont inconnus**.
- **Aucune conversion de fiche, aucune reconstruction.** Reconstruire la table sous le code courant donnerait une autre table que celle qui a été certifiée ou employée.

2.7. **Pas de lecteur de l'export en v1** (ADR 0025, point 8.2 : condition atteinte, lecteur non créé). L'export ne porte ni la table avant marge (ADR 0024, C (a)), ni la structure de l'exposition, ni le nombre de décès de la construction. Un lecteur ferait un second chemin d'entrée pour la même table, sans les tests que M1292 place sur la table avant marge. Le corps du CSV reste lisible par le lecteur de référence (ADR 0025, point 8.1), puis `table_reference()` : c'est la voie nommée au point 2.6. **Condition de réouverture** : l'application lit des fichiers pour le suivi (#571), ou une table sortie de la liste du point 2.5 doit être suivie avec ses segments.

2.8. **Aucune copie de la table dans l'objet** (ADR 0015, point 5.1). L'objet `suivi` porte les valeurs appariées par cellule ; l'identité de la table est dans la fiche (point 10.2).

### 3. Plusieurs tables (question 3)

3.1. **Champ `suivi/table` du plan**, liste nommée :

| Paramètre | Sous `origine` | Valeurs |
|---|---|---|
| `origine` | toujours | `reference` ou `construction` |
| `cle` | `reference` | une clé de `tables_reference` ; ou un vecteur de clés **nommé par modalité de sexe** (`H`, `F`) : une table par sexe |
| `avant_marge` | `reference` | `character(0)` (aucune), ou même forme que `cle` |
| `marge` | `reference` | `sans_marge`, `avec_marge` ou `non_declare` |

Sous `construction`, les trois derniers paramètres sont refusés (`parametre_inattendu`) : tout se lit dans l'objet.

3.2. **Une table par sexe : forme admise par la grammaire, refusée en B78** (`table_par_sexe_non_produite`), codée avec #663 (TGH05 et TGF05). L'adapter réunira alors les tables en une forme interne de clé `sexe`. Une seule construction par suivi : elle porte déjà ses segments. *[02/01/2027 : codée, refus levé ; voir (aq)]*

3.3. **Table avant marge** (M1292). Sous `construction` : lue dans l'objet. Sous `reference` : clé `avant_marge`, admise seulement si `marge` vaut `avec_marge` (sinon `marge_incoherente`), et de mêmes clés, modalités et âges que la table suivie (sinon `avant_marge_discordante`). Les lignes O/A sont rendues pour la table suivie, puis pour la table avant marge si elle est connue. **Les tests ne portent que sur une table sans marge** : la table suivie si elle est sans marge ou de marge non déclarée (avec mention), sinon la table avant marge, sinon aucun test. La règle vaut aussi quand la marge n'est neutre que pour certaines tables. *[02/01/2027 : table avant marge par sexe ; voir (aq)]*

### 4. Axe de génération (question 4) — prévu ici, codé avec #663

4.1. **L'année de naissance devient une clé interne de segmentation** (option (b)). L'orchestration du suivi ajoute aux observations de l'étape `donnees` une colonne entière `generation`, lue dans la date de naissance, et appelle `calculer_exposition()` avec cette clé de plus. `R/exposition.R` ne change pas ; `construire_table()` ne passe jamais cette clé. C'est la voie du contre-calcul de la spécification (§ 6.2 : écart relatif de 7e-15 avec un calcul individuel, *rapporté*).

4.2. **Dans les formes dès B78** : `axe` de la forme interne ; colonne facultative `generation` de `suivi/resultat/cellules` ; paramètre `suivi/parametres/axe_table` ; motif `generation_hors_table`. Les lignes et les tests réunissent toujours les générations. Ajouter l'axe ajoute une colonne et des valeurs : compatible (ADR 0007, point 6.3).

4.3. **Refus de B78** : table à colonne `generation` : `table_generation_non_admise`, message « non produit par cette version, #663 ». Table à colonne `annee` : `table_annee_non_admise` (v2). Avec #663 : recette sans date de naissance : `generation_sans_date_naissance`.

4.4. **Coût** (mesure V). *Mesuré* : + 2 % de durée et + 13 % de mémoire à 3·10⁶ têtes sur 10 ans. La table d'exposition passe de 1 690 à 17 590 lignes ; la grille dense de `grille_plage()`, de 1 700 à 144 500 cellules, dont 2 % exposées. *Estimé, non mesuré* : à 10 segments, 100 générations, 100 âges et 30 années, la grille dense compterait 3·10⁶ cellules. #663 mesure ce cas ; si la grille dense pèse, l'appariement du suivi se fera sur les lignes de la table d'exposition, sous le même critère d'égalité (point 5.5). *[02/01/2027 : cas mesuré, appariement fait sur ces lignes ; voir (ao)]*

### 5. Exécution et lieux du code (question 5)

5.1. **Le suivi exécute lui-même les deux étapes d'observation** (option (b)) : première couche de contrôles `controler_plan_roles()`, puis `executer_etape()` pour `donnees` et pour `exposition`, sur la partie « observation » de son plan (point 9.1). Mesure B : étapes `identical()` à celles de la construction. Il **n'appelle pas `construire_table()`**.

5.2. **Lieux.**

| Fichier | Ce qui y entre |
|---|---|
| `R/construire_table.R` | `suivre_experience()` ; validateur et catalogue du plan de suivi ; contrôles d'entrée (origine, tables, recouvrement) ; aiguillage de `rejouer_fiche()`. Section délimitée. Aucun calcul |
| `R/validation.R` | section « Suivi d'expérience » : contrôle des paramètres du bloc `suivi` ; les deux adapters ; la fonction de calcul (indicatif `calculer_suivi()`), qui rend `suivi/resultat` et ses statuts |
| `R/positionnement.R` | `ETAPES_TABLE` gagne `suivi` (préfixe des messages). Rien d'autre |
| `R/donnees.R` | contrôle du bloc `declarations`, à côté de `controler_validite_usage()` ; liste fermée `USAGES_SUIVI` |
| `R/rapport.R` | constantes de version ; fiche de suivi ; empreinte du résultat et contrôle d'intégrité étendus à la classe `suivi` ; contrôle de la construction suivie ; section « Rapport figé du suivi » |
| `R/exposition.R`, `R/fermeture.R`, `R/brut.R`, `R/lissage.R`, `R/outils.R` | non touchés |

5.3. **Graphe des modules : inchangé.** Aucun fichier nouveau, aucune arête hors du tableau 2.1 de l'ADR 0007. `tests/controles/graphe_modules.R` n'est pas modifié.

5.4. **Une seule implémentation des statistiques** (ADR 0015, point 7.5). `smr_poisson()` rend le rapport et ses bornes. `statistiques_validation()` rend les tests et les bornes de fluctuation, **sans modification**, sur les cellules du cumul, avec μ = A/E (spécification, § 3).
- **Cellules des tests** : âge × **clés que porte la table** ; années et générations réunies, ainsi que les modalités que la table ne distingue pas. Leurs écarts se lisent dans les lignes ventilées, par leurs intervalles. Sous une table unique, des tests par âge et sexe rejetteraient une table juste : l'hypothèse testée par sexe y est fausse par construction (avis, C3 : 37,9 % et 45,5 % de rejets au lieu de 5 % avec 500 décès attendus, *simulation*). **Ce point l'emporte sur la spécification, § 3, et sur #660.**
- **Grandeurs gardées**, liste fermée : signes, `positifs`, `negatifs`, `nuls`, `effectif`, `esperance_positifs_h0` ; suites, `sequences`, `runs` ; X², `statistique` ; pour chacun, `p_monte_carlo` et `erreur_monte_carlo` ; nombre de cellules, espérance exacte de X² sous H0 à exposition fixe. Le suivi leur attache ses propres statuts.

5.5. **Égalité avec la validation dans le cas commun.** Cas commun : mêmes données, rôles et exclusions ; même `table_reference` sans axe, de mêmes âges pour chaque sexe ; construction dont l'étape `exposition` est par année et l'étape `validation` sous `independante` ; plage égale aux âges de la table. Alors, sur les cellules de la plage : cellules, attendus et états `identical()` ; O, A, rapport et bornes du global et des lignes par année, par tranche, par segment et par segment × tranche `identical()`. **Ordre des sommes** : pour le global, segment, année, âge, celui de `statistiques_validation()` (séquence, puis âge) ; pour les autres lignes, l'ordre de la grille (segment, âge, année). **Sommes entre lignes** (années et cumul, tranches et global) : exactes sur les cellules et les décès, à 1e-12 près en relatif sur l'exposition et les attendus. Le tout est un test de la batterie.

### 6. Objet résultat (question 6)

6.1. **Liste nommée de classe S3 `suivi`**, cinq champs, dans cet ordre :
- `etapes` : `donnees` et `exposition`, **mêmes triplets et mêmes chemins** que dans un objet `construction` ;
- `suivi` : triplet `parametres`, `resultat`, `diagnostics` ;
- `avertissements` : `data.frame` (`etape`, `code`, `message`, `nombre`) ;
- `fiche` : la fiche de suivi (point 10) ;
- `execution` : hors de toute comparaison.

Il n'a pas de champ `table`. Aucun champ de `construction` n'est renommé ni réemployé dans un autre sens.

6.2. **`suivi/parametres`** : `origine` ; clés citées ; `marge` et `avant_marge_connue` ; `table_testee` (`suivie`, `avant_marge` ou `aucune`) ; `recouvrement` ; `niveau` ; `tranches_age` ; `replications` ; `deces_construction` (décès observés pendant la construction, `NA` si inconnus ; mention : au plus ce nombre a servi à l'estimation) ; `convention` ; `cles_appariement` ; `axe_table` ; `hypothese_nulle` ; `definition_attendus` (texte fixe du moteur : les attendus sont calculés sur l'exposition **observée** pendant la période de suivi ; point 11.5) ; `statuts` (`data.frame` grandeur → statut).

6.3. **`suivi/resultat`**, tables nues. Colonne `table` : `suivie` ou `avant_marge` ; sans table avant marge connue, `suivie` seule.
- `cellules` : clés, `age`, [`annee`,] [`generation`,] exposition centrale, événements, `qx_table`, attendus, `etat`, [`qx_avant_marge`, attendus avant marge, `etat_avant_marge`,] `etat_age` ; *[02/01/2027 : sous une table de génération, sans les cellules `sans_exposition` ; voir (at), 1]*
- `non_compares` : une ligne par (table, motif) ; cellules, décès, exposition, et part de ces trois nombres que l'autre table compare ;
- `lignes` : une ligne par (table, regroupement, groupe) ; contenu de la spécification, § 2.3 : exposition, observés, attendus, écart, rapport, bornes, nombre de cellules, état ;
- `ages` : une ligne par (table, cellule du cumul : clés de la table × âge), sur les cellules comparées ; exposition, observés, attendus, rapport, bornes **exactes** de fluctuation, état. Bornes pour la table testée seule, et seulement quand des tests sont produits. Les tests se vérifient sur cette table ;
- `intervalles` : une ligne par table ; nombre d'intervalles rendus, nombre qui excluent 1, plafond attendu (§ 4.4). Plafond `sans_objet` pour une table avec marge (au sens de `suivi_table_avec_marge`, point 7.5), dont 1 n'est pas la valeur attendue ; pour la même raison, lignes ventilées par sexe non comptées sous une table unique ;
- `tests` : statistique, grandeur, valeur, état, statut ;
- `structure` : parts de l'exposition et des attendus (XS9) ; comparée à celle de la construction sur les **clés communes** seules ; une modalité de la table sans observation y figure, exposition nulle ;
- `lignes_exclues` : décès déclarés sur les lignes exclues (spécification, § 9.2).

6.4. **`suivi/diagnostics`** : identité reçus = comparés + non comparés (cellules, décès, exposition), par table ; nombre de tirages.

6.5. **Toute quantité affichée est dans l'objet** (ADR 0012, point 2.2). **Empreinte du résultat** : `empreinte_resultat()` est étendue à la classe `suivi`, sous une première ligne propre (indicatif `REPRESENTATION_RESULTAT_SUIVI <- "tablexp suivi 1"`). Périmètre : l'objet moins `CHEMINS_HORS_RESULTAT`, liste inchangée, puisque les chemins sont les mêmes. Une construction et un suivi n'ont jamais la même empreinte.

### 7. Refus devenus décomptes, pour le suivi seul (question 7)

7.1. **Aucune option nouvelle dans les briques partagées.** La fonction de calcul du suivi met à part les cellules qu'elle ne peut pas comparer, puis appelle `attendus_cellules()` sur les autres. Précédent : le comparateur 2 de `importance_exclusions`, qui écarte les cellules sans valeur avant l'appel. La validation et le positionnement gardent leurs refus, à l'octet (ADR 0015, point 7.3).

7.2. **Appariement propre au suivi, sur la grille commune.** Grille : `grille_plage()`, sur l'étendue des âges de la table d'exposition (le suivi n'a pas de paramètre `plage_ages`). Appariement : clé exacte (clés de la forme interne, [génération,] âge), sans déduction. `apparier_table()` n'est pas modifiée : elle ne connaît que le sexe.

7.3. **État d'une cellule**, liste fermée, lu **dans cet ordre** et **pour chaque table** (`suivie`, `avant_marge`), car les deux peuvent ne pas comparer les mêmes cellules (R25, femmes : q vaut 1 de 120 à 129 ans après marge, non avant ; avis, C2) :

| Ordre | État | Cellule | Classement |
|---|---|---|---|
| 1 | `sans_exposition` | ni exposition, ni décès | hors de l'identité : ni comparée, ni non comparée |
| 2 | `age_hors_table`, `generation_hors_table` (#663) | sans valeur dans la table *[02/01/2027 : l'année de naissance est jugée d'abord ; voir (ap)]* | non comparée |
| 3 | `evenement_sans_exposition` | décès sans exposition ; recette `agregats` seule (*constaté* sur quatre essais, avis) *[31/12/2026 : inexact, aussi sous une recette en lignes ; seconde annotation, (aj)]* | non comparée |
| 4 | `taux_table_egal_un` | q = 1 (fin de table, ω) | non comparée |
| 5 | `evenement_sous_taux_nul`, `taux_table_nul` | q = 0, avec ou sans décès | non comparée |
| 6 | `retenue` | toute autre | **comparée** |

Le classement dépend de la table, non des décès : il ne biaise pas O/A. Les états sont ceux d'`attendus_cellules()`, plus ceux des rangs 2 et 4. **Identité, par table** : exacte sur les cellules et sur les décès ; sur l'exposition, tolérance relative max(1e-12 ; 8·n·ε), celle d'`identite_montants()`. Une cellule que seule l'une des deux tables compare est signalée à côté des deux rapports.

7.4. **Refus du suivi** (`module = "suivi"`), liste unique :

| Objet | Codes (point) |
|---|---|
| Plan | `parametre_inconnu`, `parametre_manquant`, `parametre_inattendu`, `transition_non_suivie`, `montant_non_suivi`, `convention_suivi_non_admise`, `exposition_centrale_absente`, `marge_incoherente` (3.3, 9.2) ; `graine_manquante`, `graine_inattendue`, `graine_invalide` (12.1) ; motifs des contrôles réemployés |
| Entrée de la table | `table_suivie_absente`, `table_suivie_inattendue` (1.2) ; `table_suivie_sans_table`, `construction_forme_non_admise`, `table_transition_incompatible`, `table_convention_incompatible` (2.4) ; `table_par_sexe_non_produite`, `avant_marge_discordante` (3) ; `table_generation_non_admise`, `table_annee_non_admise`, puis `generation_sans_date_naissance` avec #663 (4.3) ; `table_ponderee_non_suivie` (14) |
| Recouvrement | `recouvrement_contredit` (8.3) |
| Comparaison | `tranches_age_incompletes` (9.1) ; `table_cle_non_segmentee` : la table distingue une clé que le suivi ne segmente pas ; `table_sexes_ambigus` ; `table_modalite_absente` : un sexe ou un segment des observations est absent de la table ; `aucune_cellule_comparable` : aucune sous la table suivie ; `attendus_hors_plage` : brique partagée, préfixe « Suivi d'expérience » |

Restent sous `rapport` : les quatre motifs du point 2.4 et ceux du rejeu (10.4).

7.5. **Avertissements**, liste unique (textes : spécification, § 10) :
- `suivi_ages_non_compares` : décès non comparés, table citée ;
- `suivi_table_avec_marge` : `marge` déclarée `avec_marge`, ou un facteur de `table/marge` différent de 1 ; cite les tables concernées, et ne naît pas d'une marge neutre partout ;
- `suivi_table_unique_par_sexe` ;
- `suivi_modalite_sans_observation` : modalité de la table absente des observations, que `grille_plage()` ne crée pas ;
- `suivi_unite_differente` (2.4) ;
- `suivi_recouvrement_periodes` (8.3) : dit l'effet, un écart tiré vers zéro ;
- `suivi_delai_nul` ;
- `suivi_duree_non_annuelle`, `suivi_annee_incomplete` : jugés sur la période **effective** (début, fin effective) ;
- `suivi_annees_non_produites` (9.1).

L'avertissement d'unité contrat est celui de l'étape `donnees`.

### 8. Recouvrement et statuts (question 8)

8.1. **Paramètre propre au suivi** : `suivi/recouvrement`, requis, sans défaut, valeurs `aucun`, `chevauchement`, `inconnu` (spécification, § 8 ; M1289). Ce n'est pas une valeur de `RELATIONS_TABLE`, qui ne change pas.

8.2. **Effet.** Sous `aucun` : tout est produit. Sous `chevauchement` ou `inconnu` : E, O, A, écart et rapport ; ni borne, ni test ; état de la ligne `recouvrement_declare` ou `recouvrement_inconnu`. `statistiques_validation()` n'est alors pas appelée : aucun texte de `ajustee_hors_outil` ne peut paraître.

8.3. **Contrôle**, sous l'origine `construction`, avant toute étape. L'empreinte des données du suivi est comparée à `fiche/empreintes/donnees` de la construction ; les périodes (début, fin effective) sont comparées. Même empreinte, périodes qui se chevauchent et `aucun` déclaré : refus `recouvrement_contredit`. Périodes qui se chevauchent seules et `aucun` déclaré : avertissement `suivi_recouvrement_periodes`. Limite à écrire : l'empreinte porte sur les colonnes des rôles déclarés ; les mêmes lignes sous d'autres rôles, ou une nouvelle extraction du même portefeuille, ne sont pas reconnues. Sous l'origine `reference`, la déclaration n'est pas vérifiable, et le rapport le dit ; si `periode_construction` est déclarée et chevauche le suivi, le même avertissement naît.

8.4. **Statuts** : textes propres au suivi, dans `validation`, visés par `actuary` (spécification, § 4.1).

### 9. Plan de suivi et déclarations (question 9)

9.1. **Champs de premier niveau** :

| Champ | Contenu |
|---|---|
| `transition`, `periode`, `delai_declaration`, `inventaires`, `segmentation` | **mêmes noms, mêmes règles et mêmes contrôles** que dans un plan de construction |
| `etapes` | exactement `donnees` puis `exposition`, avec leurs paramètres du catalogue `PARAMETRES_ETAPES` |
| `graine` | point 12 |
| `suivi` | `table` (point 3), `recouvrement`, `niveau`, `tranches_age`, `replications` |
| `declarations` | point 9.3 |

La partie « observation » (deux premières lignes) est validée par le code de la construction, sans copie : le suivi en forme un plan de construction réduit, interne, jamais restitué, et le passe à `controler_plan_roles()`. `par_annee = FALSE` est admis, car des agrégats peuvent ne pas porter l'année : les lignes par année sont alors « non produites », et l'avertissement `suivi_annees_non_produites` naît si la période effective couvre plus d'une année civile.

**Tranches d'âges.** Le suivi n'a pas de `plage_ages`. La première borne de `tranches_age` est au plus égale au plus petit âge qui porte exposition ou décès, sinon refus `tranches_age_incompletes`, qui cite cet âge ; la dernière tranche est ouverte. La somme des tranches égale le global (point 5.5).

9.2. **Refus du plan** : champ ou paramètre inconnu, manquant, sans emploi ou hors domaine ; `transition_non_suivie` (autre que vivant → décès en v1) ; `montant_non_suivi` (rôle `montant` déclaré ; M1291) ; `convention_suivi_non_admise` (hors `CONVENTIONS_VALIDATION`) ; `exposition_centrale_absente` (recette `agregats` sans le rôle `exposition_centrale`). Le plan réduit n'a pas d'étape `validation`, et `controler_matrice_recette()` ne juge que les étapes du plan : les refus liés à cette étape ne naissent donc pas. `coder` les relève et les reprend, chacun avec son test.

9.3. **Bloc `declarations`**, requis, tous champs présents, sur le modèle d'E3.8 :

| Champ | Forme | Sous `origine` |
|---|---|---|
| `usage_suivi` | liste fermée `USAGES_SUIVI` : `suivi_certification`, `best_estimate` ; zéro, une ou deux valeurs. C'est l'usage **du suivi**, distinct de l'usage déclaré de la table (E3.8) | toujours |
| `date_extraction`, `date_certification`, `echeance_validite` | `Date` de longueur 0 ou 1 | toujours |
| `periode_construction` | liste `debut`, `fin`, `Date` de longueur 0 ou 1 | `reference` seulement |
| `statistiques_demandees` | textes libres, 0 à n | toujours |
| `changement_selection` | texte libre, 0 ou 1 | toujours |

9.4. **Règles.** Un champ vide s'écrit « non déclaré » (`MENTION_NON_DECLARE`). Les dates sont reportées : aucune durée, aucune échéance, aucune comparaison à la date du jour n'est calculée ; aucun avertissement ne naît d'une date, **sauf** `suivi_recouvrement_periodes` pour `periode_construction` (point 8.3), qui ne change aucun calcul. Sous `construction`, la date de certification déclarée au suivi et celle de la construction sont restituées toutes deux, avec leur origine ; de même pour l'échéance. Les textes libres sont reportés tels quels. **Le bloc `declarations` ne change aucun calcul** (XS20) : deux plans qui ne diffèrent que par lui rendent le même `suivi/resultat`, ce qu'un test établit. Les deux déclarations qui changent ce qui est produit, `recouvrement` et `marge`, sont des paramètres du bloc `suivi`.

### 10. Fiche de suivi, empreintes, rejeu (question 10)

10.1. **Fiche propre, version propre.** Champ `version_fiche_suivi`, entier, constante `VERSION_FICHE_SUIVI <- 1L`. La fiche de suivi **ne porte pas** de champ `version_fiche` : les deux natures ne se confondent pas. **`VERSION_FICHE` reste 8** ; la fiche de construction n'a aucun champ de plus. La version 1 numérote l'état fusionné de B78.

10.2. **Champs**, dans un ordre tenu par une constante. Mêmes noms que la fiche de construction pour le même sens : `versions`, `plateforme`, `roles`, `provenance`, `provenance_mention`, `empreintes`, `tables_reference`, `plan`, `transition_code`, `fin_effective`, `unite_observation`, `recette`, `convention`, `unite_exposition`, `par_annee`, `exclusions`, `nombre_lignes_exclues`, `avertissement_unite`, `hypothese_censure`, `hypotheses_recette`, `graine`, `graine_mention`, `generateur`, `avertissements`. Champs propres :
- `construction_suivie` : `NULL`, ou l'identité de la construction, lue par l'adapter : version de fiche, version de `tablexp`, empreintes du résultat, des données et du code, transition, période, fin effective, trois champs déclarés de validité et d'usage ;
- `declarations` : restitution du bloc, et le drapeau `mention_best_estimate`, évalué une fois sur `usage_suivi` seul (`usage_comprend_best_estimate()`) ; l'usage déclaré à la construction est affiché à côté, sans le déclencher.

**La fiche dit quelle table est suivie** : par `tables_reference` (sept champs par clé, dont l'empreinte de table ; ADR 0015, point 3.1) ou par `construction_suivie`.

10.3. **Texte.** `ecrire_fiche()` et `lire_fiche()` servent les deux fiches : même grammaire, même première ligne `tablexp fiche 1`, même lecteur. Pour une fiche de suivi, l'en-tête rappelle `version_fiche_suivi`, ses blocs de lecture et son rejeu. Les octets d'une fiche de construction ne changent pas.

10.4. **Rejeu : `rejouer_fiche(donnees, fiche, tables_reference = NULL, construction = NULL)`.** Un argument facultatif de plus. La fonction lit la nature de la fiche : `version_fiche` seul, construction ; `version_fiche_suivi` seul, suivi ; les deux ou aucun, `fiche_non_conforme`. Pour une fiche de construction, rien ne change, et `construction` doit valoir `NULL` (`construction_inattendue`). Pour une fiche de suivi, mêmes contrôles et même ordre qu'aujourd'hui : nature, forme, version (la version courante seule, règle de l'ADR 0012, point 3.5), algorithme et représentation, première couche des contrôles d'entrée, empreinte des données, tables (contrôle 7 bis réemployé), puis la construction suivie : contrôle du point 2.4, et empreinte du résultat égale à celle de `fiche/construction_suivie` (`construction_suivie_absente`, `construction_suivie_discordante`). Elle appelle ensuite `suivre_experience()` **une fois**. Elle rend un objet `rejeu` d'éléments `suivi` et `bilan` (mêmes cinq colonnes, contrôles puis témoins).

10.5. **Limite à écrire.** Le rejeu d'un suivi demande **le même objet** `construction`, bit pour bit. Une construction refaite sur une autre machine peut différer au dernier chiffre : ce n'est plus la même table, et le rejeu la refuse.

### 11. Rapport figé (question 11)

11.1. **`ecrire_rapport(x)` sert les deux classes.** Classe exacte `suivi` : document du suivi. Sinon, le chemin actuel, inchangé. Octets UTF-8, sans calcul, sans horodatage, écrivain unique, mêmes interdits (ADR 0012, points 2.1 à 2.4 et 2.7).

11.2. **Section « Rapport figé du suivi » de `R/rapport.R` ; pas de module `rendu`.** La condition de réouverture visait un rendu « qui ne partage pas le contrôle d'intégrité et les mentions de `rapport` ». Ce rendu les partage : même contrôle (classe et version en paramètre), même écrivain, mêmes primitives (`table_colonnes()`, `lignes_racines()`), mêmes chemins pour les étapes `donnees` et `exposition`. Un module `rendu` n'aurait pas d'interface plus étroite, et sa suppression ne ferait reparaître aucune complexité chez ses appelants (ADR 0025, point 2.4). **Condition de réouverture, reformulée** : un rendu qui ne lit pas un objet par ce contrôle, ou un rendu xlsx dans le package.

11.3. **Contrôle avant le rendu** : classe, `version_fiche_suivi` courante, empreinte recalculée, aucun élément hors des sections, forme canonique, lignes conservées. Liste fermée de sections propre au suivi.

11.4. **Ordre du document** : identité de la table et déclarations ; données ; global, puis années, puis ventilations (spécification, § 2.3) ; cellules non comparées ; zone fermée ; tests et table par âge ; structure ; limites ; empreintes et rejeu.

11.5. **Mentions fixes**, dont le texte se fixe avec #661. Quatre places : **P** (portée, tout usage) ; **D** (définition des attendus : exposition observée, cellules comparées, unité ; c'est `suivi/parametres/definition_attendus`) ; **B** (seulement si `fiche/declarations/mention_best_estimate`) ; **F** (effet financier selon la garantie). S'y ajoutent celles de la spécification : intervalle qui tient la table pour exacte (§ 4.3) ; tests répétés (§ 4.4) ; lecture des signes et des suites quand O/A s'écarte de 1 (§ 4.2) ; sens, jugement et sélection (§ 10) ; table avec marge, ou de marge non déclarée (§ 6.1) ; table unique lue par sexe (§ 6.3), dont les tests supposent aussi la même répartition entre sexes que celle de la table ; recouvrement (§ 8) ; TF 00-02 importée (§ 1) ; table importée (points 2.6 et 14.2) ; durée depuis l'adhésion et statistiques demandées non produites (§ 2.3). Toutes sont choisies par lecture de l'objet.

11.6. **Titre** : une constante, visée par `regulatory`. Ce n'est pas « rapport de suivi », titre du document de l'actuaire.

11.7. **Formulations proscrites** : une liste **testée d'expressions**, non de mots isolés, dans `tests/`, appliquée au seul rapport du suivi, balises retirées, sur des déclarations de test neutres. Les textes libres de l'utilisateur en sont exclus.

### 12. Aléa (question 12)

12.1. **Règle lue dans le plan seul.** Des tests sont produits si et seulement si `recouvrement` vaut `aucun` et qu'une table sans marge existe : toujours sous `construction` ; sous `reference`, si `marge` n'est pas `avec_marge` ou si `avant_marge` est donnée. `graine` et `replications` sont alors **requises** ; sinon elles sont **refusées** (`graine_manquante`, `graine_inattendue`, `graine_invalide` ; `parametre_manquant`, `parametre_inattendu`).

12.2. **Un seul flux, un seul jeu de réplications.** Un seul appel de `statistiques_validation()`, sous un seul `sous_graine(graine du plan)` (ADR 0007, point 8.1 ; M294). Aucun autre tirage. Sans test : aucun tirage, état du générateur intact, `graine_mention` le dit. Graine et générateur sont dans la fiche.

### 13. Références de non-régression (question 13)

13.1. **Deux références**, créées à l'étape (R) : **R37**, table du moment en `table_reference` (la table de R8), observations simulées sur une période postérieure, sans recouvrement ; **R38**, construction de R25 suivie (marge et zone fermée), mêmes observations. Graines dans la plage 22 710 000 à 22 719 999, hors 22 710 001 à 22 710 299, laissées aux essais de l'ADR et de son examen. Relèvent des tests unitaires : recouvrement déclaré, refus, table unique, cellules comparées différentes avant et après marge, agrégats.

13.2. **Outillage.** `aplatir_construction()` admet la classe `suivi` et écrit la classe lue ; son nom ne change pas. Un plan de référence gagne une nature (`construction`, `suivi`) et, pour un suivi, l'identifiant de la construction suivie. Classes de tolérance des chemins nouveaux : règle de l'ADR 0009, proposées par `coder`, visées par `actuary`. Création sur la CI seule, deux productions comparées, visa du mainteneur. R1 à R36 : aucune régénération.

### 14. Table suivie pondérée par les montants (M1307)

14.1. **Refus nommé en v1** : `table_ponderee_non_suivie`, quand `table/ponderation` de la construction suivie n'est pas `NULL` (ADR 0027 ; avis d'`actuary-approfondi` du 30/12/2026, § 6). Le suivi compte des décès ; la table décrit des montants. Le rapport O/A peut s'écarter de 1 sans que rien n'ait changé. Le refus tient jusqu'au suivi en montants (M1291).

14.2. **Table importée** : l'outil ne peut pas le savoir. Une mention le dit.

14.3. **Deux conditions de `regulatory-approfondi`**, qui soutient le refus (`docs/recherche/2026-12-30-suivi-experience-notice-acpr-regulatory.md`, § 11, à `0940fe9` : aucun texte lu ne s'y oppose). (a) **L'écart à E2.18 est nommé** : « n'importe quelle table » n'est pas tenu pour une table pondérée par les montants, en v1 ; il s'écrit dans la note de lecture d'E2.18 (#664) et dans la documentation. (b) **Le message du refus ne laisse pas croire que la comparaison n'est plus due** : il dit que l'outil ne la produit pas pour cette table, et que la comparaison avec les données tirées de l'expérience reste à la charge de l'entreprise. Son texte est visé par `regulatory` avec ceux de #661.

### 15. Tests qui protègent la décision

Outre les critères des issues :
- **Construction inchangée** : `construire_table()` et R1 à R36 identiques hors empreinte du code ; octets des fiches et des rapports de construction identiques ; messages de la validation identiques ; `graphe_modules.R` inchangé et vert.
- **Lecture d'une construction** : chemins du point 2.3 présents dans chaque construction de référence à table finale ; formes égales au relevé figé ; règle des versions (point 2.5), essayée sur un objet dont la version et l'empreinte sont refaites ; `table/ponderation` absent lu « sans pondération ».
- **Calcul** : égalité et ordre des sommes (point 5.5) ; identité par table, états dans l'ordre, cellule sans exposition (point 7.3) ; cellules des tests sous une table unique (point 5.4) ; somme des tranches ; table avant marge qui compare d'autres cellules ; `intervalles` par table.
- **Déclarations et aléa** : neutralité des déclarations (point 9.4) ; aucun tirage sans test (point 12.2).
- **Chaque refus et chaque avertissement** des points 7.4 et 7.5, dont l'agrégat sans exposition centrale et la marge neutre partout, qui n'avertit pas.
- **Rejeu** `identical()` hors `execution`.

### 16. Effet sur les résultats

**Aucun** sur `construire_table()`, sa signature, ses objets, `VERSION_FICHE` et R1 à R36. Contrats partagés touchés : un export ; un argument facultatif de `rejouer_fiche()` ; une classe de plus pour `ecrire_rapport()`, `ecrire_fiche()` et `empreinte_resultat()` ; format de fiche (fiche de suivi, version 1) ; `ETAPES_TABLE`.

## Options écartées

- **Question 1.** *Arguments explicites sans plan* : une vingtaine d'arguments, ni fiche ni rejeu symétriques de la construction. *Étape de plus dans `construire_table()`* : la table suivie est une entrée, non un produit du plan ; le contrat de la construction, `VERSION_FICHE` et R1 à R36 seraient touchés. *Une seule liste mêlant `table_reference` et `construction`* : le plan ne pourrait plus être validé sans les objets, et le contrôle 1.3 ne se réemploierait pas.
- **Question 2.** *`table_reference` seule* : perd les segments, les états et la marge. *Objet `construction` seul* : exclut les tables homologuées. *Version courante seule* : interdit l'usage normal. *Toute version, sans liste* : lirait des champs dont le sens a changé. *Reconstruire sous le code courant* : autre table. *Lecteur de l'export* : point 2.7. *Petit objet exporté à conserver* : un export, une classe et une version de plus, pour un objet que l'utilisateur n'aurait pas créé l'an dernier. *Admettre l'absence de `lignes_conservees`* : retirerait les identifiants, non les dates, que porte `observations` sous l'empreinte ; gain partiel, et contrôle propre au suivi.
- **Question 3.** *Plusieurs constructions par suivi* : sans besoin connu.
- **Question 4.** *Argument de `calculer_exposition()`* : change une signature partagée pour ce qu'une clé fait déjà. *Resommation à partir des contributions* (ADR 0028) : garde en mémoire un morceau par observation et par cellule.
- **Question 5.** *Appeler `construire_table()` sur un plan réduit* : calcule une fiche et une empreinte de construction sans emploi (5,8 s à 3·10⁶ têtes, mesure V), et ne peut pas recevoir la clé de génération. *Fichier transversal `R/suivre_experience.R`* : un déplacement sans interface, qui change `MODULES`, le tableau 2.1 et `CLAUDE.md` ; même motif que pour `R/rejouer.R` (ADR 0012, point 3.3).
- **Question 6.** *Classe `construction` étendue* : les gardes par classe du rapport, de l'export et du rejeu accepteraient un objet sans table finale.
- **Question 7.** *Option `refuser = FALSE` dans `attendus_cellules()`* : une seconde voie dans une brique que trois étapes appellent, pour un seul appelant.
- **Question 8.** *Réemployer `ajustee_hors_outil`* : comportement voulu, textes faux.
- **Question 10.** *Fiche commune* : `VERSION_FICHE` changerait, et R1 à R36 avec elle. *`rejouer_suivi()` et `ecrire_rapport_suivi()`* : deux exports dont la suppression ne coûte rien aux appelants ; choix raisonnable, point P3.
- **Question 11.** *Module `rendu`* : point 11.2.
- **Question 14.** *Accepter une table pondérée avec un avertissement* : un faux écart resterait affiché, avec ses intervalles ; l'ADR 0027 refuse déjà les attendus en nombres sous une table pondérée.

## Écarts au plan et à la spécification

- **Au plan, étape (1a).** Il prévoyait des décomptes « en option, dans l'appariement et les attendus ». Aucune option n'est créée (point 7.1). L'étape (1a) rend les briques partagées appelables par le suivi, sans changer un résultat ni un message : `ETAPES_TABLE` ; contrôle d'intégrité et empreinte du résultat paramétrés par la classe.
- **Au plan, fichiers.** `R/donnees.R` s'ajoute (point 5.2). Aucun fichier ni module nouveau.
- **À XS6.** Les « années écoulées depuis la date de certification » ne sont pas calculées : les dates sont reportées (mandat ; E3.8).
- **À la spécification, § 3, et à #660.** Cellules des tests : âge × clés de la table, et non âge × segment (point 5.4 ; correction de son auteur).
- **À la spécification, § 10.** Refus et avertissements de plus : listes des points 7.4 et 7.5.

## ADR annotés

Annotations du 30/12/2026, acceptées avec le présent ADR (M1304) : 0004 (point 2), 0006 (point 5), 0007 (points 3.3, 3.4, 6.1, 7.1), 0009 (R37, R38), 0011 (fiche de suivi), 0012 (points 1.4, 2.1, 2.5, 3.1, 3.2, 3.5), 0015 (point 7.5 ; annotation du 01/12/2026, (b)), 0020 (point 3.7 (d)), 0025 (point 8.2). S'y ajoute l'ADR 0027 (point 13.2), annoté à l'acceptation du point 14 (M1307). L'ADR 0019 sera annoté avec #663 *[fait le 02/01/2027]*. L'ADR 0024 n'est pas rouvert : la table avant marge reste hors de l'export.

## Conséquences

- **`CLAUDE.md`, « Architecture »** (accepté, M1304 ; commit `5b5f886`). Dans la ligne « Package `tablexp` » :
  - après « rendu du rapport figé (octets HTML, sans calcul ; ADR 0012) » : « , de la construction comme du suivi d'expérience (ADR 0029) » ;
  - après la phrase du point d'entrée unique : « Le suivi d'expérience a son point d'entrée, de même forme : `suivre_experience(donnees, roles, plan, provenance, tables_reference, construction)` (`R/construire_table.R`, orchestration seule ; calcul dans `validation` ; ADR 0029) exécute un plan de suivi d'un bloc et retourne un objet `suivi` complet. Il n'appelle pas `construire_table()` et n'en change aucun résultat. La table suivie entre en objet `table_reference` ou en objet `construction`, contrôlé avant lecture, jamais en fichier. » ;
  - la phrase de `rejouer_fiche()` devient : « `rejouer_fiche(donnees, fiche, tables_reference = NULL, construction = NULL)` n'est pas un point d'entrée de plus : elle contrôle (dont l'empreinte de chaque table lue), puis appelle une fois le point d'entrée dont la fiche relève (ADR 0012, point 3.2 ; ADR 0015 ; ADR 0029). ».
- **`CONTEXT.md`** : entrée « Suivi d'expérience » corrigée ; entrées nouvelles : « Table suivie », « Plan de suivi », « Fiche de suivi », « Recouvrement », « Cellule comparée ». « Rapport figé » et « Rejeu » seront précisées à la consignation de fin de branche.
- **Ordre des commits** : (1a) briques appelables par le suivi, sans changement de résultat ; (1b) #658 : point d'entrée, plan, adapters, cellules et non comparés, recouvrement, objet, fiche, empreinte ; (2) #659 : lignes ; (3) #660 : tests ; (D) ; (4) #662 ; (5) #661 : rapport, texte de la fiche, rejeu ; (R) R37 et R38. L'objet gagne des champs de (1b) à (3) ; `VERSION_FICHE_SUIVI` reste 1.
- **Laissé à `coder`** : noms internes ; forme du plan réduit interne ; partage du code des contrôles ; colonnes exactes des tables, d'après la spécification ; nombre de lignes du bilan du rejeu ; classes de tolérance, visées par `actuary`.
- **Documentation** (`docwriter`, fin de branche) : index des fonctions, diagramme du code, une section par issue.
- **Ce que l'ADR ne règle pas** : le suivi en montants (M1291) ; le rachat et les autres transitions ; la correction pour tests répétés ; la durée écoulée depuis l'adhésion ; l'incertitude de la table dans l'intervalle ; les tables par année calendaire (v2) ; le code de l'axe de génération et de la table par sexe (#663) ; le texte des mentions et du titre (#661) ; la note de lecture d'E2.18 (#664) et le reste de #656 ; l'onglet de l'application (#571) ; le calcul sous `parallel`.

## Points tranchés à l'acceptation (30/12/2026)

*Décidés par le mainteneur, tous (a), selon la recommandation : P1, M1304 ; P2, M1305 ; P3, M1306 ; P4, M1307 ; P5, M1308. Options laissées telles que soumises.*

- **P1 — accepter l'ADR et ses annotations.** (a) **oui** (recommandé ; `actuary` : validé, corrections intégrées) ; (b) non, avec les points à reprendre.
- **P2 — construction ancienne (points 2.5 à 2.7).** (a) **l'objet `construction` est ce qui se conserve ; les versions de fiche restent admises tant que les chemins lus n'ont pas changé** (recommandé). **À savoir** : cet objet contient la copie des lignes individuelles (dates de naissance, d'entrée, de sortie, identifiants), et on ne peut pas les en retirer ; leur durée de conservation revient à l'entreprise. Si elle gêne un jour, un objet réduit sera à créer (option écartée, question 2) : (a) ne l'empêche pas ; (b) ajouter dès B78 un lecteur de l'export CSV : un export de plus, et aucun test possible sur une table construite avec marge, sauf à rouvrir l'ADR 0024 pour exporter la table avant marge ; (c) version courante seule, et table importée pour le reste.
- **P3 — fonctions du rejeu et du rapport (points 10.4 et 11.1).** (a) **les fonctions existantes servent les deux natures : aucun export de plus** (recommandé) ; (b) deux fonctions propres, `rejouer_suivi()` et `ecrire_rapport_suivi()` : deux exports, contrats plus simples à lire un par un.
- **P4 — table suivie pondérée par les montants (point 14).** (a) **refus nommé en v1** (recommandé par `actuary`) ; (b) accepter, avec un avertissement : un faux écart resterait affiché (exemple de l'avis : O/A = 1,375 sans aucun changement).
- **P5 — deux références, R37 et R38 (point 13).** (a) **oui** (recommandé) : elles couvrent des chemins différents ; (b) une seule, R38.

## Examen de fond

`actuary-approfondi`, 30/12/2026 : **validé avec corrections**, `docs/recherche/2026-12-30-suivi-experience-adr0029-avis-actuary.md`, qui porte les preuves et les réponses aux dix points posés. Toutes les corrections sont intégrées :

| Correction | Point |
|---|---|
| C1, forme des chemins lus contrôlée, et non le seul numéro de fiche | 2.4, 2.5, 2.6, 15 |
| C2, états, décomptes et identité par table ; table avant marge de mêmes âges | 3.3, 6.3, 6.4, 7.3 |
| C3, cellules des tests : âge × clés de la table | 5.4 |
| C4, agrégats sans exposition centrale refusés | 9.2 |
| C5, tranches d'âges qui couvrent tous les âges observés | 9.1 |
| C6, état `sans_exposition` et ordre des états | 7.3 |
| C7, table par âge avec bornes de fluctuation ; mentions de la spécification | 6.3, 11.5 |
| C8, ordre des sommes ; C9, période de construction déclarée ; C10, intervalles par table | 5.5 ; 8.3 et 9.4 ; 6.3 |
| C11, période effective ; C12, modalité sans observation ; C13, marge neutre ; C14, clés communes et deux dates | 7.5 ; 6.3 et 7.5 ; 7.5 ; 6.3 et 9.4 |

Précisions d'`architect`, à confirmer par `actuary` à la validation du code : code `construction_forme_non_admise`, que la règle de C1 rend nécessaire ; sommes des tranches et des années exactes sur les décomptes, à 1e-12 près sur l'exposition et les attendus (C5 lue avec C8).

Issues : #658, #659, #660, #661, #662, #663. Décisions M1289 à M1294, M1299 à M1310. ADR 0004, 0006, 0007, 0009, 0011, 0012, 0015, 0019, 0020, 0024, 0025, 0027, 0028. Exigences E2.18, E3.5, E3.7, E3.8, E4.4, E4.8. Branche `claude/suivi-experience` (B78), PR #665.

## Annotation du 30 décembre 2026 — points 2.4, 5.2 et 16 : contrôles repris pour une construction suivie ; `ETAPES_TABLE` ne change pas (#658)

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 30/12/2026, sur deux questions de `coder-approfondi` à l'issue de l'étape (1a) de B78, sur `531aeb5`. Précision de forme : aucune règle acceptée (M1304 à M1308) ne change ; noms indicatifs.*

**(a) Point 2.4 : la liste des cinq contrôles est complète.** Des autres contrôles de `controler_rapport()`, aucun n'est repris :
- *éléments hors des sections* : il lit les sections du rapport courant, et refuserait à tort une construction d'une version admise mais ancienne ; un élément que l'adapter ne lit pas ne change pas le suivi ;
- *forme des sous-arbres hors de l'empreinte* : il juge aussi `execution` et `fiche/plateforme`, que l'adapter ne lit pas. Les deux chemins lus hors de l'empreinte, `fiche/versions/tablexp` et `fiche/empreintes/code`, relèvent du contrôle de forme du point 2.5 : chaîne unique, non manquante, sans attribut, d'encodage valide, sinon `construction_forme_non_admise`. Leur **valeur** n'est attestée par aucun contrôle : elle est reportée, et ne sert ni au calcul, ni à un refus, ni au rejeu ;
- *code de transition* : contenu dans la comparaison avec la transition du suivi (`table_transition_incompatible`), après le contrôle de forme ; ce chemin est dans l'empreinte.

**Forme (étape (1b)).** Les contrôles communs (classe, version, empreinte) sont **extraits** en une fonction que `controler_rapport()` et le suivi appellent, avec les versions admises en paramètre ; pas d'option qui saute des contrôles. L'ordre et les messages du rapport et de l'export ne changent pas.

**(b) Points 5.2 et 16 : `ETAPES_TABLE` reste `positionnement`, `validation`.** `attendus_cellules()` est la seule brique du module que le suivi appelle ; elle seule admet `suivi`, par sa propre liste. `controler_cle_table()`, `controler_entrees_validation()` et `apparier_table()` gardent ainsi leur erreur de programmation sous `suivi`, au lieu d'un refus qui dirait « Positionnement ». Vaut aussi pour l'annotation du même jour de l'ADR 0007, (e).

**Effet sur les résultats** : aucun.

## Annotation du 30 décembre 2026 (seconde) — codes de refus, empreinte du code manquante, contrôle commun (points 2.3, 2.5, 7.4, 9.3) ; précisions de fond d'`actuary` (points 5.5, 6.3, 7.3, 7.5, 8.3, 9.2, 9.4, 12.1) ; refus du recouvrement étendu aux agrégats (point 8.3, M1311) (#658)

*Rédigée par `architect-approfondi` (Opus, sans Fable) le 30/12/2026, sur trois questions de `coder-approfondi` à l'étape (1b) de B78 (code non commité, sur `fc1ff21`), puis sur l'avis d'`actuary` sur ce code (*rapporté* par la session). (a) à (c) : précisions de forme ; (b) corrige l'annotation précédente, (a). (d) à (i), (k) et (l) : précisions de fond, qui complètent les points cités sans changer une décision M1304 à M1308. (j) étend un refus accepté : **décidé par le mainteneur le 30/12/2026 (M1311)**.*

**(a) Point 7.4 : codes ajoutés.** Le point 9.2 prévoit le refus d'un paramètre « hors domaine » sans en donner les codes. La liste est complétée, selon l'usage du package (un code par paramètre, `<paramètre>_invalide`) :
- `module = "suivi"`, codes nouveaux : `origine_invalide`, `marge_invalide`, `recouvrement_invalide` ;
- `module = "suivi"`, codes repris de la construction (« motifs des contrôles réemployés ») : `plan_mal_forme`, `parametres_mal_formes`, `cle_table_invalide`, `niveau_invalide`, `tranches_age_invalides`, `replications_invalides` ;
- `module = "donnees"`, bloc `declarations` (point 9.3) : `declarations_mal_formees`, `usage_suivi_invalide`, `date_extraction_invalide`, `periode_construction_invalide`, `statistiques_demandees_invalides`, `changement_selection_invalide`, nouveaux ; `date_certification_invalide`, `echeance_validite_invalide`, `echeance_anterieure_certification`, repris de `controler_validite_usage()`. Ils gardent le module `donnees`, où le point 5.2 place ce contrôle (point 1.3).

*Écarté* : ramener ces refus à `parametre_inconnu`, qui désigne un **nom** inconnu, non une valeur ; ou à un code commun, qui obligerait à lire le message pour savoir quel paramètre corriger.

**(b) Points 2.3 et 2.5 : `fiche/empreintes/code` peut être manquante.** L'annotation précédente exigeait une chaîne non manquante : à tort. Le moteur écrit lui-même `NA` quand les sources étaient introuvables à l'installation (ADR 0011, cinquième annotation du 20/10/2026) : c'est une forme normale de la fiche. Le rapport figé, l'export et le rejeu admettent un tel objet ; le rejeu rend « non déterminable », car ce témoin n'est jamais un motif de refus (ADR 0012, point 3.6) (*mesuré* : objet avec fermeture, empreinte du code mise à `NA` ; le suivi seul le refusait). Et cette valeur ne sert à aucun calcul ni à aucun refus. **Règle** : chaîne unique, sans attribut, d'encodage valide, ou `NA_character_`. `NA` est reportée telle quelle dans `fiche/construction_suivie`, sans avertissement ; le rapport du suivi (#661) l'écrit « non calculée, sources introuvables à l'installation ». Les autres chaînes de la liste restent non manquantes, `fiche/versions/tablexp` compris.

**(c) Forme du contrôle commun : deux fonctions.** L'annotation précédente disait « une fonction ». Le point 2.4 place le contrôle de la représentation (3) entre la version (2) et l'empreinte (4), et ce contrôle n'existe que pour le suivi. Une fonction unique demanderait une option qui le saute, exclue ; l'ajouter au rapport et à l'export changerait leurs refus. Deux fonctions sont donc la bonne forme : classe et version, qui rend la fiche ; puis intégrité, qui la reçoit. L'ordre est ainsi porté par les arguments.

**(d) Points 9.2 et 12.1 : `niveau` requis si et seulement si `recouvrement` vaut `aucun`.** Sinon, refus `parametre_inattendu`, et `suivi/parametres/niveau` vaut `NA_real_`. Motif : hors de `aucun`, ni borne ni test n'est produit (point 8.2), et un paramètre sans effet n'est pas admis. La règle n'est pas celle de `graine` et de `replications` : sous `aucun`, avec une table `avec_marge` sans table avant marge, aucun test n'est produit, mais les bornes du rapport le sont, et `niveau` reste requis.

**(e) Point 7.3 : phrase corrigée.** « Le classement dépend de la table, non des décès : il ne biaise pas O/A » est faux pour `evenement_sans_exposition` : une cellule sans exposition n'y est classée que si elle porte un décès, et l'écarter **abaisse** O/A. L'état ne naît que sous la recette `agregats`. Pour les autres motifs, la phrase tient. Le classement ne change pas : ces décès sont comptés dans `non_compares` et cités par `suivi_ages_non_compares`. *[31/12/2026 : « que sous la recette `agregats` » est inexact ; voir (aj).]*

**(f) Point 6.3, `structure` : la comparaison à la construction porte sur l'exposition seule.**
- Exposition centrale **reçue** des deux côtés, cellules non comparées comprises. L'objet `construction` ne porte pas d'attendus sous la table suivie.
- La structure du suivi garde ses parts de E et de A ; A porte sur les cellules comparées.
- Âges de la construction sous la première borne de `tranches_age` : une ligne « avant la première tranche ».
- Modalité présente d'un seul côté : gardée, exposition nulle de l'autre. Clés communes seules, comme au point 6.3.
- Construction sans exposition centrale : comparaison « non produite », avec son motif. Aucun repli sur l'exposition initiale.

**(g) Points 7.5 et 9.4.** `suivi_annee_incomplete` ne naît que si `par_annee` est vrai : sinon aucune ligne par année n'est produite, et `suivi_duree_non_annuelle` signale déjà une période qui n'est pas un nombre entier d'années. La règle d'E3.8 vaut pour les déclarations du suivi : une échéance antérieure à la date de certification est refusée (`echeance_anterieure_certification`). Elle compare deux dates déclarées ; aucune échéance n'est calculée.

**(h) Point 8.3 : période de construction déclarée en partie** (origine `reference`). Une seule borne déclarée compte pour un jour : c'est le seul chevauchement qu'elle établit.

*Mention du rapport (#661), condition fixée par `actuary`*, sous l'origine `reference` et `aucun` déclaré : « La période de construction de la table n'est pas déclarée en entier : son chevauchement avec la période de suivi n'a pas pu être écarté. » Elle paraît dans trois cas : aucune borne déclarée ; début seul, antérieur au début du suivi ; fin seule, postérieure à la fin effective du suivi. Dans les autres cas, la borne déclarée écarte le chevauchement ou l'établit. Elle ne paraît jamais si `suivi_recouvrement_periodes` est né, (k) compris.
- **Champ** : `fiche/declarations/mention_periode_construction`, logique unique, toujours présent (`FALSE` hors de ces cas et sous l'origine `construction`), à côté de `mention_best_estimate` (point 10.2). Il est évalué une fois, avec le contrôle du recouvrement ; le rapport le lit sans rien évaluer. Codé à l'étape (5) ; `VERSION_FICHE_SUIVI` reste 1 (point 10.1).

**(i) Point 5.5 : sommes entre lignes.** La tolérance relative de 1e-12 vaut pour l'exposition et pour les attendus, non pour la somme des écarts O − A, qui peut être proche de zéro : son erreur se rapporte à A.

**(j) Point 8.3, recette `agregats` : refus étendu (accepté le 30/12/2026, M1311).** Des agrégats ne portent pas de dates : hors du rôle `annee`, la période déclarée ne sélectionne aucune ligne. Deux périodes déclarées disjointes n'empêchent donc pas de compter les mêmes décès, et le contrôle accepté ne le voit pas. *Mesuré* : le même agrégat, passé à la construction puis au suivi sous deux périodes disjointes et `aucun`, donne O/A = 1 exactement (1 535 / 1 535, *rapporté* d'`actuary` ; 2 118 décès des deux côtés, essai d'`architect`), sans avertissement de recouvrement ; avec le rôle `annee`, deux périodes qui se partagent l'année 2019 la comptent en entier des deux côtés, sans avertissement non plus.
- **Règle**, sous la recette `agregats`, `aucun` déclaré et même empreinte des données :
  - sans rôle `annee` : refus `recouvrement_contredit`, quelles que soient les périodes ;
  - avec le rôle `annee` : refus si les deux périodes effectives ont une année civile commune ; années disjointes admises.
- Les autres recettes, qui lisent des dates, gardent la règle du point 8.3.
- *Écartés par le mainteneur* : avertir seulement ; ne rien changer.

**(k) Points 7.5 et 8.3 : `suivi_recouvrement_periodes` naît aussi sur une année civile commune, quand un côté est en agrégats** (précision de fond d'`actuary`, non une décision du mainteneur ; (j) n'est pas étendu). Un agrégat annuel ne se coupe pas au jour : deux périodes disjointes au jour peuvent partager une année. *Rapporté* d'`actuary` : 98 décès de 2019 comptés des deux côtés, sans avertissement. L'avertissement naît quand sont réunis :
- `aucun` déclaré, et aucun refus `recouvrement_contredit` ;
- pas de chevauchement au jour : sinon l'avertissement du point 8.3 naît seul, avec son texte ;
- un côté au moins en agrégats : recette `agregats` pour le suivi ; `fiche/unite_observation` égale à `non_determinee` pour la construction (chemin déjà lu, point 2.3 ; seule la recette `agregats` écrit cette valeur). Sous l'origine `reference`, seul le côté du suivi est connu ;
- une année civile commune aux deux périodes, bornes effectives comprises. Une borne unique ne compte que pour son année.

Le rôle `annee` n'est pas une condition. Même code, un seul avertissement au plus ; le texte de ce cas dit que le chevauchement tient à l'année commune. Il est visé par `actuary`.

**(l) Points 3.3, 7.4 et 7.5 : table avant marge égale à la table suivie** (constat de l'audit, précision de fond d'`actuary`). Origine `reference`, `marge` déclarée `avec_marge` :
- **Même clé** pour `cle` et `avant_marge` : la déclaration se contredit. Refus `marge_incoherente`, jugé sur le plan seul.
- **Clés distinctes** : les `qx` des deux tables sont comparés à l'identique, sans tolérance, par modalité de sexe. `suivi_table_avec_marge` naît toujours ; son texte dépend de l'écart :
  - aucun taux ne diffère : admis, avec un texte propre (marge neutre, ou même table donnée deux fois : l'outil ne peut pas les distinguer) ;
  - une seule modalité diffère : le texte ne cite qu'elle ;
  - sinon : il cite la table.
- `marge`, `table_testee` et le plafond `sans_objet` d'`intervalles` (point 6.3) suivent la déclaration : ils ne changent pas.
- **Origine `construction` : inchangée.** Le facteur y est connu : une marge neutre partout se lit `sans_marge`, sans avertissement. La phrase du point 7.5, « ne naît pas d'une marge neutre partout », ne vaut que pour cette origine.
- *Limite acceptée* : une table avant marge arrondie autrement diffère au dernier chiffre, et compte comme différente.

**Effet sur les résultats** : aucun sur `construire_table()` et R1 à R36. Pour le suivi, non encore livré : (b) admet des constructions refusées par la première écriture du code ; (d) et (g) changent un refus et un avertissement ; (j) étend un refus ; (k) étend un avertissement ; (l) étend un refus et précise un texte.

**Suite de la seconde annotation, 30/12/2026, après sa publication (`c16643f`).** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `74b9260`. (m) est une décision du mainteneur (M1312) ; (n) et (o) sont des précisions d'`actuary`. (a) à (l) ne sont pas réécrits.*

**(m) Point 8.3 et (j) : le refus vaut aussi pour les mêmes agrégats présentés autrement (accepté le 30/12/2026, M1312).** L'empreinte des données dépend de l'ordre des lignes, du type des colonnes et des rôles : le même fichier trié autrement n'est pas reconnu par (j). *Mesuré* (script d'`actuary` relancé) : fichier retrié, ou mêmes décès répartis sur un segment de plus : O/A = 1, sans avertissement de recouvrement.
- **Conditions**, toutes réunies : origine `construction` ; `aucun` déclaré ; empreintes différentes (sinon (j)) ; suivi sous la recette `agregats`, sans rôle `annee` ; `fiche/unite_observation` de la construction égale à `non_determinee` ; `exposition_centrale` présente dans la construction.
- **Comparaison** : décès et exposition centrale des deux tables d'exposition, sommés par (clés de segmentation communes, âge), sur les cellules à exposition ou à décès. Refus `recouvrement_contredit` si les cellules sont les mêmes, les décès exactement égaux, et l'exposition égale à max(1e-12 ; 8·n·ε) près en relatif, n étant le nombre de lignes sommées (celui de la plus longue des deux tables). Les périodes n'interviennent pas, comme en (j). Le message dit que ce sont les contenus qui sont égaux, non l'empreinte.
- **Moment** : après l'étape `exposition` du suivi, avant tout autre calcul de `calculer_suivi()`. « Avant toute étape » (point 8.3) reste vrai pour les contrôles sur l'empreinte et sur les périodes ; ce contrôle-ci lit une table que l'étape produit.
- **Lieu** : module `validation`, une fonction propre appelée par `calculer_suivi()`. L'orchestration transmet les conditions lues dans le plan, les rôles et la recette ; elle ne somme ni ne compare. L'adapter « construction » rend la table lue, décès compris.
- **Chemins lus** : aucun de plus. `etapes/exposition/resultat/exposition` (clés, `age`, `evenements`, `exposition_centrale` facultative), `fiche/plan/segmentation` et `fiche/unite_observation` sont déjà dans `CHEMINS_CONSTRUCTION_SUIVIE` (*vérifié*).
- *Limites.* Un fichier commun en partie seulement, ou dont l'exposition est arrondie, n'est pas reconnu (*mesuré* : une ligne en moins, ou exposition arrondie à 0,01, passe). Avec le rôle `annee`, un fichier retrié n'est pas refusé : (k) avertit si une année est commune. Une coïncidence est négligeable sur une table entière (112 cellules, exposition identique : probabilité de l'ordre de 1e-120, *calculé*), mais non sur quelques cellules à exposition ronde (3 cellules de 2 décès attendus, exposition identique : environ 0,9 %, *calculé*) : l'utilisateur déclare alors le rôle `annee`.
- *Écartés par le mainteneur* : avertir seulement ; écrire la limite sans refuser.

**(n) Point 11.5 : mention du rapport (#661)**, sous la recette `agregats` sans rôle `annee` et `aucun` déclaré, pour les deux origines : « Les agrégats du suivi ne portent ni date ni année : l'outil ne peut pas établir que leurs décès sont ceux de la période déclarée, ni qu'ils n'ont pas servi à la construction. L'absence de recouvrement repose sur la déclaration de l'utilisateur. » **Champ** : `fiche/declarations/mention_agregats_sans_annee`, logique unique, toujours présent, évalué une fois comme celui de (h) ; codé à l'étape (5).

**(o) Point (l) confirmé** : sous l'origine `reference`, le plafond d'`intervalles` est `sans_objet` dès que la marge est déclarée `avec_marge`, même si aucun taux ne diffère (validé par `actuary`).

**Effet sur les résultats** : aucun sur `construire_table()` et R1 à R36 ; pour le suivi, (m) étend un refus.

**Suite, étape (2) (#659), 30/12/2026.** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur le code non commité (tête `9f6ac67`). Précisions de forme ; (a) à (o) ne sont pas réécrits.*

**(p) Point 6.3, `lignes` : bornes de l'écart.** La table porte aussi `ecart_borne_inf` et `ecart_borne_sup`, que demande la spécification (§ 2.1) : bornes du rapport × A, moins A. Elles sont produites ou manquantes en même temps que celles du rapport. Le groupe d'une ligne se lit dans ses colonnes de clés (sexe, segment, année, tranche, état de l'âge), manquantes quand le regroupement ne les emploie pas.

**(q) Point 6.3 : listes fermées des états.**
- `lignes/etat` : `produite` ; `recouvrement_declare`, `recouvrement_inconnu` (point 8.2) ; `aucune_cellule_comparee`, qui l'emporte sur les autres.
- `intervalles/etat_plafond` : `sans_intervalle` (aucun intervalle compté), qui l'emporte ; `sans_objet` (table suivie avec marge, (l) et (o)) ; `produite`. Le plafond n'a de valeur que sous `produite`. Les lignes ventilées par sexe sous une table unique sont décomptées à part (`intervalles_non_comptes`).
- `structure/etat_construction` : `produite` ; `construction_inconnue` (origine `reference`) ; `exposition_centrale_absente` (f) ; `cle_non_commune` (axe que la construction ne distingue pas). C'est le « motif » de (f). Hors de `produite`, l'exposition de la construction est manquante.
- `structure/modalite` : modalité de la clé, première borne de la tranche, ou `avant_premiere_tranche` (f).
- `lignes_exclues/motif` : `total` (lignes distinctes), puis les règles d'exclusion du plan.

Le rapport (#661) choisit ses mentions sur ces valeurs : en ajouter une est une annotation, avec sa mention.

**(r) Points 2.3 et 2.5 : `table/zone_fermee` sort des chemins lus.** Rien ne l'emploie : les lignes par état de l'âge lisent `table/valeurs$etat`, et le rapport ne lit que l'objet `suivi`. Un chemin contrôlé sans emploi peut rendre une construction ancienne insuivable, sans aucun gain. Le retrait ne peut refuser aucune construction admise. Il se fait avant la fusion, donc avant tout usage de la liste. `table/axes` reste : son contrôle refuse une table à un autre axe que l'âge.

**Effet sur les résultats** : aucun sur `construire_table()` et R1 à R36.

**Suite, 31/12/2026 : limite de (m), et formes de l'étape (3) (#660).** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `9f6ac67` et l'arbre de l'étape (2), avant le code de (3). (s) : constat de l'audit. (t) à (v) : fond d'`actuary` (avis sur l'étape (2)), forme d'`architect`.*

**(s) Limite de (m).** Des modalités renommées sous une clé de segmentation commune (un segment « A » devenu « 1 ») ne sont pas reconnues comme le même contenu : la comparaison se fait sur la valeur des clés.

**(t) Points 5.4 et 6.3 : table `ages`.** Une ligne par (table, clés de la table, âge), les lignes d'une même modalité à la suite, par âge croissant.
- **Écarter avant de réunir** : pour chaque table, seules ses cellules comparées entrent dans le cumul. Les sommes de `ages` égalent la ligne `global` de la même table : exactement pour O, à 1e-12 près en relatif pour A et E.
- **Colonnes** : `table` ; clés de la table ; `age` ; `exposition_centrale` ; `observes` ; `attendus` ; `ecart` ; `rapport` ; `observes_fluctuation_inf`, `observes_fluctuation_sup` ; `cellules` (cellules de la grille réunies) ; `etat_age` (état de l'âge lu dans la table : `estimee`, `remplacee` ou `extrapolee` ; `NA` sous l'origine `reference`) ; `etat_fluctuation`.
- **Bornes de fluctuation** : elles portent sur le **nombre de décès observés** à cet âge si la table est juste, non sur le rapport ; quantiles exacts de la loi de Poisson de moyenne A, au `niveau` du plan (`fluctuation_inf_exacte`, `fluctuation_sup_exacte` de `statistiques_validation()`). Leur statut dit qu'elles valent âge par âge, non pour tous les âges ensemble ; il écrit « sous l'hypothèse testée », jamais « si la table est juste ».
- **`etat_fluctuation`** : `produite` pour la table testée ; `table_non_testee` pour l'autre, et pour toutes quand `table_testee` vaut `aucune` ; bornes alors manquantes. `ages` est rendue dans tous les cas.

**(u) Points 3.3, 5.4 et 6.3 : table `tests`.**
- **Appel** : `statistiques_validation()`, inchangée, une fois, sous la relation `independante`, sur les lignes `ages` de la table testée. Une seule règle : μ = A/E et q = −expm1(−μ). Séquence des signes et des suites : la modalité des clés de la table.
- **Colonnes** : `statistique`, `grandeur`, `valeur`, `erreur_monte_carlo`, `etat`, `statut`. L'erreur de Monte-Carlo est une **colonne**, renseignée sur les seules lignes `p_monte_carlo` : elle n'est plus une grandeur (point 5.4 précisé).
- **Lignes**, liste fermée, dans cet ordre, toujours présentes, sous les noms de la validation *(01/01/2027 : liste du X² remplacée, 13 lignes → 14 ; voir (am))* :
  - `khi2_pearson` : `cellules`, `statistique`, `esperance_h0`, `p_monte_carlo` ;
  - `signes` : `positifs`, `negatifs`, `nuls`, `effectif`, `esperance_positifs_h0`, `p_monte_carlo` ;
  - `runs` : `sequences`, `runs`, `p_monte_carlo`.
- **`esperance_h0`** de X² : le nombre de cellules. Le texte ne parle pas de degrés de liberté.
- **`etat`** : `produite` ; `aucun_residu_non_nul` (rendu par la brique) ; et, pour toute la table, si les tests ne sont pas produits, valeurs manquantes et un seul de ces états, dans cet ordre : `recouvrement_declare`, `recouvrement_inconnu` ; `table_avec_marge` (aucune table sans marge connue) ; `aucune_cellule_comparee` (la table avant marge, seule testée, n'en a pas). Ce dernier cas n'est pas un refus : `statistiques_validation()` n'est pas appelée, rien n'est tiré, et `table_testee` reste `avant_marge`.
- **Statuts** :
  - p de Monte-Carlo : niveau au plus α sous H0, exposition fixe ; asymptotique sous le modèle de survie. La plus petite valeur possible est 1/(B + 1), B étant le nombre de réplications ; pour les signes, dont la p est centrale, c'est 2/(B + 1) (*mesuré* : 0,1 et 0,2 pour B = 9) ;
  - signes et suites : ils réagissent aussi au niveau général. Si O/A s'écarte nettement de 1, ils ne disent rien de plus que le rapport global.

**(v) Points 6.2, 6.4 et 12 : hypothèse nulle, graine, tirages.**
- **`suivi/parametres/hypothese_nulle`** : texte fixe du moteur, visé par `actuary` : pour chaque âge et chaque modalité de la table, les décès observés suivent une loi de Poisson dont la moyenne est le nombre attendu sous la table testée, exposition et table tenues pour fixes. Dès que la table n'a pas la clé `sexe`, que le suivi soit segmenté par sexe ou non, une phrase de plus : les tests portent sur l'âge, sexes réunis, et supposent la même répartition entre sexes que celle de la table. `NA_character_` quand les tests ne sont pas produits.
- **Graine** : l'orchestration passe `graine = plan[["graine"]]` (`NULL` si absente) à `calculer_suivi()`, qui la passe à `statistiques_validation()`, seule à tirer. Ni l'orchestration ni le suivi n'appellent `sous_graine()`.
- **`suivi/diagnostics/tirages`** : integer, nombre de réplications effectuées ; `0L` sans test.
- **`fiche/graine_mention`** : elle dit ce qui s'est passé, d'après `tirages`. Trois textes : graine du plan ; aucun test prévu par le plan, aucun tirage ; graine du plan non employée, la table testée n'ayant aucune cellule comparée, aucun tirage. La graine reste requise et reportée dans ce dernier cas : la règle du point 12.1 se lit dans le plan seul.

**Forme du code.** Une fonction pour `ages` et une pour `tests`, dans `validation` ; `calculer_suivi()` les appelle et assemble. *Essayé* hors du dépôt, sur une construction avec marge et des agrégats de quatre années : 113 cellules du cumul, sommes égales au global, espérance de X² égale à 113, générateur de la session intact.

**Effet sur les résultats** : aucun sur `construire_table()` et R1 à R36 ; `statistiques_validation()` n'est pas modifiée.

**(w) Points (t) et 6.2, précisions de l'étape (3)** (31/12/2026, `architect-approfondi`, Opus, sur `371e587` et l'arbre de (3)). Les bornes `observes_fluctuation_inf` et `observes_fluctuation_sup` sont en `double`, comme dans la validation : ce sont des quantiles, à valeurs entières, manquants hors de la table testée ; `observes`, décompte, reste en `integer`. `suivi/parametres/statuts` décrit les tables que l'objet porte : ses lignes `ages` et `tests` y sont toujours, comme ces tables ; seule `ages/fluctuation` disparaît sans bornes, comme `lignes/bornes`. Que les tests soient produits ou non se lit dans `tests/etat`.

**(x) Point (u) : erreur de Monte-Carlo de la p des signes** (constat de l'audit de l'étape (3), confirmé par `actuary`, 31/12/2026). *[02/01/2027 : lieu du calcul changé par #666 ; voir (av)]* Dans `tests`, elle vaut √(B p (2 − p)) / (B + 1), et `tests_suivi()` la calcule.
- **Raison** : cette p est centrale, le double de la plus petite de deux proportions ; son erreur est le double de celle de cette proportion, p/2. La formule de la brique, √(B p (1 − p)) / (B + 1), est celle d'une proportion simple : elle reste juste pour X² et les suites. Pour les signes, elle est trop petite d'un facteur √((2 − p)/(1 − p)), au moins √2 (*vérifié* par simulation : 200 000 tirages, B = 499, p de 0,02 à 0,6). Près de p = 1, la formule corrigée surestime l'erreur, car p est plafonnée à 1.
- **`statistiques_validation()` n'est pas modifiée** et reste la seule source des statistiques, des p et du tirage. La corriger change des valeurs de R8, R9 et R10 : issue #666. Le calcul de `tests_suivi()` disparaîtra avec elle.
- R37 et R38, créées ensuite, porteront la bonne valeur.

**Suite, avant l'étape (5) (#661), 31/12/2026 : fiche, rejeu, contrôle avant le rendu, rapport, références.** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `f8e0eb3`, avant tout code de (5). Précisions de forme des points 6, 7.4, 10, 11 et 13 ; (a) à (x) ne sont pas réécrits. Noms de fonctions et de constantes indicatifs ; sont fixés : drapeaux, codes, moments, éléments, identifiants et ordre des sections, clés des mentions. Textes : `regulatory`, puis `actuary`. Essais sur une copie de `f8e0eb3` installée à part, R 4.3.3, hors plateforme de référence.*

**(y) Point 10 : fiche.**
- **Drapeaux.** `fiche/declarations` se termine par `mention_best_estimate`, `mention_periode_construction` (h), `mention_agregats_sans_annee` (n), logiques uniques, toujours présents. Les deux derniers sont évalués une fois, par `controler_recouvrement_suivi()`, qui les ajoute à la liste qu'elle rend, sorties anticipées comprises ; l'orchestration les transmet à `assembler_fiche_suivi()`.
  - `mention_periode_construction` : origine `reference`, `aucun` déclaré, ni chevauchement au jour ni année commune relevés par cette fonction, et l'un des trois cas de (h). Sans borne déclarée, la fonction sort aujourd'hui avant tout jugement : ce cas doit rendre `TRUE`.
  - `mention_agregats_sans_annee` : recette `agregats`, sans rôle `annee`, `aucun` déclaré, quelle que soit l'origine.
- **Nature d'une fiche**, une seule fonction du module `rapport`, lue par `ecrire_fiche()` et `rejouer_fiche()` : *suivi* si `version_fiche_suivi` est présent et `version_fiche` absent ; *construction* sinon ; les deux présents, *double*.
- **Texte.** `lire_fiche()` ne change pas : l'aller-retour des fiches de R37 et R38 est déjà `identical()` (*mesuré*). `ecrire_fiche()` ne change que l'en-tête d'une fiche de suivi. Aujourd'hui il écrit « version_fiche : absente », omet trois champs dans la ligne `lecture`, et dit de rejouer par `construire_table()` (*mesuré*). Il écrira : `version_fiche_suivi` ; `representation` ; `lecture`, d'après `BLOCS_LECTURE_FICHE_SUIVI` ; `rejeu`, d'après `TEXTE_REJEU_FICHE_SUIVI`. `BLOCS_LECTURE_FICHE` et `TEXTE_REJEU_FICHE` ne changent pas.
- **`BLOCS_LECTURE_FICHE_SUIVI`**, partition d'`ORDRE_CHAMPS_FICHE_SUIVI` (test), affectation à valider par `actuary` :
  - calculé : `plan`, `declarations`, `transition_code`, `fin_effective`, `unite_observation`, `recette`, `convention`, `unite_exposition`, `par_annee` ;
  - hypothèses : `exclusions`, `nombre_lignes_exclues`, `avertissement_unite`, `hypothese_censure`, `hypotheses_recette`, `avertissements` ;
  - rejeu : `version_fiche_suivi`, `versions`, `plateforme`, `roles`, `provenance`, `provenance_mention`, `empreintes`, `tables_reference`, `construction_suivie`, `graine`, `graine_mention`, `generateur`.
- **Objet passé à la place de sa fiche.** Les refus existent, sous un message générique (*mesuré*) ; les motifs restent, le message nomme l'accès :

| Reçu | `ecrire_fiche()` : `serialisation_impossible` (`rapport`) | `rejouer_fiche()` : `fiche_non_conforme` (`construire_table`) |
|---|---|---|
| objet `suivi` | passer `x$fiche` | passer `x$fiche` |
| objet `rejeu` portant `suivi` | passer `r$suivi$fiche` | passer `r$suivi$fiche` |
| objet `construction`, ou `rejeu` portant `construction` | inchangé | inchangé |

**(z) Points 7.4 et 10.4 : rejeu.** Une seule fonction, `rejouer_fiche(donnees, fiche, tables_reference = NULL, construction = NULL)`, à branches explicites ; pas de seconde copie.
- **Première couche**, `controler_plan_roles_suivi(donnees, roles, plan, provenance)` : le début de `controler_entrees_suivi()`, sans changement d'ordre ni de message, de `valider_plan_suivi()` à la convention d'âge, puis `canoniser_plan_suivi()`. Elle rend les valeurs de `controler_plan_roles()` et `plan_suivi`. `controler_entrees_suivi()` l'appelle, puis juge l'origine, les tables ou la construction, et les clés.
- **Ordre**, contrôles nouveaux en gras :

| Contrôle | Fiche de construction | Fiche de suivi |
|---|---|---|
| 1, nature des arguments | inchangé ; **les deux champs de version présents : `fiche_non_conforme`** | idem |
| 2, forme des champs lus | inchangé | mêmes champs, `version_fiche_suivi` à la place de `version_fiche`, sans `decalages_age` ; **`construction_suivie` : champ présent, `NULL` ou liste dont `empreintes/resultat` et `empreintes/representation_resultat` sont des chaînes uniques** |
| 3, version | inchangé | `VERSIONS_FICHE_SUIVI_REJEU`, version courante seule ; `version_fiche_non_admise` |
| **3 bis, argument `construction`** | **non `NULL` : `construction_inattendue`** | **`fiche/construction_suivie` `NULL` et argument reçu : `construction_inattendue` ; l'inverse : `construction_suivie_absente`** |
| 4 et 5, algorithme, représentation | inchangés | idem |
| 6, première couche | `controler_plan_roles()` | `controler_plan_roles_suivi()` |
| 7 et 7 bis, données, tables | inchangés | idem |
| 7 ter | décalages d'âge, inchangé | **identité de la construction : `construction_suivie_discordante`** |
| 8, une seule fois | `construire_table()` | `suivre_experience()` |

- Une fiche sans aucun champ de version suit le chemin de la construction : son refus garde son message.
- **Modules** : les trois refus nouveaux portent `construire_table`, comme tous ceux de `rejouer_fiche()` ; le point 7.4 les disait à tort sous `rapport`.
- **`construction_suivie_discordante`** : `controler_classe_version()` sur l'objet reçu (livrable `table_suivie`, `VERSIONS_FICHE_SUIVIES`), puis ses `empreintes/representation_resultat` et `empreintes/resultat` **consignées**, comparées à celles de `fiche/construction_suivie`. Le reste du point 2.4, dont l'empreinte recalculée, est fait une fois, par `suivre_experience()`, avant toute étape : un objet altéré à empreinte consignée intacte y est refusé `objet_modifie`. La garantie du point 10.4 est la même, sans recalculer deux fois une empreinte de 5,8 s à 3·10⁶ têtes (mesure V). Le message dit la limite du point 10.5.
- **Après l'appel** : empreintes des données, des tables et de la construction suivie égales à celles du rejeu, sinon erreur de programmation.
- **Objet rendu** : classe `rejeu`, `list(suivi, bilan)`. Bilan de 16 lignes, mêmes colonnes et même ordre ; trois noms changent : `version_fiche_suivi`, `entrees_suivi`, et `construction_suivie` au rang de `decalages_age` (« sans objet » sous l'origine `reference`). Empreintes des données et du résultat, témoins : fonctions existantes.
- *Mesuré* : `suivre_experience()` sur les rôles, le plan et la provenance de la fiche (relue de son texte pour R37) rend l'objet `identical()` hors `execution`.

**(aa) Point 11.3 : contrôle avant le rendu.**
- **`controler_classe_version()`** prend de la classe, dans une table fermée, deux valeurs : le champ de version (`version_fiche` ou `version_fiche_suivi`) et l'origine citée (« rendu par construire_table(), ou élément construction… », ou « rendu par suivre_experience(), ou élément suivi du résultat de rejouer_fiche() »). Sans cela, un objet `suivi` valide est refusé « version de fiche absente » (*mesuré*).
- **`LIVRABLES_CONTROLE`** gagne l'entrée `rapport_suivi`, et deux textes par entrée, aujourd'hui écrits en dur dans les contrôles : « objet modifié après sa construction » et « objet construit par ». Les trois entrées existantes gardent leurs mots.
- **`controler_rapport(x, livrable, classe)`** garde ses sept contrôles et leur ordre. Dépendent de la classe : la version admise, les champs de premier niveau, la liste des sections. Les contrôles 3, 5, 6 et 7 passent déjà sur un objet `suivi` (*mesuré*).
- **Contrôle 4 du suivi** : refus `rapport_objet_invalide`, chemin cité,
  - de tout élément qu'aucune racine ne couvre : premier niveau (`etapes`, `suivi`, `avertissements`, `fiche`, `execution`), `etapes/*`, `fiche/*`, `suivi/*`, `suivi/resultat/*`, `suivi/diagnostics/*` ;
  - **de toute racine absente**, sauf `fiche/hypotheses_recette`, conditionnel : sinon une mention qui dépend d'un état disparaîtrait sans bruit. Ce second refus ne vaut que pour le suivi.
- **Liste fermée** : `SECTIONS_RAPPORT_SUIVI`, de mêmes colonnes utiles que `SECTIONS_RAPPORT`.

**(ab) Points 11.1 et 11.4 : document.** *[02/01/2027 : ordre des sections changé, M1327 ; voir (ar)]* `ecrire_rapport(x)` : classe exacte `suivi`, document du suivi ; sinon, chemin actuel. Le squelette HTML (en-tête, sommaire, sections, octets) devient une fonction commune aux deux. La section « Rapport figé du suivi » de `R/rapport.R` se place entre `ecrire_rapport()` et l'export : elle reste sous le contrôle statique du test (aucun `format`, `sprintf`…).

| Ordre | Section | Racines | Mentions (clés de (ac)) |
|---|---|---|---|
| 1 | `portee` | — | `portee` ; `suivi/parametres/definition_attendus`, lue ; `best_estimate` ; `effet_financier` |
| 2 | `lecture` | — | `lecture_*` et `CONVENTIONS_TEXTE` |
| 3 | `table_suivie` | `fiche/tables_reference`, `fiche/construction_suivie` | `table_*`, `marge_*` |
| 4 | `declarations` | `fiche/declarations` | `declarations_*`, `recouvrement_*`, `selection_*` |
| 5 | `donnees_recues` | `fiche/roles`, `provenance`, `provenance_mention`, `recette`, `unite_observation`, `avertissement_unite` | `unite_*` |
| 6 | `plan` | `fiche/plan`, `transition_code`, `fin_effective`, `graine`, `graine_mention`, `generateur` | — |
| 7 | `fiche_hypotheses` | `fiche/convention`, `unite_exposition`, `par_annee`, `exclusions`, `nombre_lignes_exclues`, `hypothese_censure`, `hypotheses_recette`, `avertissements` | — |
| 8, 9 | `etape_donnees`, `etape_exposition` | `etapes/donnees` ; `etapes/exposition` | — |
| 10 | `avertissements` | `avertissements` | — |
| 11 | `parametres_suivi` | `suivi/parametres` (statuts compris) | — |
| 12 | `comparaison` | `suivi/resultat/lignes`, `intervalles` | `lignes_*`, `intervalle_*`, `plafond_*`, `suivis_repetes` |
| 13 | `non_compares` | `suivi/resultat/non_compares`, `lignes_exclues`, `suivi/diagnostics/identite` | `non_compares_*`, `lignes_exclues` |
| 14 | `tests` | `suivi/resultat/tests`, `ages`, `suivi/diagnostics/tirages` | `suivi/parametres/hypothese_nulle`, lue ; `tests_*`, `ages_*` |
| 15 | `structure` | `suivi/resultat/structure` | `structure_*` |
| 16 | `cellules` | `suivi/resultat/cellules` | — |
| 17 | `limites` | — | `jugement`, `duree_adhesion`, `non_produit` |
| 18 | `identification` | `fiche/version_fiche_suivi`, `empreintes`, `versions`, `plateforme` | textes communs |
| 19 | `rejeu` | — | `rejeu_*`, `TEXTE_REJEU_FICHE_SUIVI` |

- **Deux écarts à l'ordre du point 11.4.** (1) Pas de section « zone fermée » : ses lignes (`regroupement` `etat_age`) sont dans `lignes`, les dernières de chaque table ; les extraire serait un filtre, interdit par l'ADR 0012, point 2.2. Une mention les désigne. (2) Les ventilations et l'ordre « global, années, ventilations » sont ceux de la table `lignes`, rendue d'un seul tableau.
- **`cellules` est rendue en entier** : seul endroit où se lisent les taux de la table suivie, puisqu'elle n'est pas copiée (point 2.8). Sa taille dépend des âges, années et segments, non de la base : 136 ko sur 345 pour R38 (*mesuré*). `CHEMINS_STRUCTURE_SEULE` ne change pas. *[02/01/2027 : sous une table de génération, la table d'exposition est en structure seule ; voir (at), 1]*
- **Primitives** : `lignes_racines()` et `table_colonnes()`, inchangées.
- **Quantités absentes de l'objet** : les deux drapeaux de (y), et rien d'autre. **Conséquence pour les textes** : la mention « sens » ne peut pas dire si *cette* table donne plus ou moins de décès : il faudrait comparer deux valeurs au rendu. Elle s'écrit en règle de lecture, valable dans tous les cas (« un rapport inférieur à 1 signifie que… »). Aucun texte ne cite un nombre, sauf par renvoi au chemin qui le porte.

**(ac) Point 11.5 : mentions.** Textes dans **`MENTIONS_RAPPORT_SUIVI`**, constante nouvelle de la section, clés ASCII. `MENTIONS_RAPPORT_PAR_ETAT_DE` ne change pas : son MD5 est épinglé par les tests. Textes communs repris de `MENTIONS_RAPPORT` par référence, liste fermée : `racine_absente`, `structure_seule`, `structure_colonnes`, `structure_exclues`, `lecture_4`, `empreinte_algorithme`, `empreinte_donnees`, `empreinte_fichier`, `empreinte_resultat_code`, `plateforme`, `integrite`, `integrite_hors_1`, `integrite_hors_2`. Les autres parlent d'une construction ou d'étapes absentes.

*État fermé → mention* : clé `<préfixe>_<état>`, une par valeur **présente** dans la colonne, dans l'ordre de la liste fermée ; valeur sans clé : erreur de programmation. Un test compare les clés aux listes d'états. `ETATS_LIGNES_SUIVI` et `ETATS_FLUCTUATION_SUIVI`, aujourd'hui écrits en dur, deviennent des constantes de `validation`.

| Emplacement à remplir | Condition, lue dans l'objet |
|---|---|
| `titre_document`, et un titre par section | toujours |
| `portee` (P), `effet_financier` (F) ; `best_estimate` (B) | toujours ; `fiche/declarations/mention_best_estimate` |
| `lecture_1`, `_2`, `_3`, `_5`, `_6`, `_7_debut`, `_7_fin` | toujours |
| `table_reference`, `table_construction` | `suivi/parametres/origine` |
| `table_importee`, `table_embarquee`, `table_synthetique` | `statut` présent dans `fiche/tables_reference`. La première couvre les points 2.6 et 14.2, et la TF 00-02 importée |
| `table_code_manquant` (b) | `fiche/construction_suivie/empreintes/code` vaut `NA` |
| `marge_sans_marge`, `marge_avec_marge`, `marge_non_declare` | `suivi/parametres/marge` |
| `marge_avant_inconnue` ; `marge_neutre` | `avec_marge` et `avant_marge_connue` faux ; `sans_marge` et `avant_marge_connue` vrai |
| `table_unique_par_sexe` | code `suivi_table_unique_par_sexe` dans `avertissements/code` |
| `declarations_reportees`, `declarations_statistiques` | toujours |
| `selection_debut`, `selection_fin` | toujours ; encadrent `changement_selection`, écrit par l'écrivain |
| `recouvrement_aucun`, `_chevauchement`, `_inconnu` | `suivi/parametres/recouvrement` |
| `recouvrement_non_verifiable` | `aucun`, origine `reference` (point 8.3) |
| `recouvrement_periode_construction` (h), `recouvrement_agregats_sans_annee` (n) | les deux drapeaux |
| `unite_contrat`, `unite_non_determinee` | `fiche/avertissement_unite` non `NA`, selon `unite_observation` |
| `lignes_sens` | toujours |
| `lignes_produite`, `_recouvrement_declare`, `_recouvrement_inconnu`, `_aucune_cellule_comparee` | `lignes/etat` |
| `lignes_zone_fermee` | `etat_age` présent dans `lignes/regroupement` |
| `intervalle_table_exacte`, `suivis_repetes` | `recouvrement` vaut `aucun` |
| `plafond_produite`, `_sans_objet`, `_sans_intervalle` | `intervalles/etat_plafond` |
| `non_compares_lecture`, `lignes_exclues` ; `non_compares_deux_tables` | toujours ; `avant_marge_connue` |
| `tests_produite`, `_aucun_residu_non_nul`, `_recouvrement_declare`, `_recouvrement_inconnu`, `_table_avec_marge`, `_aucune_cellule_comparee` | `tests/etat`. La première porte la dépendance des trois tests et la lecture des signes et des suites quand O/A s'écarte de 1 ; les autres, la raison |
| `tests_table_avant_marge` | `table_testee` vaut `avant_marge` |
| `ages_produite`, `ages_table_non_testee` | `ages/etat_fluctuation` |
| `structure_produite`, `_construction_inconnue`, `_exposition_centrale_absente`, `_cle_non_commune` | `structure/etat_construction` |
| `jugement`, `duree_adhesion`, `non_produit` | toujours |
| `rejeu_1`, `rejeu_2`, `rejeu_3` ; `TEXTE_REJEU_FICHE_SUIVI` | toujours |

Hors du rapport, à viser aussi : l'entrée `rapport_suivi` de `LIVRABLES_CONTROLE`, les messages des trois refus de (z), et celui de `table_ponderee_non_suivie` (point 14.3). Un emplacement que `regulatory` ou `actuary` juge sans objet se retire, avec sa ligne ici.

**(ad) Point 11.7 : expressions proscrites.** Liste unique : les 23 expressions de l'avis d'`actuary` et les trois de `regulatory`, dans un fichier de `tests/unitaires/` ; aucune copie dans `R/`.
- **Trois niveaux** : (1) chaque expression refuse ses exemples ; (2) aucune ne frappe un texte fixe du suivi : `MENTIONS_RAPPORT_SUIVI`, titres, `TEXTE_REJEU_FICHE_SUIVI`, statuts, hypothèses, définition des attendus ; (3) aucune ne frappe un rapport rendu, ligne par ligne, balises remplacées par une espace et entités décodées, sur une série de cas aux déclarations neutres. Un compte vérifie que chaque clé paraît dans un cas au moins.
- **Deux locales.** Le script d'origine s'arrête sous la locale C. Forme à employer : `(*UCP)(?i)` et `perl = TRUE` sur des chaînes marquées UTF-8, sans `tolower()`. *Mesuré* : 46 exemples sur 46 refusés sous `C` et `C.UTF-8` ; aucune frappe sur les textes déjà rendus pour R37 et R38 (étapes, suivi, avertissements, fiche).

**(ae) Point 13 : R37 et R38.**
- **`aplatir_construction()`** admet la classe exacte `construction` ou `suivi`, et écrit la classe lue sous `@classe`. Le parcours suffit déjà : 316 chemins pour R38, aucun refus (*mesuré*). Trois compléments :
  - **`CHEMINS_JETON_MD5`** gagne `fiche/construction_suivie/empreintes/resultat` et `…/code`. Sans cela, R38 serait en écart à chaque commit qui touche `R/` ;
  - `fiche/construction_suivie/version_tablexp` est écartée, comme l'est `fiche/versions` ;
  - `TOLERANCES` : 39 chemins de type double sans classe, 36 sous `suivi/`, 3 sous `fiche/plan/suivi/` (*mesuré*). Clés qualifiées par `suivi/` et par `fiche/plan/suivi/`, avec un invariant de même forme que celui de `table/`. Classes proposées par `coder`, visées par `actuary`.
- **Plans** : dans une fonction à part, `plans_suivi_reference()`, chaque plan portant `nature = "suivi"` et `construction_suivie` (`NULL` ou `"R25"`). `plans_reference()` garde R1 à R36 seuls : les boucles de la batterie et des mesures, qui appellent `construire_table()` sur chaque plan, ne changent pas. Lisent les deux listes : `produire_references.R` et `references_orphelines()`. R25 n'est construite qu'une fois par script. Jusqu'à leur création, R37 et R38 sont des échecs attendus.
- **Observations communes**, entrée `suivi_reference`, tirée une fois : loi, portefeuille et rôles de `simuler_reference()` (100 000 têtes, moitié d'hommes, entrée de 20 à 75 ans, origine 01/01/2005), période du **01/01/2025 au 31/12/2027**, graine **22 710 800**.
- **Plan commun** : vivant → décès ; même période, délai 0 ; segmentation `sexe` ; exclusions `entree_manquante` et `sexe_manquant` ; `dernier_anniversaire`, `par_annee = TRUE` ; `aucun` ; niveau 0,95 ; tranches 20, 50, 70 ; 999 réplications.

| | R37 | R38 |
|---|---|---|
| Table | `tables_reference_r8()`, clé `tv`, `sans_marge`, sans table avant marge | objet de R25 |
| Graine des tests | **22 710 801** | **22 710 802** |
| Déclarations | toutes vides : drapeau (h) vrai | `usage_suivi` : les deux valeurs ; extraction 31/01/2028, certification 31/03/2025, échéance 31/03/2030 ; une statistique demandée, texte neutre |
| Ce qu'elle couvre | table importée, âges hors table, bornes, tests sur la table suivie | marge et table avant marge, zone fermée, tests avant marge, plafond `sans_objet`, structure comparée, construction suivie, mention B |
| O ; A ; O/A, global (*mesuré ici, non une référence*) | 1 568 ; 1 590,44 ; 0,98589 ; 44 décès non comparés | après marge : 1 612 ; 1 757,87 ; 0,91702. Avant : 1 622,59 ; 0,99347 |

- **Graines** : les trois sont dans 22 710 800 à 22 710 999, plage libre de B78 ; à déclarer dans `graines_admises.csv` si `graines.R` le demande. Chaque suivi prend environ une seconde.
- **Création** : sur la CI seule, deux productions comparées, visa du mainteneur (étape (R)). Rien n'est créé par la présente annotation.

**(af) Point 16 : effet sur la construction, et preuve.** Aucun effet attendu sur R1 à R36, sur les octets de leurs fiches, rapports et exports, ni sur un message d'une construction. *Hypothèse*, à prouver au commit de (5) :
1. comparaison de R1 à R36 par la batterie, sans régénération ;
2. octets : `ecrire_fiche()`, `ecrire_rapport()` et `ecrire_table_finale()` sur R1 à R36, avant et après, l'empreinte du code remplacée par un jeton ; MD5 égaux. *Essayé* : deux copies qui ne diffèrent que par un commentaire de `R/` donnent les mêmes MD5 pour R1, R13 et R25 ;
3. messages : `test_rapport.R`, `test_export.R`, `test_rejeu.R`, `test_serialisation.R`, `test_tables_reference.R` et les tests des refus de `test_suivi.R` passent **sans qu'un attendu existant soit modifié**, sauf la signature de `rejouer_fiche()`, épinglée dans deux d'entre eux ; MD5 des mentions et de `TEXTE_REJEU_FICHE` inchangés ;
4. `graphe_modules.R` non modifié et vert.

Pour le suivi, non encore livré, l'empreinte du résultat change : deux champs de plus dans la fiche. `VERSION_FICHE_SUIVI` reste 1 (point 10.1).

**(ag) Textes de #661 : ce qu'ils changent à (u), (y), (ac) et (ad)** (31/12/2026, `architect-approfondi`, Opus, sur `4990690`, avant le code de (5)). Textes de `regulatory-approfondi` et d'`actuary-approfondi`, relus l'un par l'autre, sans divergence restante : 71 textes, dont `TEXTE_REJEU_FICHE_SUIVI`, plus les titres de section (*rapporté*). *Vérifié* : leurs conditions s'évaluent sans erreur sur les objets de R37 (32 affichés) et de R38 (42), drapeaux (h) et (n) non encore codés.
- **(y), blocs de lecture** : `tables_reference` et `construction_suivie` passent de « rejeu » à « calculé », après `declarations`. Dans un suivi, la table est l'objet du calcul. Le reste de la partition est validé par `actuary`.
- **(y), drapeau de plus** : `fiche/declarations/mention_certification`, juste après `mention_best_estimate`, évalué une fois par un prédicat de `donnees` sur `usage_suivi`. Les textes proposaient que le rapport cherche `suivi_certification` dans le plan ; or une mention d'usage se choisit sur un drapeau, comme `mention_best_estimate` (point 10.2), et les prédicats d'usage sont dans `donnees`. Le texte affiché est le même.
- **(ac), clés ajoutées** :

| Clé | Section | Condition |
|---|---|---|
| `best_estimate_sources` | `portee` | celle de `best_estimate` |
| `certification`, `certification_sources` | `portee` | `fiche/declarations/mention_certification` |
| `declarations_construction` | `declarations` | origine `construction` |
| `recouvrement_controle_partiel` | `declarations` | `aucun`, origine `construction` |
| `table_sans_sexe` | `table_suivie` | `sexe` absent de `suivi/parametres/cles_appariement` |

- **(ac), clés retirées** : `recouvrement_aucun` (contenu dans `recouvrement_controle_partiel` ou `recouvrement_non_verifiable`, dont une seule paraît) ; `table_unique_par_sexe` (dans `table_sans_sexe`) ; `duree_adhesion` (dans `non_produit`) ; `lignes_produite` (elle énumérait les colonnes du tableau).
- **(ac), exception nommée** à « état fermé → mention » : `lignes/etat` = `produite` n'a pas de mention. Le test porte cette exception, et elle seule.
- **(ac), conditions** :
  - `declarations_statistiques` : seulement si `fiche/plan/declarations/statistiques_demandees` n'est pas vide. La lecture se fait dans le plan, où un champ vide est de longueur nulle ;
  - `unite_non_determinee` : condition inchangée, texte court.
- **(ac), `rejeu_2`** : forme confirmée contre (z) : quatre arguments, contrôles avant l'appel unique, éléments `suivi` et `bilan`. L'argument `construction` n'existe pas encore dans le code (*vérifié*) : à relire au commit de (5).
- **(aa)** : `rapport_suivi` porte en plus le texte du second refus du contrôle 4, racine absente.
- **(ad)** : la liste compte **33 expressions**, et non 26 : N4 à N10 s'ajoutent (recouvrement « vérifié », table « homologuée », validité « dépassée », « déviation de la table », niveau « usuel » et degrés de liberté, A335-1, formes négatives). Toute mention retouchée repasse le contrôle.
- **(u)** : X² réagit lui aussi au niveau général. Avec un facteur de 1,1 et 1 000 décès attendus, il rejette dans 36,4 % des cas, les suites dans 12,3 % (simulation d'`actuary`, *rapporté*). Le statut de `khi2_pearson/p_monte_carlo`, dans `GRANDEURS_TESTS_SUIVI`, reçoit la phrase que portent déjà les signes et les suites. À faire au commit de (5), avant R37 et R38.

**Dépend de #662** : surtout la dernière phrase d'`intervalle_table_exacte` ; autres cas dans l'avis d'`actuary` sur les textes, § 6.

**Demandé au mainteneur, non obtenu à ce jour** : la mention `certification`, qui cite des règles professionnelles de 2004 et 2015 (un refus retire ses deux clés et leur drapeau) ; le critère de #661 sur l'orientation 87 ; une ligne à #664 sur la table pondérée par les montants (point 14.3 (a)). *31/12/2026, plus tard le même jour* : les trois accords sont obtenus, M1315 pour la mention `certification`, M1313 pour le critère de #661, M1314 pour la ligne de #664 (*rapporté* par la session).

**Effet sur les résultats** : aucune valeur ne change. L'empreinte du résultat d'un suivi change (statut du X², drapeaux), avant toute référence. Aucun effet sur `construire_table()` ni sur R1 à R36.

**(ah) Niveau réel du X² : ce que la mesure change à (u), (ac) et (ag)** (31/12/2026, `architect-approfondi`, Opus, sur `da55ca1`, pendant le code de (5) ; décision du mainteneur **M1316**). Source : avis d'`actuary-approfondi`, `docs/recherche/2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`.
- **Constat.** Les réplications tiennent l'exposition pour fixe ; or un décès l'interrompt. Dans une cellule de très faible attendu, il réduit l'attendu auquel il est comparé, et le X² rejette trop souvent une table vraie : au seuil de 5 %, environ 6 % des cas sur le portefeuille de #662, 11 à 15 % sur des rentiers (constat de simulation, *rapporté*, avis, § 2). Le code n'est pas en cause. Signes, suites, intervalles et bornes par âge ne sont pas touchés.
- **(u), statuts du X².** « Asymptotique sous le modèle de survie » rassure à tort pour cette p : l'énoncé demande que l'attendu de **chaque** cellule soit grand, ce qu'un portefeuille plus grand ne garantit pas. Il ne vaut plus que pour les signes et les suites. Deux statuts de `GRANDEURS_TESTS_SUIVI` changent, `khi2_pearson/p_monte_carlo` et `khi2_pearson/esperance_h0` : textes à l'avis, § 6.1. La phrase ajoutée par (ag) sur le niveau général est gardée.
- **(ac) et (ag), `tests_produite`.** Clé et condition inchangées ; texte remplacé par celui de l'avis, § 6.1. La limite de 3 α n'y vaut qu'à exposition fixe. Les autres mentions ne changent pas.
- **`intervalle_table_exacte`** : sa dernière phrase dépend toujours de #662, mais se juge sur les signes ou les suites, non plus sur le X² (avis, § 5.4).
- **Correction de la méthode : #667**, dans la seconde branche du suivi, avec #650, pour la validation et le suivi à la fois : la brique est commune (ADR 0015, point 7.5). `statistiques_validation()` ne change pas dans B78. La piste mesurée, un seuil sur les attendus, revient sur M360 : #667 le tranchera sur spécification et source. *(01/01/2027 : tranché, M1331 et M1332 ; voir (am).)*
- **Options écartées** par le mainteneur : corriger dès B78 ; garder sans correction en v1 ; retirer le X² du suivi.
- **Effet sur les résultats** : aucune valeur ne change dans B78 ; l'empreinte du résultat d'un suivi change (deux statuts), avant toute référence. *Conséquence connue* : R37 et R38, créées dans B78, seront régénérées par #667 avec R8, R9, R10, R28, R29 et R33, sur visa.

**(ai) Code de #661 : deux écarts validés, tolérances, formes retenues** (31/12/2026, `architect-approfondi`, Opus, sur le diff du code de (5), parti de `d202e51`, avant son commit). *Vérifié* : les tests du rapport, du vocabulaire, du suivi, du rejeu, de l'export, de la fiche et des tables passent (huit fichiers, 1 021 tests, R 4.3.3, hors plateforme de référence) ; `graines.R`, `graphe_modules.R` et `messages_refus.R` aussi.
- **Écart 1, (af), point 3 : une exception de plus.** Un test de `test_rapport.R`, écrit à l'étape (1a), voulait qu'une construction reclassée `suivi` soit admise par `controler_rapport()`, et tout objet `suivi` refusé par `ecrire_rapport()`. (aa) et (ab) disent le contraire : la version se lit dans `version_fiche_suivi`, et `ecrire_rapport()` rend un suivi. Test réécrit : la construction reclassée est refusée pour sa version ; dotée de `version_fiche_suivi`, elle l'est `objet_modifie`. Il ne porte sur aucun message d'une construction : la garantie de (af) tient. L'admission se prouve désormais sur de vrais suivis (`test_rapport_suivi.R`).
- **Écart 2, (ac) : lieu de lecture des treize textes communs.** Ils se lisent dans `MENTIONS_RAPPORT_PAR_ETAT_DE`, élément de l'état de départ, et non dans `MENTIONS_RAPPORT`, qu'un test de garde interdit à tout rendu (#479, T7). La garde l'emporte : lire la forme courte figerait l'état `tete`. Même texte aujourd'hui : les treize sont identiques sous `tete` et `contrat` (*vérifié*). La liste fermée est `MENTIONS_COMMUNES_SUIVI`.
- **(ae), tolérances : 39 clés proposées**, 36 sous `suivi/` et 3 sous `fiche/plan/suivi/` : 8 exactes, 2 à 1e-14, 12 à 1e-12, 17 à 1e-10. **Visées par `actuary`** le 31/12/2026 (*rapporté* par la session). Quatre d'entre elles, les écarts O − A et leurs bornes, demandent en plus une règle absolue à l'échelle des attendus, à déclarer au commit qui crée R37 et R38 : `ECHELLES_ABSOLUES` refuse une clé qu'aucune référence ne porte (*rapporté*).
- **Noms et lieux retenus**, là où (y) à (ag) les laissaient ouverts :

| Point | Au code |
|---|---|
| (y), nature d'une fiche | `nature_fiche()`. Une fiche *double* est refusée au rejeu ; `ecrire_fiche()` l'écrit avec l'en-tête d'une construction |
| (z), contrôle 7 ter | `controler_construction_rejeu()` |
| (aa), table fermée des classes | `CLASSES_CONTROLEES` ; textes ajoutés à `LIVRABLES_CONTROLE` : `modifie`, `produit`, et `sections_absent` pour `rapport_suivi` seul |
| (aa), contrôle 4 | un conteneur d'une racine est aussi couvert, ses éléments étant jugés à leur tour. Sans effet sur une construction, dont aucune racine ne dépasse deux niveaux (*vérifié*) |
| (ab), squelette commun | `document_html()` ; s'y ajoutent `corps_lecture()` et `corps_identification()`, communs aux deux rapports |
| (ab) et (ac), document du suivi | `rapport_suivi()`, `cles_mentions_suivi()`, `corps_section_suivi()` ; titres des sections dans `SECTIONS_RAPPORT_SUIVI`, non dans les mentions |
| (ag), exception de `lignes/etat` | `ETATS_SANS_MENTION_SUIVI` |
| (ad), liste des expressions | `tests/unitaires/expressions_proscrites_suivi.R` |
| (ae), outillage | `jeu_suivi_reference()`, `tous_plans_reference()` ; invariant (f) de `test_reproductibilite.R` pour les clés du suivi |

Les autres formes de (y) à (ah) relues dans ce diff sont celles de l'ADR. *Ajout après la reprise, 31/12/2026* : `ecrire_rapport()` refuse aussi, sous `rapport_objet_invalide`, un drapeau absent ou d'une autre forme que `TRUE` ou `FALSE` : sans ce refus, que (aa) ne prévoyait pas, une mention disparaîtrait sans bruit. Code commité : `56dd77e`, `645bb66`.

**Effet sur les résultats** : aucun par la présente annotation. Preuve de (af), points 1 et 2 : faite à l'audit, aucun écart sur R1 à R36, octets des fiches, rapports et exports identiques hors empreinte du code (*rapporté* ; message de `56dd77e`).

**Suite, fin de branche, 31/12/2026 : (aj) à (al).** *Rédigée par `architect` (Opus, sans Fable), sur `32bb19d` et les changements non commités de `coder`. (aj) et (al) : fond d'`actuary-approfondi`, du même jour. (a) à (ai) ne sont pas réécrits ; deux repères datés sont ajoutés, au point 7.3 (rang 3) et à (e).*

**(aj) Point 7.3 et (e) : origine d'`evenement_sans_exposition` corrigée.** Il était écrit que cet état ne naît que sous la recette `agregats`. C'est faux (mesuré le 31/12/2026 avec `suivre_experience()`, recette `lignes_dates_completes`). Il naît aussi sous une recette en lignes quand un décès survient un jour qui ouvre une cellule, sans autre exposition dans celle-ci : jour d'anniversaire, premier jour d'observation (entrée ou début de période), 1er janvier si l'exposition est découpée par année.
- L'erreur venait de l'avis d'`actuary` du 30/12/2026, fondé sur quatre essais.
- Le classement, le décompte dans `non_compares` et l'avertissement ne changent pas.
- Écarter ces décès abaisse O/A, très peu : de l'ordre de 0,3 % des décès au plus, 0,55 % avec un découpage par année, si les dates ne sont pas conventionnelles (*rapporté*, `actuary-approfondi`).
- *Vérifié* par `architect` sur trois têtes écrites à la main : chacun des cas cités donne un décès non comparé ; un décès le lendemain de l'anniversaire, ou le 1er janvier sans découpage par année, est comparé.
- **Effet sur les résultats** : aucun.

**(ak) Point 15 et (af), point 3 : un refus commun levé par un suivi dit que le suivi est refusé.** Les briques communes à la construction et au suivi écrivaient « la construction est refusée », même pendant un suivi.
- **Règle.** `refus_du_suivi()`, dans l'orchestration, enveloppe `suivre_experience()` et, au rejeu, la première couche des contrôles d'une fiche de suivi. Il appelle `reformuler_refus()` (`R/outils.R`), qui remplace dans le message la seule expression « la construction est refusée » par « le suivi est refusé ». Classe, module, motif et `details` sont intacts ; toute autre condition passe sans changement. Les briques communes ne sont pas modifiées et ne savent pas qui les appelle.
- **Limite** : une valeur reçue qui contiendrait cette expression serait réécrite dans le message ; elle reste exacte dans les `details`.
- **Deux messages** ne se corrigent pas par cette expression et nomment eux-mêmes leur appelant : `table_reference_inattendue` (« n'entre dans le suivi que si le plan de suivi la cite ») et, au rejeu, `empreinte_table_discordante`, où `controler_tables_rejeu()` reçoit la nature de la fiche (`suivi`, `FALSE` par défaut).
- **Messages d'une construction** : inchangés, comme le veulent le point 15 et (af), point 3. *Vérifié* sur le diff : aucun attendu existant des tests n'est modifié, et les tests ajoutés comparent les deux textes, un cas par famille de refus.
- **Écarté** : passer la nature de l'appelant à chaque brique commune. Il faudrait un paramètre de plus dans chacune, pour quelques mots.
- **Lignes exclues, recette `agregats`.** Un nombre d'événements exclu, au-delà de la plage des entiers sur une seule ligne, est compté dans `lignes_issue_inconnue`. Il faisait refuser le suivi (`denombrement_hors_plage`), alors que la construction admet la même exclusion. Une somme de nombres lus qui dépasse cette plage reste refusée. La mention `lignes_exclues` du rapport dit désormais ce que compte cette colonne.
- **Effet sur les résultats** : aucun sur `construire_table()` ni sur R1 à R38 (*vérifié* : `tests/test_reproductibilite.R`, 1 204 tests, 0 échec, R 4.3.3, hors plateforme de référence). Pour un suivi, des textes, et un refus de moins.

**(al) (u), (ah) et le constat de #662.** La lecture du constat (`docs/recherche/2026-12-31-suivi-experience-constat-portefeuilles-avis-actuary.md`) garde toutes les mentions et tous les statuts, dont la dernière phrase d'`intervalle_table_exacte`, que (ag) et (ah) laissaient en attente ; dans la validation, la limite écrite pour le X² (exposition tenue pour fixe) vaut aussi pour le G² et, plus faiblement, pour Wilcoxon (mesure d'`actuary-approfondi`, *rapportée* : `docs/recherche/2026-12-31-suivi-experience-documentation-validation-actuary.md`, § 3), à corriger par #667. **Effet sur les résultats** : aucun.

**Suite, seconde branche du suivi, 01/01/2027 : (am) et (an).** *Rédigée par `architect-approfondi` (Opus, sans Fable), étape (0‴) de `claude/suivi-experience-suites` (B79, PR brouillon #669), sur `11c2e58`, avant tout code. **Statut : décisions prises** (M1331 à M1333, *rapportées*) **; rédaction acceptée le 01/01/2027 (M1342)**. Textes : `docs/recherche/2027-01-01-tests-attendus-faibles-specification-actuary.md`, § 9.5 à 9.7 et § 16.1, qui font foi. (a) à (al) ne sont pas réécrits ; un repère daté est ajouté à (u) et à (ah).*

**(am) Points 5.4 et 6.2, (u) et (ah) : X² du suivi sur des âges regroupés (#667).**
- **Cause et règle** : ADR 0015, annotation du même jour, (a) et (b). Le suivi n'a pas de règle propre. `tests_suivi()` garde son appel unique ; « sans modification » (point 5.4) et « inchangée » (u) cessent de valoir pour `statistiques_validation()`.
- **Table `tests`, 13 lignes → 14**, liste fermée. Pour `khi2_pearson`, dans cet ordre : `cellules`, `groupes`, `statistique_regroupee`, `esperance_regroupee_h0`, `p_monte_carlo`. Les lignes `statistique` et `esperance_h0` **disparaissent** ; signes et suites ne changent pas. C'est un retrait dans le contrat partagé « objet résultat », décidé (M1333) : la p renvoie à la statistique qui la donne. L'application n'existe pas, et le rapport rend la table entière : aucun lecteur à reprendre.
- **`esperance_regroupee_h0`** vient de la brique, comme les autres ; `cellules` reste la seule grandeur propre au suivi. Le calcul de (x), erreur de la p des signes, reste jusqu'à #666. *[02/01/2027 : voir (av)]*
- **`suivi/parametres/seuil_attendus_regroupement`** (10), juste après `replications`, présent que les tests soient produits ou non. Point 6.2 complété ; `VERSION_FICHE_SUIVI` reste 1.
- **(ah), limite** : le statut de la p et la mention `tests_produite` ne disent plus que la p du X² est trop souvent petite, mais que le regroupement la ramène près du seuil, d'après des simulations. Clé et condition de la mention inchangées.
- **Précisé par `actuary-approfondi` avant le code** (01/01/2027, spécification, § 16.1) : le statut de `groupes` et la mention `tests_produite` disent aussi que des modalités sous le seuil sont réunies entières, et qu'il n'y a qu'un groupe si le total n'atteint pas 10. Ces textes remplacent ceux des § 9.5 et 9.6.

**(an) Point 6.2 : statut `lignes_exclues`** (complément de #667, M1319) : texte de la spécification, § 9.7. Il dit qu'un agrégat au nombre d'événements illisible ou hors de la plage des entiers est d'issue inconnue, ce que le code fait depuis (ak).

**Effet sur les résultats** : R37 et R38, sur visa (V1). Aucun rapport, aucune borne, aucun décompte ne change.

**Suite, seconde branche du suivi, 02/01/2027 : (ao) à (as).** *Rédigée par `architect` (Opus, sans Fable), étape (3) de `claude/suivi-experience-suites` (B79, PR brouillon #669), sur `eeea91c`, après le code de #663 : étape (3a), `98415fb`, et étape (3b), `eeea91c`. **Statut : acceptée le 02/01/2027 par le mainteneur (M1349)**, *rapporté* ; proposée le même jour. (ao) à (ar) consignent ce qui est codé et conforme au présent ADR ; (as) nomme ce qui attendait une réponse, tranché en (at). Textes et fond : `docs/recherche/2027-01-02-suivi-generation-specification-actuary.md` (« spécification de #663 ») et `…-visa-regulatory.md` (« visa »). (a) à (an) ne sont pas réécrits ; cinq repères datés sont ajoutés, aux points 3.2, 3.3, 4.4 et 7.3 (rang 2) et à (ab).*

**(ao) Points 4.1, 4.4 et 7.2 : sous une table de génération, les cellules sont les lignes de la table d'exposition.** Le point 4.4 demandait de mesurer la grille dense à 10 segments : elle compte six fois plus de cellules que la table d'exposition. L'appariement se fait donc sur les lignes de celle-ci (`cellules_generation_suivi()`), et non sur `grille_plage()`, que garde une table du moment.

| 3·10⁶ têtes | Table d'exposition | Grille dense | Cellules comparées | Table de génération | Table du moment, avant #663 |
|---|---|---|---|---|---|
| 1 segment, 10 ans | 13 030 lignes | 80 520 | 2 371 | 27,3 s ; 4,60 Go | 26,6 s ; 4,57 Go |
| 10 segments, 10 ans | 129 200 lignes | 805 200 | 23 538 | 28,9 s ; 4,02 Go | 27,9 s ; 4,84 Go |
| 10 segments, 30 ans | 1 152 180 lignes | non mesurée | 74 193 | 46,8 s ; 7,96 Go | 42,3 s ; 8,30 Go |

- *Mesures de `coder-approfondi`, une par cas, hôte de session ; relues dans leur sortie par `architect`.* La grille dense à 10 segments et 10 ans prend 32,3 s et 4,11 Go.
- **Ce que le point 4.4 n'avait pas vu** : ces lignes sont elles-mêmes surtout vides quand la période est longue. L'étape `exposition` croise, pour chaque année de naissance, tous ses âges et toutes les années, alors qu'une génération n'a que deux âges par année civile. Elles sont gardées, à l'état `sans_exposition`, hors de l'identité (point 7.3, rang 1). Effet sur la taille du rapport : (as). *[02/01/2027 : gardées pour le calcul, non restituées ; voir (at), 1]*
- **Forme du point 4.2 tenue** : colonne `generation` de `cellules`, `axe_table` à `generation`, une ligne `generation_hors_table` par table dans `non_compares`. Ces valeurs n'existent que sous une telle table. `R/exposition.R` n'a pas changé.

**(ap) Point 7.3, rang 2 : l'année de naissance est jugée d'abord, l'âge ensuite.** Le rang 2 citait deux motifs sans dire lequel l'emporte. Tranché par `actuary-approfondi` (spécification de #663, § 1) :
- `generation_hors_table` : la table n'a aucune valeur pour cette année de naissance, quel que soit l'âge, dans la modalité de sexe de la cellule ;
- `age_hors_table` : elle en a pour cette année de naissance, mais pas à cet âge.

Motif : avec l'ordre inverse, `age_hors_table` aurait deux sens, et le classement d'une cellule dépendrait des autres générations. Aucun total ne dépend de ce choix. Sous une table du moment, seul `age_hors_table` existe.

**(aq) Points 3.2, 3.3, 4.3 et 7.4 : une table par sexe, table « ensemble » de génération, table avant marge.**
- **Une table par sexe** : `cle` porte exactement deux noms, `H` et `F`, dans un ordre sans effet. L'adapter réunit les deux tables en une forme interne de clé `sexe` ; le résultat est `identical()` à celui des mêmes valeurs reçues en une table à deux sexes (*rapporté*, test unitaire). Les deux tables ont le même axe. Leurs âges et leurs générations peuvent différer, comme ceux de TGH05 et de TGF05.
- **Table « ensemble » de génération**, dont la table unique 2024 : admise, avec ou sans sexe dans la segmentation, sous les mêmes protections qu'une table du moment sans sexe.
- **Table avant marge** : comparée à la table suivie du même sexe (mêmes modalité, générations et âges). Une marge sur un seul sexe est admise : la même clé est alors donnée des deux côtés pour l'autre sexe, et l'avertissement ne cite que la table modifiée.
- **Refus** :

| Code | Changement |
|---|---|
| `table_par_sexe_non_produite` | disparaît, comme le prévoyait le point 3.2 |
| `table_generation_non_admise` | ne vise plus que deux tables d'axes différents |
| `generation_sans_date_naissance` | créé, comme le prévoyait le point 4.3 |
| `cle_table_invalide` | aussi un seul sexe nommé, ou `avant_marge` d'une autre forme que `cle` |
| `table_modalite_absente` | aussi la table donnée pour un sexe qu'elle ne porte pas |
| `table_sexes_ambigus` | aussi la table donnée pour un sexe et qui en porte un autre |
| `avant_marge_discordante` | aussi des générations différentes |

- `table_annee_non_admise` ne change pas.

**(ar) Points 6 et 11, (ab) et (ac) : textes et ordre du document.**
- **Objet** : sous une table de génération, l'hypothèse des tests et les statuts `ages` et `tests` sont remplacés, et la définition des attendus est complétée. Aucun champ nouveau ; `VERSION_FICHE_SUIVI` reste 1.
- **Mentions, 70 textes → 76** (*vérifié*) : `table_generation`, `exposition_generation`, `non_compares_generation`, `tests_generation`, `ages_generation`, choisies par `axe_table` ; `table_par_sexe`, si `cle` a deux valeurs. Textes d'`actuary-approfondi`, visés par `regulatory-approfondi`.
- **« En général »** : une table sans sexe ne permet pas d'attendre 1 par sexe, sauf cas particulier. `table_sans_sexe` et l'avertissement `suivi_table_unique_par_sexe` le disent désormais ainsi.
- **Ordre des sections (M1327)** : `comparaison`, `non_compares` et `tests` passent des rangs 12 à 14 aux rangs 5 à 7, juste après `declarations`. L'ordre relatif des seize autres sections et les racines de chacune sont inchangés (*vérifié*, `SECTIONS_RAPPORT_SUIVI` à `4748094` et à `eeea91c`). Le tableau de (ab) se lit avec ces nouveaux rangs.

**(as) Soumis au mainteneur, sans réponse au 02/01/2027.** *[02/01/2027, plus tard : les trois points sont tranchés, chacun selon la recommandation ; voir (at)]* Aucun de ces trois points n'est décidé par la présente annotation.
1. **Cellules vides et taille du rapport** (points 4.4, 6.3, 7.3 et 11, (ab)). À 3·10⁶ têtes, 10 segments et 30 ans, le rapport pèse 354,7 Mo (*mesuré* par `coder-approfondi`, sortie relue).
   - **Proposé, sous une table de génération seulement** : `suivi/resultat/cellules` ne garde que les cellules qui ont une exposition ou un décès ; le rapport cite `etapes/exposition/resultat/exposition` en structure seule (règle de l'ADR 0012, point 2.7). L'objet garde la table d'exposition entière.
   - **Effet** : 1 152 180 cellules → 74 287, et 354,7 → 16,0 Mo (*rapporté*).
   - **Le retrait se ferait après tous les calculs**. Fait avant, il ôterait de `lignes` une année sans aucune observation, au lieu de la rendre à l'état `aucune_cellule_comparee` (spécification de #663, § 7).
   - **Filtrer au rendu est exclu** par l'ADR 0012, point 2.2.
   - **État** : correctif prêt et audité, non appliqué (`docs/recherche/2027-01-02-suivi-generation-patchs-en-attente.md` *[02/01/2027 : document retiré à `f1e329c`, lisible à `9176758`]*) ; `eeea91c` garde toutes les cellules. À trancher avant la création de R39, qui fixera la forme de `cellules`. Si la réponse est oui, une annotation décrira la forme retenue, ici et à l'ADR 0012.
2. **Un sexe suivi sous la table embarquée de l'autre** : refusé aujourd'hui, par l'effet de la clé exacte (point 7.2). C'est une limite de l'outil, non une règle de droit (visa, § 2). Est soumis : garder ce refus en v1 et nommer l'écart dans E2.18.
3. **Champ légal de la table unique 2024** : mention recommandée par `regulatory-approfondi`, qu'aucun texte n'exige (visa, § 3). Correctif prêt et audité, non appliqué (même fichier).

**Effet sur les résultats de (ao) à (ar)** : aucun sur R1 à R38. Seuls changent les octets des rapports de R37 et de R38, dont les sections changent d'ordre (*rapporté*, message de `eeea91c` ; CI verte sur ce commit, *vérifié*). Le contrôle « table de génération » est tenu : attendus et exposition égaux à un calcul tête par tête, à moins de 1e-12 en relatif (*rapporté*, `98415fb`).

Issue : #663. Décisions M1290, M1327, M1345. Branche `claude/suivi-experience-suites` (B79), PR #669.

**Suite, 02/01/2027 : (at), forme retenue pour les trois points de (as).** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `711f35c`, d'après le diff de `9deec22` et de `93c0cef`. **Statut : décisions prises** (M1346 à M1348, *rapportées* par la session) ; le texte consigne ce qui est codé et n'ajoute aucune décision. (as) n'est pas réécrit ; des repères datés sont ajoutés aux points 6.3 et « ADR annotés », à (ab), à (ao) et à (as).*

**(at) Trois réponses, toutes selon la recommandation.**
1. **Cellules vides et table d'exposition (M1346 ; `9deec22`).** La règle dépend du seul axe de la table (`generation`), non de la durée ni de la taille de la base. Une table du moment n'est pas touchée.
   - **Objet** : `suivi/resultat/cellules` ne porte que les cellules qui ont une exposition ou un décès. `calculer_suivi()` ôte les autres après tout calcul : une année sans observation garde ses lignes, à l'état `aucune_cellule_comparee`. Le nombre de lignes de `cellules` est donc le nombre de cellules reçues de `suivi/diagnostics/identite`.
   - **Inchangés** : le reste de `suivi`, `identical()` (*rapporté*, message du commit) ; `etapes/exposition/resultat/exposition`, entière, donc couverte par l'empreinte du résultat ; la liste fermée des états (point 7.3). `VERSION_FICHE_SUIVI` reste 1 : la branche n'est pas fusionnée, aucun objet publié n'a l'autre forme.
   - **Rapport** : cette table d'exposition est citée par son chemin, son type, ses dimensions et ses colonnes (ADR 0012, annotation du même jour). `exposition_jours` et `sorties_concurrentes` ne se lisent donc plus que dans l'objet. `cellules` est rendue entière, telle que l'objet la porte : rien n'est filtré au rendu.
   - **Mentions** : `exposition_generation_structure` (section `etape_exposition`) et `cellules_generation` (section `cellules`) ; `structure_seule_generation`, texte de la cellule du tableau.
   - **Mesure**, 3·10⁶ têtes, 10 segments, 30 ans : 1 152 180 cellules → 74 287 ; rapport, 354,7 → 16,0 Mo (*rapporté*).
   - **Écarté** : tout garder.
2. **Un sexe sous la table embarquée de l'autre (M1347 ; `711f35c`).** Le refus `table_modalite_absente` est gardé en v1. Le code ne change pas : son message dit déjà que c'est une limite de l'outil, non une règle de droit, et donne la voie de la table importée, sous la seule modalité « ensemble ». E2.18, point (4) de la note, nomme l'écart, dans le texte de `regulatory-approfondi`. **Écarté** : lever le refus.
3. **Table unique 2024 (M1348 ; `93c0cef`).** Mention `table_unique_2024` *[02/01/2027 : clé remplacée à `1a63fe0` par `table_unique_debut` et `table_unique_fin` ; voir (au), 1]*, section `table_suivie`, juste après `table_embarquee`.
   - **Condition** : une table au moins de `fiche/tables_reference` a la règle propre `table_unique`, que rend `regle_comparaison_table()` sur son nom et son statut. La table suivie ou la table avant marge suffit ; les mêmes valeurs en table importée ne la déclenchent pas.
   - **Texte** : celui du visa, § 3, dont le début nomme désormais la table. Il rappelle le champ de l'article A132-18-1 et dit que l'outil ne vérifie pas que le portefeuille en relève. Aucun texte n'exige ce rappel.
   - **Écarté** : ne rien ajouter.

**Mentions** : 76 textes → 80 (*vérifié*, décompte du test à `93c0cef`), soit trois pour le point 1 et un pour le point 3. *[02/01/2027 : 81 depuis `1a63fe0` ; voir (au), 1]*

**Effet sur les résultats de (at)** : aucun sur R1 à R38, dont aucune ne suit une table de génération (*rapporté*, messages des deux commits). **Conséquence** : la forme de `cellules` est fixée avant la création de R39.

Issues : #663, #664. Décisions M1346 à M1349. Branche `claude/suivi-experience-suites` (B79), PR #669.

**Suite, fin de branche, 02/01/2027 : (au).** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `df6db04`. **Statut : constat**, aucune décision nouvelle. (a) à (at) ne sont pas réécrits ; trois repères datés sont ajoutés, à (as) et à (at).*

**(au) Mention de la table unique, référence R39, suite du point 7.5.**
1. **Nom de la table lu dans la fiche** (`1a63fe0`, `80d0f89`). `93c0cef` écrivait ce nom dans `R/rapport.R`, ce qu'exclut l'ADR 0023, point 12 (test T11, en échec sur la CI). La mention est désormais en deux morceaux, `table_unique_debut` et `table_unique_fin`, de part et d'autre du nom que `nom_table_unique_suivi()` lit dans `fiche/tables_reference`.
   - Condition et texte rendu inchangés (*rapporté* : 30 rapports comparés, identiques hors empreinte du code). Une même table, suivie et avant marge, n'est citée qu'une fois.
   - **81 textes** au lieu de 80 (*vérifié*, décompte du test).
   - **Écarté** : une exception à T11.
2. **R39 créée** (M1350 ; `f1e329c`), sous la forme de `cellules` fixée par (at), 1 : TGH05 et TGF05, une table par sexe, clés `H` et `F`. Elle couvre l'axe `generation`, la table par sexe et le motif `generation_hors_table` (8 cellules, *vérifié*). Elle ne couvre ni la table unique 2024, ni une table avant marge de génération, que seuls les tests unitaires vérifient. Critère de non-régression : ADR 0009, annotation du même jour.
3. **Point 7.5, `suivi_ages_non_compares` : limite connue.** L'avertissement ne naît que de décès non comparés. Une part d'exposition non comparée, même grande, n'en produit aucun s'il n'y a pas de décès ; elle se lit dans `non_compares`, `identite` et `lignes`. À corriger par **#672** (M1351), qui annotera le point 7.5. Aucun chiffre n'est faux.

**Effet sur les résultats** : aucun sur R1 à R38.

Issues : #663, #672. Décisions M1348, M1350, M1351. Branche `claude/suivi-experience-suites` (B79), PR #669.

**Suite, branche B80, 02/01/2027 : (av).** *Rédigée par `architect-approfondi` (Opus, sans Fable), sur `407e9ab1`, avant le code de #666 : elle prend effet avec son commit `moteur:`. **Statut : constat**, suite annoncée en (x) ; aucune décision nouvelle. (a) à (au) ne sont pas réécrits ; deux repères datés sont ajoutés, à (x) et à (am). Source : `docs/recherche/2027-01-02-erreur-monte-carlo-statuts-smr-specification-actuary.md`, § 1 et § 3, valeurs *rapportées*.*

**(av) Points (x) et (am) : l'erreur des p centrales est calculée par `pvaleur_monte_carlo()` (#666).**
- **Lieu.** La brique commune rend √(B p (2 − p)) / (B + 1) quand le sens est `centrale`, et garde √(B p (1 − p)) / (B + 1) pour une p unilatérale. `tests_suivi()` ne calcule plus rien : il lit la valeur de `statistiques_validation()`, comme pour X² et les suites.
- **Ce qui cesse de valoir** : en (x), « et `tests_suivi()` la calcule », et « `statistiques_validation()` n'est pas modifiée » pour cette erreur ; en (am), la dernière phrase sur ce calcul. La **formule** de (x) et sa raison restent justes.
- **Précision sur la surestimation.** Sans ex aequo, la formule surestime l'erreur à partir de p = 0,95 environ, au plus d'un facteur 1,66 ; quand p vaut 1 à chaque tirage à cause des ex aequo, l'erreur réelle tend vers 0 et l'erreur affichée reste √B / (B + 1). Elle la surestime aussi près de la plus petite valeur possible, 2 / (B + 1).
- **Effet** : R37, R38 et R39 inchangées, la valeur étant redonnée au bit près. Dans la validation, l'erreur des signes et de Wilcoxon change dans R8, R9 et R10 : tableau au commit de #666, visa d'`actuary`. Aucune p, aucun verdict, aucune table finale.

Aucun autre ADR ne cite l'ancienne formule (*vérifié*, `grep` sur `docs/adr/`) ; l'ADR 0015 nomme `pvaleur_monte_carlo()` sans la formule.

Issue : #666. Décision M1326. Branche `claude/magical-ritchie-98ujfe` (B80), PR #675.
