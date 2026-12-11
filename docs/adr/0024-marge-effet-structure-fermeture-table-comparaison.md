---
status: proposed
date: 2026-12-11
---

# Marge (E2.16) : étape `marge` du module `fermeture`, après `table_unique` et avant `homogeneite` ; `x$table` est la table après marge, assemblée par `table_finale()` en un troisième passage, avec un septième élément `marge` ; effet restitué par l'étape elle-même ; avertissement `marge_usage_best_estimate` et mention fixe `marge_usage` ; effet de structure (#485) en paramètres de l'étape `table_unique` ; fermeture déclarée d'une table de comparaison (#529) en paramètres de l'étape `comparaison`, colonne de clé `lecture` ; clés naturelles écrites et testées ; aucun module, aucune arête, aucun export, aucun champ de fiche nouveau, `VERSION_FICHE` reste 7

*Proposé par `architect-approfondi` le 11/12/2026, à l'étape (0′)(iii) de `claude/marge` (B59, PR brouillon #537, tête `94f1ff3`), sur Fable (consultation 2/3 de la branche ; `docs/agents/routage.md`, § 4.1, point 3, rédaction d'un ADR d'architecture ; D4 (a), M906). Numéros de ligne relevés à `94f1ff3` ; le nom de l'objet fait foi (M77, (b)). Les noms de fonctions, de paramètres, de colonnes, d'éléments, de constantes et de motifs marqués « indicatif » sont fixés par `coder` sur les spécifications ; les textes de statut, les mentions et les messages sont visés par `actuary`, et par `regulatory` pour ceux qui citent un texte.*

*Sources : plan de B59 (`docs/feuille-de-route.md`, § 1.62 : forme pressentie et questions (1) à (8), que le présent ADR tranche) ; décisions du mainteneur du 11/12/2026, **M912** à **M919**, et hypothèses de la session **M920** à **M922**, **retenues ici sous réserve de confirmation du mainteneur** (§ 4) ; spécification d'`actuary-approfondi` (commentaires 7625841567 sur #530, 7625843146 sur #529, 7625843914 sur #485, 7625842360 sur #531) ; lecture amont de `regulatory-approfondi` (7625841973 sur #530, 7625843526 sur #529, 7625844362 sur #485) ; arbitrage d'`actuary-approfondi` sous Fable (7626722408 sur #530 ; M919) ; tous lus par `gh api repos/…/issues/comments/<id>` le 11/12/2026. Les avis de fond et les lectures de textes sont repris tels que rendus, sans être rejugés ; là où la forme retenue s'en écarte, l'écart est nommé (point 17) et renvoyé à l'examen d'`actuary-approfondi`. Les citations de textes européens sont celles que `regulatory-approfondi` déclare vérifiées : elles ne sont pas relues ici (EUR-Lex n'a pas rendu le texte à la présente consultation ; pièces sources non encore versées, M922). Statuts : **vérifié** (lu ou exécuté par `architect-approfondi` le 11/12/2026, commande citée) ; **rapporté** (spécification, lecture, décision transmise par la session) ; **hypothèse** (à mesurer par `coder` au commit désigné).*

*Mesures : package installé depuis une copie `git archive 94f1ff3` dans une bibliothèque hors dépôt, R 4.3.3, `LC_ALL=C.UTF-8` ; scripts `m1.R` à `m3.R`, hors dépôt (bloc-notes de la session) ; `Rscript tests/controles/graphe_modules.R` sur l'arbre. Aucune batterie n'a été lancée.*

***Statut : proposé (11/12/2026).*** *Proposé pour examen de fond par `actuary-approfondi`, puis acceptation par le mainteneur, **avant l'étape (1)** de B59 (§ 1.62 ; M906). Les points déjà tranchés par le mainteneur sont rappelés comme tels (« décidé, M91n ») ; ceux que le présent ADR ajoute sont marqués « proposé » et repris en fin d'ADR (« Points à trancher par le mainteneur à l'acceptation »).*

## Contexte

### Ce que les décisions antérieures fixent

1. **E2.16** (`docs/exigences.md`, amendée le 11/12/2026 dans le même arbre, M921 sous réserve) : une étape « marge » explicite du plan ; la marge est toujours un paramètre déclaré ; le rapport restitue son effet (q_x, espérances de vie résiduelles, facteurs de rente avant et après), quel que soit l'usage ; avertissement, sans refus, quand l'usage déclaré comprend le best estimate et que la marge n'est pas neutre.
2. **Décisions du mainteneur du 11/12/2026** (*rapportées* ; § 4) : #531 (quantile) hors de B59 (M912) ; deux échelles déclarées sans défaut, `qx` (q′ = min(kq, 1)) et `intensite` (μ′ = kμ) (M913) ; un facteur uniforme par table de `x$table` (M914) ; règle nommée `plafonnement_un` sous `qx`, âges plafonnés restitués, q = 1 conservé sous les deux échelles (M915) ; **`x$table` porte la table après marge**, la table avant marge étant recopiée (`qx_avant`) (M916) ; #529 limitée aux tables du moment, méthodes Denuit-Goderniaux, Kannisto K1 et Coale-Kisker, Kannisto K2 et tables de génération refusés, fermeture de la table imprimée puis lecture décalée, cellules libellées « hypothèse de l'utilisateur » (M917) ; #485 rend deux grandeurs, `effet_structure_attendus` et `effet_structure_valeur` (M918) ; mention fixe inconditionnelle, pas de second avertissement, avertissement `marge_usage_best_estimate` si et seulement si le best estimate est déclaré et la marge n'est pas neutre (M919). **Sous réserve de confirmation** : marge sur la seule transition vers `deces` (M920) ; amendement d'E2.16 en deux points (M921) ; versement des extraits européens sous `docs/sources/` (M922).
3. **Table finale** (ADR 0020, M652 ; ADR 0022, M809) : `x$table`, liste nue à six éléments (`axes`, `cles`, `valeurs`, `sorties`, `intensite_analytique`, `zone_fermee`), lue par ses noms ; un seul producteur, `table_finale()` (module `fermeture`), appelé par l'orchestration seule, deux sites au plus ; contrat contrôlé par `controler_table_finale()` avant tout lecteur ; « aucune fonction d'étape, aucun autre module n'écrit `x$table` » (point 2.4) ; `x$table` se recalcule à partir de `x$etapes` (point 8.1) ; la valeur construite d'un âge remplacé reste dans les étapes, non dans `valeurs` (point 3.3, D16 (a)) ; avec une fermeture, `Inf` n'apparaît qu'à ω (point 5.2, M652, R3).
4. **Comparaison** (ADR 0023, M885) : l'étape `comparaison`, au dernier rang d'`ETAPES`, « lit `x$table` telle que la construction la rend, après toute étape qui la détermine (`fermeture`, `table_unique`, et l'étape « marge » à venir) » (point 1.1) ; le point 5.4 nomme la marge et #485 « lecteurs à venir » de `etapes$comparaison$resultat` ; le point 3.4 écrit qu'« aucune étape ne reçoit le bloc » `validite_usage`, l'avertissement de la marge étant annoncé comme second lecteur ; la clé naturelle d'une ligne de comparaison est (`porteur`, `comparaison`, `table`, `sexe_table`, `decalages`) (annotation du 11/12/2026, (a), après le constat F1 de la revue finale de B58).
5. **Format du plan** : aucun défaut implicite (ADR 0007, point 5.1) ; paramètre de type de base unique, sans attribut (#23) ; requis quand sa condition est remplie, interdit sinon ; un gouvernant est une chaîne unique **sans condition** (ADR 0017, points 3.2 et 3.3) ; un contrôle croisé entre deux gouvernants est un contrôle de domaine qui précède le contrôle de présence (même point, complément du 11/11/2026) ; paramètres par table en vecteurs parallèles alignés sur `cle_sexe` et `cle_segment`, vide explicite, aucun recyclage (ADR 0020, point 7.3).
6. **Fiche** : `version_fiche` s'incrémente à tout changement de l'ensemble des champs possibles ou des types canoniques de la fiche (ADR 0011, point 10 (c) ; ADR 0016, point 8.2) ; ni le lissage, ni la fermeture, ni la table unique n'ont ajouté de champ, leurs paramètres vivant dans `fiche$plan` (ADR 0017, point 6 ; ADR 0020, point 12.1 ; ADR 0022, point 9.1).
7. **Graphe des modules** (ADR 0007, point 2.1) : `ORDRE_MODULES` range `fermeture` avant `validation` ; un module n'appelle que ceux qui le précèdent.

### Ce que le code fait aujourd'hui (*vérifié* à `94f1ff3`, `m1.R` à `m3.R`)

- **Catalogue.** `ETAPES` compte douze étapes ; `fermeture` et `table_unique` (module `fermeture`) aux rangs 6 et 7, puis cinq étapes du module `validation`, `comparaison` au dernier rang (`R/construire_table.R:139`). `VERSION_FICHE` vaut 7 (`R/rapport.R:97`) ; `ORDRE_CHAMPS_FICHE` compte 28 champs ; `SECTIONS_RAPPORT` 23 sections, dont 12 de nature `etape` (`:2071`) ; `MENTIONS_RAPPORT` 138 entrées (`:2862`) ; le package a 15 exports ; il n'existe pas de dossier `app/`.
- **Écrivain unique.** `table_finale()` a une définition (`R/fermeture.R:3453`) et deux appels, tous deux dans la boucle de `construire_table()` (`R/construire_table.R:2173` et `:2179`), chacun suivi de `controler_table_finale()` (`:1837`) ; le second se déclenche par une propriété du `resultat` de l'étape (`valeurs_combinees` non `NULL`), sans nom de voie. `table_x` (valeur rangée dans `x$table`) est passée en valeur à `calculer_comparaison()` (`:2164`) ; `coherence_regularite` reçoit `finale` (premier passage) et `unique_x` (second passage) (`:2143`).
- **Avertissements.** Chaque fonction d'étape rend un accumulateur `avertissements` que l'orchestration empile dans `x$avertissements` (`:2196`) ; `etapes[[nom]]` ne garde que `parametres`, `resultat` et `diagnostics`. `avertir()` exige un dénombrement entier (`R/outils.R:276`).
- **Usage déclaré.** `USAGES_DECLARES` et le contrôle du bloc vivent dans `donnees` (`R/donnees.R:1357`) ; aucune fonction d'étape ne lit `usage_declare` (`grep -n 'usage_declare' R/*.R` : `donnees`, `construire_table` pour l'ordre canonique, `rapport` pour la fiche).
- **`facteur_rente()`** (`R/fermeture.R:1607`) accepte un q = 1 à un âge intérieur : pour q = (0,10 ; 0,50 ; 1 ; 0,30 ; 1), les valeurs sont finies et `identical()` à celles de la suite tronquée au premier q = 1, sous les trois conventions de paiement et aux taux 0 et 2 %. Un plafonnement à 1 en cours de table ne demande donc aucune somme nouvelle.
- **Échelles.** Sous `intensite`, q = 1 est conservé sans règle : −expm1(k·log1p(−1)) vaut 1 pour k = 0,8 et k = 1,2. Sous `qx`, il ne l'est pas : min(0,8 × 1 ; 1) = 0,8 ; la conservation demande une règle explicite. À k = 1, −expm1(log1p(−q)) diffère de q pour 1 577 de 10⁵ valeurs tirées uniformément (écart maximal 5,6·10⁻¹⁷) : une marge de facteur 1 ne rend la table à l'identique que par une copie (la spécification mesure 1, 2, 1 et 0 âges sur R15, R19, R20 et R21, *rapporté*).
- **Comparaison et q = 1 intérieur.** `calculer_comparaison()` reconnaît une table d'expérience fermée à l'état `fin_de_table` de sa dernière ligne (`R/validation.R:4968`), non à un q = 1 : un âge plafonné en cours de table ne change pas cette lecture (*vérifié* par lecture ; comportement sur une table plafonnée : *hypothèse*, scénario adverse de l'étape (6)).
- **Clés de `x$table` déduites du plan.** `valider_plan()` les écrit pour la comparaison : `c("transition", setdiff(segmentation, if ("table_unique" %in% noms) "sexe"))` (`R/construire_table.R:1044-1046`), expression en ligne, sans fonction.
- **Résultat de `table_unique`.** Sa structure dépend déjà de la voie : quatre éléments sous la combinaison (`tests/reference/R21.tsv:437`), cinq sous la population regroupée (`R22.tsv:261`).
- **Références.** Douze références portent une table (R10, R13, R15 à R24 : ligne `table/@noms`, six noms) ; douze n'en portent pas (`table<TAB>NULL<TAB>0`) ; R21 et R22 portent l'étape `table_unique`, R23 et R24 l'étape `comparaison` ; `TRANSITIONS_EN_COURS` est vide (`tests/test_reproductibilite.R:558`). Les références ne portent pas les octets du rapport (ADR 0023, *rapporté*).
- **Graphe.** `Rscript tests/controles/graphe_modules.R` : « OK : graphe d'appels conforme » ; `fermeture` appelle déjà `outils` et `donnees` ; `validation` appelle déjà `fermeture` (`facteur_rente`, `ETATS_TABLE_FINALE`).
- **Méthodes de fermeture.** Les fonctions d'ajustement et de valeurs prennent des vecteurs d'âges et de q_x, non une table construite : `ajuster_denuit_goderniaux()`, `valeurs_denuit_goderniaux()`, `ajuster_kannisto_k1()`, `valeurs_kannisto()`, `parametres_coale_kisker()`, `valeurs_coale_kisker()` (`R/fermeture.R:1148` à `:1455`, signatures lues).

### Ce qui rend la décision nécessaire maintenant

La marge est la première transformation de la table finale qui n'est ni une estimation ni une loi de fermeture, mais un **écart déclaré** à l'estimation : après elle, trois invariants de l'ADR 0020 ne tiennent plus à la lettre (valeurs `estimee` identiques à la table construite ; `Inf` à ω seulement sous une fermeture ; q de la zone fermée recalculable depuis `intensite_analytique`). Sans décision de forme : (a) l'export (#437) et la comparaison liraient une table dont rien, dans `x$table`, ne dit qu'elle porte une marge ; (b) le contrôle du contrat serait relâché pour toute table, ou la marge écrite hors de `table_finale()` ; (c) #485 et #529, qui touchent les mêmes lieux, ajouteraient chacune des éléments en format long sans clé écrite, ce que la revue finale de B58 a payé d'une correction et d'une seconde régénération (constat F1). Test de suppression : retirer l'étape `marge` d'un plan laisse l'objet des ADR 0020, 0022 et 0023, à un nom d'élément `NULL` près (point 3.4) ; retirer la fonctionnalité du code laisserait à chaque utilisateur l'abattement, le plafonnement, la conservation de q = 1, l'effet restitué et l'avertissement à refaire hors de l'outil, sans fiche ni rejeu.

## Décision

Proposée par `architect-approfondi` le 11/12/2026, sur les décisions du mainteneur du même jour (M912 à M919) et les hypothèses M920 à M922. Chaque point nomme ce qui est déjà décidé (« décidé, M91n ») et ce que l'ADR ajoute (« proposé »).

### 1. Étape `marge` : place, module, domaine

1.1. **Une étape déclarée du plan**, nommée `marge`, ajoutée à `ETAPES` **après `table_unique` et avant `homogeneite`** (rang 8 de 13) : module `fermeture`, fonction indicative `calculer_marge()`, `aleatoire = FALSE`, `table_construite = NA`, préalables `donnees` et `exposition` (comme `fermeture`, `table_unique` et `comparaison`). Une **étape productrice** est exigée par propriété dans `valider_plan()` (refus indicatif `marge_sans_table_finale`, module `construire_table`, sur le modèle de `comparaison_sans_table_finale`). L'étape est **facultative** ; un plan qui la déclare en déclare tous les paramètres (point 2 ; E2.16 : « jamais un défaut »).

1.2. **Raisons du rang** (proposé ; question (4) du § 1.62). (i) Les trois étapes qui déterminent `x$table` se suivent dans l'ordre des transformations : fermeture, table unique, marge. (ii) La marge porte sur **la table employée** : la table unique sous la combinaison, la table finale par segment sinon (spécification, § 7, *rapporté*) ; une marge par sexe avant la combinaison est hors périmètre (point 1.7 (b)). (iii) L'ordre des modules dans `ETAPES` la place avant les étapes de `validation`, `fermeture` précédant `validation` (ADR 0020, point 6.1). (iv) `comparaison`, au dernier rang, reçoit alors la table après marge sans changement de son code (ADR 0023, point 1.1). Le rang des cinq étapes du module `validation` augmente de un, sans effet : chaque étape aléatoire tire sous la graine du plan par `sous_graine()` (`R/outils.R:460`), qui restaure l'état de l'appelant, donc sans dépendre de son rang (ADR 0023, point 1.1) ; aucun plan existant ne change. Les messages d'`etape_inconnue` et d'`etapes_hors_ordre`, qui listent `ETAPES$etape`, changent (précédent : ADR 0020, point 15).

1.3. **Module `fermeture`, aucun module nouveau, aucune arête** (proposé ; rend définitive la forme pressentie). Le module porte « la fin de la chaîne de la table » (ADR 0020, point 2.1) : méthodes de fermeture, table unique, assemblage de la table finale, facteur de rente. L'étape appelle `outils` (`avertir()`, `refuser()`), `donnees` (prédicat d'usage du point 6.2, `citer()`) et `facteur_rente()`, de son propre module : arêtes existantes (*vérifié*, « Contexte »). `ORDRE_MODULES`, `APPELS_AUTORISES`, le tableau 2.1 de l'ADR 0007, la liste des modules de `CLAUDE.md` et d'E4.1 ne changent pas.

1.4. **Domaine** (M920, **sous réserve de confirmation**). L'étape est refusée par `valider_plan()` sous une transition dont l'état d'arrivée n'est pas `deces`, lu dans le catalogue `TRANSITIONS` (colonne `arrivee`), sans nom de transition écrit dans le contrôle : refus indicatif `marge_transition_hors_deces`, module `construire_table`. C'est le critère de l'étape `comparaison` (ADR 0023, point 1.4, réserve R-d), non celui de la fermeture (« état de départ porté par la tête ») : une transition de la tête autre que le décès, ajoutée au catalogue, ne recevrait pas une marge spécifiée pour la mortalité. La marge du rachat est reportée (M920 ; issue B2 à proposer).

1.5. **Entrées, par le seam existant.** L'orchestration passe à `calculer_marge()`, **en valeur** : la table déterminée par les étapes qui précèdent (`table_x`, contrôlée), ses paramètres, et `plan$validite_usage$usage_declare` (point 6.2). L'étape ne lit ni les données, ni `etapes$fermeture`, ni `etapes$table_unique`, ni `x`. Matrice des recettes : une ligne `(recette, "marge", NA)` à `oui` sous chaque recette (complétude, ADR 0016, point 5.4).

1.6. **Qui lit quelle table.** *Après marge* : `comparaison` (la règle des rentes d'A132-18, neuvième alinéa, porte sur la table avec sa marge, M916, interprétation de `regulatory-approfondi`), l'assemblage de la fiche (`cles`, inchangées), le rapport figé, l'export (#437). *Avant marge*, inchangé : `coherence_regularite`, dont les natures `finale` et `unique` reçoivent les valeurs des deux premiers passages (`finale`, `unique_x`), ce que le rapport figé dit par une mention fixe (point 10.3) ; une nature « après marge » est hors périmètre (spécification, *rapporté* ; question 1 à `actuary-approfondi`). `homogeneite`, `validation` et `importance_exclusions` ne lisent pas la table finale ; la validation lit toujours la table construite (ADR 0020, point 6.2).

1.7. **Options écartées.** (a) *Rang juste avant `comparaison`*, après `importance_exclusions` : une étape du module `fermeture` après quatre étapes de `validation`, contre l'ordre des modules, pour rien : aucune étape de `validation` ne lit la table après marge. (b) *Marge avant la table unique* (un facteur par sexe, puis combinaison) : hors périmètre de la spécification ; sous la combinaison en l_x, un facteur appliqué à chaque sexe et le même facteur appliqué à la table unique ne donnent pas la même table (E2.10, résultat exact) ; la marge déclarée doit porter sur la table qui sort. (c) *Module `validation`* : il évalue la table, il ne la produit pas. (d) *Module nouveau `marge`* : `ORDRE_MODULES`, `CLAUDE.md` et E4.1 à modifier pour une étape qui ne cache rien que `fermeture` ne porte déjà. (e) *Paramètre de l'étape `fermeture` ou `table_unique`* : E2.16 demande une étape explicite ; une table non fermée et sans table unique n'aurait pas de marge. (f) *Fonction exportée hors plan* (`appliquer_marge(x, …)`) : second point d'entrée de calcul, sans fiche ni empreinte, contraire à l'ADR 0004.

### 2. Plan : paramètres de l'étape `marge`

2.1. **Sept paramètres, tous sans défaut** (noms indicatifs) :

| Clé | Type | Domaine |
|---|---|---|
| `echelle` | `character`, chaîne unique | `qx` ou `intensite` (décidé, M913) |
| `cle_sexe` | `character`, longueur T, ou `character(0)` explicite | modalité de sexe de la table, si `sexe` est une clé de `x$table` ; `character(0)` sinon (dont la table unique par combinaison) |
| `cle_segment` | idem | modalité du rôle `segment`, si `segment` est une clé de `x$table` |
| `facteur` | `double`, longueur T | k fini, strictement positif, **un par table** de `x$table` (décidé, M914) ; 1 est admis : la marge neutre est un paramètre comme un autre |
| `provenance_facteur` | `character`, longueur T | texte libre obligatoire par table (ni `NA`, ni vide, ni fait de seuls blancs), restitué tel quel (règle de la provenance de ω, ADR 0020, point 7.4) |
| `taux_techniques` | `double` | taux finis, positifs ou nuls, strictement croissants, au moins un : taux de la restitution de l'effet (point 5) |
| `convention_paiement` | `character`, chaîne unique | `a_echoir`, `echu` ou `continu` (les trois valeurs de `facteur_rente()`, comme l'étape `comparaison`) |

T est le nombre de tables de `x$table` : sans clé de segmentation, T = 1 et les deux désignateurs sont vides. Les tables déclarées, sans doublon, sont **exactement** celles de `x$table` : une table manquante ou une table déclarée absente est un refus, jamais une valeur étendue d'une table à une autre ; aucun recyclage (ADR 0020, point 7.3). La canonisation conserve l'ordre reçu ; les résultats suivent l'ordre des tables de `x$table`.

2.2. **Le plafonnement n'est pas un paramètre déclaré** (proposé ; écart nommé au point 17 (i)). M913 définit l'échelle `qx` par q′ = min(kq, 1) ; M915 nomme la règle `plafonnement_un`, sous `qx` seulement. Un paramètre qui n'admet qu'une valeur ne déclare rien : la règle est **nommée et restituée** par l'étape (`parametres`, élément `marge` de `x$table`, rapport figé), non déclarée. Si une seconde règle est admise un jour (refuser au lieu de plafonner), `echelle` devient gouvernant et la règle un paramètre conditionnel.

2.3. **Ni âges, ni durées** (proposé). L'effet est restitué **à tous les âges** de chaque table, en viager : sa taille est celle de la table, non celle de la base. Les rentes temporaires et les cellules d'un tarif relèvent de l'étape `comparaison`. Le sens de la marge (abattement, majoration, neutre) n'est pas déclaré : il se lit de k, et l'étape le restitue.

2.4. **Lieu des contrôles** (ADR 0020, point 7.6). Par `valider_plan()`, avant toute exécution, par la fonction de contrôle du module (indicatif `controler_parametres_marge()`) : forme et type de chaque paramètre, longueurs égales, désignateurs face aux **clés de `x$table` déduites du plan**, facteur fini et positif, provenance présente, taux, convention. L'expression des clés déduites du plan, écrite en ligne pour la comparaison (« Contexte »), devient **une fonction de `R/construire_table.R`** (indicatif `cles_table_plan()`), appelée pour `comparaison` et pour `marge` : une seule définition (`grep`). À l'exécution, refus du module : tables déclarées différentes de celles de `x$table`.

2.5. **Options écartées.** (a) *Facteur scalaire commun* : contredit M914 ; une valeur commune se répète T fois. (b) *Facteur par bande d'âges* : reporté (M914 ; issue B1 à proposer) ; il créerait des ruptures aux bornes et demanderait une nature nouvelle dans `coherence_regularite` (spécification, *rapporté*). (c) *Taux et convention lus dans l'étape `fermeture` ou `comparaison`* : une étape ne lit pas les paramètres d'une autre, et la marge existe sans elles. (d) *Paramètre `sens` et taux d'abattement positif* : redondant avec k, et deux écritures d'une même marge. (e) *Liste imbriquée par table* : hors de la forme du plan (ADR 0020, point 7.7 (a)).

### 3. Table après marge : `x$table`, troisième passage, septième élément

3.1. **Définitions.** La **table avant marge** est la table finale que rendrait le même plan sans l'étape `marge` ; les définitions des ADR 0020 et 0022 s'y appliquent sans changement. La **table après marge** en est la transformation par l'étape `marge`. **Sous un plan qui déclare l'étape, `x$table` est la table après marge** (décidé, M916).

3.2. **Transformation** (décidé, M913 et M915 ; spécification, § 1, 4, 5 et 6). Par table, de facteur k :
- échelle `qx` : q′ = min(k·q, 1), règle nommée `plafonnement_un` ;
- échelle `intensite` : q′ = −expm1(k·log1p(−q)), soit μ′ = k·μ sous la règle unique du moteur (force constante sur l'âge entier, ADR 0017, point 1.3) ;
- **q = 1 est conservé** sous les deux échelles (q_ω = 1, ou q = 1 d'un âge estimé sans fermeture) : règle explicite sous `qx`, où k < 1 le ramènerait à k (*vérifié*, « Contexte ») ;
- **k = 1 exactement : q′ est une copie de q**, sans calcul (*vérifié* : le calcul ne rend pas q au bit sous `intensite`).

Une fonction pure du module `fermeture` (indicatif `appliquer_marge(qx, facteur, echelle)`), une seule définition (`grep`), porte ces quatre règles et rend q′ avec l'**état de marge** de chaque âge, pris dans un vocabulaire fermé (constante indicative `ETATS_MARGE`) : `inchangee` (k = 1), `transformee`, `plafonnee` (échelle `qx` : q < 1 et k·q ≥ 1), `un_conserve` (q = 1), et `arrondie_un` (échelle `intensite` : q < 1 et q′ égal à 1 en double précision ; précédent `qx_arrondi_un` ; proposé, point 17 (iii)).

3.3. **Troisième passage de `table_finale()`** (proposé). `calculer_marge()` n'écrit pas `x$table` : elle rend dans son `resultat` les valeurs après marge par (table, âge) (élément indicatif `valeurs_marge`, point 5.2). L'orchestration appelle `table_finale()` une troisième fois, juste après l'étape, avec un argument nouveau `marge` (`NULL` par défaut d'argument de fonction interne, non de paramètre du plan), déclenché **par une propriété du `resultat`** (`valeurs_marge` non `NULL`), aucun nom d'étape n'étant testé (précédent : ADR 0022, point 3.4). Le passage recopie q′, tire l'intensité de q′ par la règle unique, et assemble `sorties` et l'élément `marge`. **L'invariant de l'ADR 0020, point 2.4, tient** : un seul producteur de `x$table`. Critère mécanique : une seule définition de `table_finale` dans `R/` ; ses seuls appels sont dans `construire_table()`, **trois sites au plus** (`grep -n 'table_finale(' R/*.R`). Recalcul (ADR 0020, point 8.1) : `identical(x$table, table_finale(…, combinaison = x$etapes$table_unique$resultat, marge = x$etapes$marge$resultat))` ; `table_finale(…, marge = NULL)` redonne la table avant marge, qui reste donc recalculable (M916).

3.4. **Sept éléments, toujours présents** (proposé ; question (2) du § 1.62 ; **contrat partagé « objet résultat »**). `x$table` est une liste nue à sept éléments, dans cet ordre : `axes`, `cles`, `valeurs`, `sorties`, `intensite_analytique`, `zone_fermee`, **`marge`**. Sans étape `marge`, `marge` vaut `NULL` et garde son nom (règle de l'ADR 0020, point 3.1 : la structure ne dépend ni du plan ni des données) ; les deux premiers passages rendent donc sept éléments. Ajouter un élément est compatible au sens de l'ADR 0007, point 6.3.

3.5. **Élément `marge`** : `data.frame` nu, **une ligne par table**, dans l'ordre des tables de `valeurs` : colonnes de `cles` (clé de la ligne), puis (indicatif) `echelle`, `facteur`, `provenance_facteur`, `sens` (`abattement`, `majoration`, `neutre`), `regle_plafonnement` (`plafonnement_un` sous `qx`, `NA` sous `intensite`), `ages_portes_a_un` (nombre d'âges où q′ = 1 alors que q < 1), `age_min_porte_a_un` et `age_max_porte_a_un` (`NA` pour un ensemble vide ; précédent des bornes de `zone_fermee`). Il rend la table **autoporteuse** au sens de l'ADR 0020, point 3.6 : qui ne lit que `x$table` (export, application, suivi) sait qu'elle porte une marge, sur quelle échelle, de quel facteur et de quelle provenance, sans ouvrir `etapes`. Sous une marge neutre, l'élément est présent et dit `neutre`.

3.6. **Autres éléments, sous une marge non neutre** (spécification, § 10 ; proposé pour la forme) :
- `axes`, `cles` : inchangés.
- `valeurs` : mêmes colonnes, mêmes lignes ; `qx` vaut q′ ; `intensite` est tirée de q′ par `table_finale()` (une direction, une fonction : l'invariant (v) tient ; sous l'échelle `intensite`, μ′ = k·μ vaut à l'arrondi près, la colonne n'étant jamais k fois celle d'avant) ; `etat` et `etat_construite` sont **recopiés sans changement**. `etat` dit d'où vient la valeur avant marge (estimée, remplacée, extrapolée, fin de table) ; la marge n'est pas un état d'`ETATS_TABLE_FINALE` (aucun vocabulaire combinatoire, ADR 0020, point 4.4) : un âge `extrapolee` peut être plafonné.
- `sorties` : les deux lignes `qx` et `intensite`, dont le statut dit « après marge » (textes fixes du module, par échelle, visés par `actuary`) ; la ligne de l'intensité analytique disparaît.
- `intensite_analytique` : `NULL` ; k fois une loi de Kannisto n'en est pas une, et la loi ajustée reste dans `etapes$fermeture$resultat`.
- `zone_fermee` : `identical()` à celle de la table avant marge ; elle décrit la **fermeture** (méthode, x_r, ω, plages, l_ω/l_{x_r} de la table avant marge), ce que la mention de la section `table_finale` dit (point 10.2).

3.7. **Marge neutre** (spécification, § 6). La marge est neutre si et seulement si **tous** les facteurs valent exactement 1. Les six premiers éléments sont alors `identical()` à ceux du même plan sans l'étape ; seul `marge` diffère (`NULL` sans l'étape).

3.8. **`qx_avant` vit dans l'étape, non dans `x$table`** (proposé ; précise M916, point C à l'acceptation). La valeur avant marge de chaque âge est recopiée dans `etapes$marge$resultat$valeurs_marge` (point 5.2), `identical()` au `qx` de la table avant marge. `valeurs` garde ses sept colonnes : c'est la règle de l'ADR 0020, point 3.3 (« ni valeur construite d'un âge remplacé, qui reste dans les étapes », D16 (a)), appliquée à la marge ; tous les lecteurs de `valeurs` restent inchangés.

3.9. **Options écartées.** (a) *Pas de septième élément*, marque dans `etapes$marge` seulement : une table exportée ou affichée sans rien qui dise qu'elle porte une marge, sous un usage best estimate, est le défaut que l'ADR doit rendre impossible. (b) *Colonnes `qx_avant` et `etat_marge` dans `valeurs`* : conditionnelles, la structure dépendrait du plan ; toujours présentes, toute table porterait deux colonnes sans objet, et les douze références à table, les lecteurs et les invariants (iii) changeraient. (c) *Septième élément en format long par âge* : il doublerait `valeurs_marge` ; le descripteur par table suit le précédent de `zone_fermee`. (d) *`x$table` avant marge, table après marge dans l'étape* : écartée par M916. (e) *Deux tables dans `x$table`* (`avant`, `apres`) : chaque lecteur aurait à choisir. (f) *État `plafonnee` dans `valeurs$etat`* : vocabulaire combinatoire. (g) *Écriture de `x$table` par la fonction d'étape* : second écrivain. (h) *l_ω/l_{x_r} recalculé après marge dans `zone_fermee`* : l'élément mêlerait la description de la fermeture et l'effet de la marge (question 3 à `actuary-approfondi`).

### 4. Contrôle du contrat

4.1. **`controler_table_finale()` s'applique à la table avant marge** (proposé), c'est-à-dire aux deux premiers passages, comme aujourd'hui ; ses invariants (i) à (x) et (ii′) à (ix′) ne changent pas, à deux retouches près : (i) « sept noms » ; (xi), ajouté : `marge` vaut `NULL`.

4.2. **Contrôle propre de la table après marge** (proposé), par une fonction de `R/construire_table.R` (indicatif `controler_table_apres_marge(apres, avant, marge)`), appelée juste après le troisième passage, avant tout lecteur ; toute violation est une erreur de programmation (`stop()`, jamais `refuser()`). `avant` est la table avant marge, déjà contrôlée ; `marge` le `resultat` de l'étape. Invariants :
- (m-i) liste nue, seul attribut `names`, sept noms dans l'ordre ;
- (m-ii) `axes` et `cles` `identical()` à ceux d'`avant` ;
- (m-iii) `valeurs` : `data.frame` nu, mêmes colonnes et types ; clés, `age`, `etat` et `etat_construite` `identical()` à ceux d'`avant` ;
- (m-iv) `qx` fini dans [0, 1] et `identical()` à la colonne après marge de `valeurs_marge` (mêmes clés, mêmes âges, même ordre) ; `intensite` `identical()` à `-log1p(-qx)` ;
- (m-v) la colonne avant marge de `valeurs_marge` est `identical()` au `qx` d'`avant` ;
- (m-vi) **q = 1 conservé** : toute ligne où `avant` vaut 1 vaut 1 ; ailleurs, `qx` ne vaut 1 (et `intensite` `Inf`) qu'aux âges à l'état `plafonnee` ou `arrondie_un` ;
- (m-vii) élément `marge` : `data.frame` nu, une ligne par table dans l'ordre de `valeurs`, clés uniques, `identical()` aux colonnes de même nom de l'élément `tables` de l'étape ;
- (m-viii) marge neutre : les six premiers éléments `identical()` à ceux d'`avant` ; sinon `intensite_analytique` `NULL`, `sorties` à deux lignes, `zone_fermee` `identical()` à celle d'`avant`.

L'exactitude de la transformation n'y est pas recalculée (tests de `appliquer_marge()` ; précédent : ADR 0022, point 3.6).

4.3. **Option écartée : un troisième mode de `controler_table_finale()`.** Les invariants d'après marge sont relatifs à la table avant marge, déjà contrôlée ; (vi) (« `Inf` à cette seule ligne »), (vii) (lignes `estimee` identiques à la table construite) et (x) (q recalculé depuis `intensite_analytique`) n'y tiennent pas. Les y loger demanderait une condition par invariant ; les relâcher pour toute table retirerait la garde des tables sans marge.

### 5. Objet rendu : `etapes$marge`, effet restitué par l'étape

5.1. **Forme commune des étapes** : `parametres`, `resultat`, `diagnostics`. `parametres` porte les paramètres effectifs par table, les règles nommées (échelle, `plafonnement_un`, conservation de q = 1, copie à k = 1), la convention R1 quand la table n'est pas fermée, et les statuts (point 16). **L'usage déclaré n'y figure pas** (point 6.2).

5.2. **`resultat`** : quatre éléments toujours présents, chacun un `data.frame` nu lu par ses noms (noms indicatifs ; colonnes fixées par la spécification d'`actuary`) :

| Élément | Une ligne par | Contenu |
|---|---|---|
| `tables` | table | colonnes de l'élément `marge` de `x$table` ; en plus : table fermée ou lue sous R1, dernier âge, survie après marge jusqu'au premier âge porté à 1 |
| `valeurs_marge` | (table, âge) | `qx_avant`, `qx_apres`, `etat_marge` ; e_x et e̊_x avant et après ; écarts |
| `facteurs` | (table, âge, taux) | facteur de rente avant et après, écart, rapport ; survie au dernier âge à valeur (R1) avant et après |
| `statuts` | grandeur | statut au sens d'E2.20 (point 16) |

Les grandeurs « avant » et « après » sont en colonnes d'une même ligne : il n'y a que deux tables, toujours les mêmes, et la clé d'une ligne reste courte (point 9).

5.3. **Calcul** (décidé, M648, D15 (a) : une seule somme de survie). Toute espérance de vie et tout facteur est un appel de `facteur_rente()` sur les q de la table avant marge et sur ceux de la table après marge : e_x, échu au taux 0 ; e̊_x, `continu` au taux 0 ; facteur viager à chaque taux déclaré, sous la convention déclarée ; table non fermée lue sous R1, survie au dernier âge à valeur restituée. Aucune somme nouvelle (*vérifié* pour un q = 1 intérieur, « Contexte »).

5.4. **Aucune ligne « avant marge » dans l'étape `comparaison`** (proposé ; question (2) du § 1.62 ; spécification, § 9). L'effet est restitué par l'étape `marge` elle-même : E2.16 le demande « quel que soit l'usage », donc sans qu'une comparaison soit déclarée ; la comparaison oppose `x$table` à des objets `table_reference` cités par clé, avec leur empreinte, ce que la table avant marge n'est pas. **La marge ne lit pas `etapes$comparaison$resultat`**, qui s'exécute après elle : l'ADR 0023, point 5.4, est contredit sur ce point et annoté.

5.5. **Tout ce que le rapport figé affiche est dans l'objet** (ADR 0012, point 2.2) : dénombrements d'âges plafonnés, sens, écarts et rapports sont des quantités du résultat. `diagnostics` : nombre de tables, d'âges, d'âges portés à 1.

### 6. Avertissement et mention (décidé, M919)

6.1. **Avertissement `marge_usage_best_estimate`**, émis par `calculer_marge()` (`avertir()`, étape `marge`) **si et seulement si** `usage_declare` comprend le best estimate **et** la marge n'est pas neutre ; dénombrement : le nombre de tables dont le facteur diffère de 1 (proposé). Aucun refus. Texte : celui de `regulatory-approfondi` (commentaire 7625841973, § 3, texte A), visé au contrôle de conformité ; ses citations sont comparées par un test aux extraits versés sous `docs/sources/` (M922, **sous réserve** ; versement avant l'étape (1)).

6.2. **Seam** (proposé). L'orchestration passe `usage_declare` en valeur ; l'appartenance du best estimate se lit par un prédicat de `donnees`, à côté d'`USAGES_DECLARES` (indicatif `usage_comprend_best_estimate()`) : aucun code d'usage n'est écrit dans `R/fermeture.R` (`grep`). L'usage n'entre **ni dans `etapes$marge`, ni dans `x$table`** : deux constructions qui ne diffèrent que par l'usage déclaré ont `x$table` et `etapes$marge` `identical()` (témoin T5d de l'arbitrage) et diffèrent par `x$avertissements`, la fiche et l'empreinte du résultat. L'ADR 0023, point 3.4 (« aucune étape ne reçoit le bloc »), est annoté : `marge` reçoit un élément du bloc, pour ce seul avertissement, sans effet sur aucune valeur.

6.3. **Mention fixe `marge_usage`** : entrée de `MENTIONS_RAPPORT`, dans la section `etape_marge`, **dès que l'étape est au plan**, aux mêmes octets quels que soient l'usage et les facteurs ; texte du commentaire 7626722408, à viser par `regulatory`. **Pas de second avertissement** : `marge_usage_non_declare` est écarté. Sous un usage vide, ni « 2009/138 » ni « 2015/35 » n'apparaissent dans la section ni dans les avertissements (témoin T5c).

6.4. **Non retenus par le présent ADR, signalés au mainteneur.** (i) La variante facultative de l'avertissement (« pour une table certifiée, le respect des principes de prudence communément admis relève du certificateur », rapport 2015 de la Commission d'agrément, p. 17) : la mention fixe renvoie déjà au certificateur, sans citation (point H). (ii) La **mention best estimate de la zone fermée**, écartée en B46 faute d'usage déclaré (ADR 0020, point 11.3 ; M652, H) et renvoyée à `claude/marge` par l'annotation du 10/12/2026, (e) : aucune issue du périmètre ne la porte, et le motif de M652, H, repris par l'arbitrage (ne pas rattacher au régime prudentiel une table d'un autre usage), vaut encore ; la phrase neutre reste (point G).

6.5. **Options écartées.** (a) *Condition évaluée par l'orchestration* : règle de métier dans `R/construire_table.R`. (b) *Champ de fiche* (sur le modèle de `mention_l111_7`) : E2.16 demande un avertissement du moteur, et un champ incrémenterait `VERSION_FICHE` sans rien restituer de plus. (c) *Usage recopié dans `etapes$marge$parametres`* : deux sources pour une même déclaration, et T5d rompu. (d) *Second avertissement sous un usage vide* : écarté par M919.

### 7. Effet de structure A^U / A^S (#485) : paramètres de l'étape `table_unique`

7.1. **Deux grandeurs** (décidé, M918 ; spécification 7625843914). (i) `effet_structure_attendus` : attendus du portefeuille observé sous la table unique (A^U) et sous les tables finales par sexe (A^S), décès observés D, rapport A^U/A^S ; calculée sous la combinaison, **sans paramètre nouveau**. (ii) `effet_structure_valeur` : rapport des facteurs de rente R_x = ä^U_x / (s_x ä^H_x + (1 − s_x) ä^F_x) sous une **structure par sexe déclarée**, et rapport global pondéré.

7.2. **Gouvernant `effet_structure`** (proposé ; nom indicatif), paramètre de l'étape `table_unique`, chaîne unique **sans condition**, donc requis dans tout plan qui porte l'étape : `aucune` (valeur explicite, non un défaut ; précédents `variante_methode = "aucune"`, `decalages = "aucun"`) ou `structure_declaree`. Contrôle croisé avec `voie` (ADR 0017, point 3.2, complément) : sous `population_regroupee`, seule `aucune` est admise, les tables par sexe n'existant pas (refus de domaine indicatif `effet_structure_hors_combinaison`, module `fermeture`, avant le contrôle de présence). Paramètres conditionnels à `structure_declaree`, en vecteurs parallèles, **une ligne par (table unique, âge)** (noms indicatifs) : `structure_cle_segment` (`character`, longueur n, ou `character(0)` si `segment` n'est pas dans la segmentation), `structure_age` (entiers en `double`), `structure_effectif_hommes` et `structure_effectif_femmes` (`double` finis, positifs ou nuls) ; puis `structure_provenance` (texte libre obligatoire, chaîne unique), `structure_taux` (taux finis, positifs ou nuls, strictement croissants) et `structure_convention_paiement` (chaîne unique). Le moteur ne tire jamais la structure des données : elle est déclarée, comme w (ADR 0005, point 4).

7.3. **Éléments de `etapes$table_unique$resultat`**, sous la combinaison (noms indicatifs) : `effet_structure_attendus` (une ligne par table unique) et `effet_structure_attendus_ages` (par (table unique, âge)), toujours calculés ; `effet_structure_valeur` (par (table unique, taux)) et `effet_structure_valeur_ages` (par (table unique, âge, taux)), `NULL` sous `aucune`, leur nom gardé. Chaque grandeur est rendue en deux éléments, global et par âge, pour qu'**aucune clé ne porte de `NA` « total »**. Sous la population regroupée, ces éléments n'existent pas : le `resultat` de l'étape y garde ses cinq noms (sa structure dépend déjà de la voie, « Contexte »).

7.4. **Calcul.** `facteur_rente()` sur la table unique et sur les tables finales par sexe que l'étape reçoit déjà (valeur du premier passage) : calcul déterministe à tables fixées, **sans intervalle ni verdict**. L'effet de structure est mesuré **avant marge** : l'étape précède `marge`, et il mesure la combinaison, non la marge ; un texte fixe le dit. **#485 ne lit pas `etapes$comparaison$resultat`** (ADR 0023, point 5.4, contredit et annoté). Mention : celle de `regulatory-approfondi` (commentaire 7625844362), sans phrase sur L111-7.

7.5. **Options écartées.** (a) *Bloc du plan hors étapes* (question (6) du § 1.62) : un bloc porte une déclaration qu'aucune étape ne calcule (`validite_usage`) ; ici une étape calcule, et un champ de premier niveau requis toucherait tout plan (précédent M886 : 101 écritures). (b) *Étape nouvelle `effet_structure`* : une étape, une section et une ligne de matrice pour un rapport que seule `table_unique` peut former, puisqu'elle seule reçoit les tables finales par sexe. (c) *Paramètres de l'étape `comparaison`* : elle ne compare pas les tables finales par sexe (ADR 0023, point 1.3). (d) *Vides explicites en guise de non-déclaration* (sept vecteurs vides) : un gouvernant dit la même chose en une valeur. (e) *`effet_structure` conditionnel à `voie`* : un gouvernant est sans condition (profondeur 1).

### 8. Fermeture déclarée d'une table de comparaison (#529) : paramètres de l'étape `comparaison`

8.1. **Gouvernant `methode_fermeture_comparaison`** (proposé ; nom de la spécification), chaîne unique sans condition, requis dans tout plan qui porte l'étape : `aucune` (valeur explicite), `denuit_goderniaux`, `kannisto_k1` ou `coale_kisker` (décidé, M917). `kannisto_k2`, qui exige décès et exposition, est refusé par un refus nommé qui le dit. **Une méthode par plan** pour toutes les tables de comparaison fermées (même restriction que l'ADR 0020, point 7.2). Paramètres conditionnels, **une ligne par couple (table, sexe lu) fermé** (noms indicatifs, calqués sur ceux de l'étape `fermeture`) : `fermeture_table` (clé de `tables_reference`), `fermeture_sexe_table`, `fermeture_age_raccordement`, `fermeture_age_fin` (jamais nommé ω, M873), `fermeture_provenance_age_fin` (texte libre obligatoire) ; sous Denuit-Goderniaux et Kannisto K1, `fermeture_age_min_ajustement` et `fermeture_age_max_ajustement` ; sous Coale-Kisker, les cinq paramètres de la procédure. Chaque couple déclaré est cité par au moins une ligne de comparaison ; un couple cité et non déclaré reste lu tel qu'imprimé, sans plus. `PARAMETRES_CLE_TABLE` ne change pas : les clés fermées sont un sous-ensemble des clés de `etapes/comparaison/table`.

8.2. **Une seule implémentation par méthode** (proposé). La fermeture d'une suite de q_x imprimés est une fonction du module `fermeture` (indicatif `fermer_suite_qx()`), qui réemploie les fonctions d'ajustement et de valeurs existantes, lesquelles prennent déjà des vecteurs (« Contexte ») ; `validation` l'appelle par l'arête existante. Critère : une définition par fonction de méthode (`grep`) ; les bits de `calculer_fermeture()` ne changent pas (R18 à R21). Tout refus qui ne dépend que du plan et des tables est levé **avant la première étape**, par le contrôle d'entrée de la comparaison (ADR 0023, point 2.5) : méthode, table de génération (prédicat `axe_temporel_table()`), raccordement, âge de fin, domaine de la méthode, q = 1 imprimé avant le raccordement.

8.3. **Ordre et identité** (décidé, M917 ; spécification). On ferme la table imprimée, puis on la lit avec le décalage (A132-19) : la fermeture est propre au couple (table, sexe lu) et ne dépend pas de `decalages`. L'empreinte reste celle de `fiche$tables_reference`, prise sur la table reçue avant toute transformation (ADR 0015 ; ADR 0011, annotation du 05/11/2026) ; la table fermée n'a pas d'identité propre, et la fiche ne gagne aucun champ.

8.4. **Restitution : la lecture imprimée demeure, la lecture fermée s'ajoute** (E2.17 ; M873, M917). La comparaison sous R1 à la table imprimée est toujours restituée, inchangée. Une **colonne de clé `lecture`** entre dans les cinq éléments en format long (`qx`, `ordre_synthese`, `facteurs`, `esperances`, `ecarts`), après `decalages`, **toujours présente**, valeur `aucune` du gouvernant comprise :
- porteur `table_comparaison` : `imprimee`, ou `fermee` sur les lignes ajoutées par une fermeture déclarée ;
- porteur `conjonction` : `imprimee` (aucune conjonction sous `fermee`, spécification) ;
- porteur `table_experience` : `NA_character_`, comme `sexe_table` et `decalages` (la table d'expérience n'est lue sous aucune des deux lectures ; aucune valeur sentinelle).

Les lignes dont `lecture` ne vaut pas `fermee` sont, hors cette colonne, `identical()` à celles d'aujourd'hui. Élément nouveau `fermetures` : `NULL` sous `aucune` ; sinon une ligne par couple fermé (méthode, raccordement, âge de fin et provenance, dernier âge imprimé, ajustement, discontinuité au raccordement). `tables` (une ligne par ligne du plan) dit si la ligne est aussi lue fermée. Mentions : libellé « hypothèse de l'utilisateur » sur toute restitution de lecture `fermee`, en deux textes, table embarquée ou importée (commentaire 7625843526), choisis par lecture de valeurs ; mention fixe « ne remplace pas, pour la règle des rentes viagères, la comparaison à la table imprimée sous R1 ».

8.5. **Options écartées.** (a) *Fermer l'objet `table_reference` hors du moteur* (constructeur exporté) : la table fermée deviendrait une table importée d'empreinte propre, la comparaison à la table imprimée ne serait plus garantie à côté, et un export s'ajouterait. (b) *Étendre l'étape `fermeture`* : elle ferme la table d'expérience, précède la comparaison et ne reçoit aucune table de référence ; ω lui est réservé. (c) *Lignes `fermee` à la place des lignes `imprimee`* : contraire à E2.17. (d) *Cinq éléments de plus* (`facteurs_fermee`…) plutôt qu'une colonne de clé : dix éléments à tenir d'accord, pour la même information. (e) *Lecture déclarée par ligne de comparaison* : la fermeture est une propriété de la table ; la même table fermée dans une ligne et imprimée dans une autre rendrait deux suites de q_x sous un même nom. (f) *Méthode par table* : gouvernant vectoriel (ADR 0020, point 7.7 (f)).

### 9. Clés naturelles des éléments nouveaux, testées par unicité (leçon F1 de B58)

9.1. **Règle** (proposé ; question (8) du § 1.62). Tout élément nouveau en format long, et tout groupe de vecteurs parallèles du plan, a une **clé naturelle écrite ici**, portée par une constante du module qui le produit (précédent : `CLE_LIGNE_COMPARAISON`, `R/validation.R:4399`), et **testée par unicité** : `anyDuplicated()` nul sur les colonnes de la clé, un `NA` comptant comme une valeur.

| Objet | Une ligne par | Clé naturelle |
|---|---|---|
| `x$table$marge` | table | colonnes de `x$table$cles` |
| `etapes$marge$resultat$tables` | table | colonnes de `x$table$cles` |
| `etapes$marge$resultat$valeurs_marge` | (table, âge) | colonnes de `cles`, `age` |
| `etapes$marge$resultat$facteurs` | (table, âge, taux) | colonnes de `cles`, `age`, `taux` |
| `etapes$marge$resultat$statuts` | grandeur | `grandeur` |
| plan, étape `marge` | table | désignateurs présents (`cle_sexe`, `cle_segment`) |
| `effet_structure_attendus` | table unique | clés de segmentation hors `sexe` |
| `effet_structure_attendus_ages` | (table unique, âge) | les mêmes, `age` |
| `effet_structure_valeur` | (table unique, taux) | les mêmes, `taux` |
| `effet_structure_valeur_ages` | (table unique, âge, taux) | les mêmes, `age`, `taux` |
| plan, structure déclarée | (table unique, âge) | `structure_cle_segment` (si présent), `structure_age` |
| `etapes$comparaison$resultat$fermetures` | couple fermé | `table`, `sexe_table` |
| plan, fermetures de comparaison | couple fermé | `fermeture_table`, `fermeture_sexe_table` |
| `qx` (comparaison) | ligne, lecture, génération, âge | `porteur`, `comparaison`, `table`, `sexe_table`, `decalages`, **`lecture`**, `generation`, `age` |
| `ordre_synthese` | ligne, lecture, génération | les six premières, `generation` |
| `facteurs` | porteur, lecture, cellule, durée, taux | les six premières, `generation`, `age`, `duree`, `taux` |
| `esperances` | porteur, lecture, cellule | les six premières, `generation`, `age` |
| `ecarts` | ligne, lecture, cellule, durée, taux | les six premières, `generation`, `age`, `duree`, `taux` |

Un lecteur qui joint deux éléments le fait sur la clé entière. Les clés de `x$table$valeurs` (`cles`, `age`), de `comparaisons` et de `tables` (`CLE_LIGNE_COMPARAISON`) ne changent pas.

9.2. **Tests** (critère d'acceptation commun du § 1.62). Pour chaque ligne du tableau : (i) unicité sur chaque référence nouvelle ; (ii) un **cas adverse construit pour entrer en collision sur une clé plus courte** — deux tables qui ne diffèrent que par `segment` ; une table unique par segment ; deux lignes de même clé de table qui ne diffèrent que par le sexe lu, par les décalages, ou par la lecture ; un couple fermé cité par deux lignes de comparaison. Le témoin échoue sur une clé amputée d'une colonne (règle des témoins, C7 du § 1.49). L'audit structurel (A) relit ce tableau contre l'objet **avant** l'étape (R).

### 10. Rapport figé

10.1. **Section `etape_marge`** (nature `etape`, étape `marge`, racine `etapes/marge`), placée après `etape_table_unique` et avant `etape_homogeneite` (ordre d'`ETAPES`, test U15) : 24 sections, dont 13 de nature `etape`. Une construction sans l'étape y lit « non demandée par le plan ». Les quatre éléments de `resultat` sont restitués **en entier** (taille de la table, non de la base) : aucun chemin n'entre dans `CHEMINS_STRUCTURE_SEULE`. Mentions fixes : `marge_usage` (point 6.3), toujours ; règle de l'échelle ; plafonnement et q = 1 conservé ; convention R1 pour une table non fermée.

10.2. **Section `table_finale`** : elle restitue l'élément `marge` ; quand il n'est pas `NULL`, une mention fixe (indicatif `table_apres_marge`), choisie par lecture de l'objet, dit que les valeurs sont celles de la table après marge, que la zone fermée décrit la fermeture de la table avant marge, et renvoie à la section `etape_marge`.

10.3. **Autres sections.** `etape_coherence_regularite` : mention fixe, choisie par lecture de `table/marge`, que les natures `finale` et `unique` portent sur la table avant marge. `etape_table_unique` : éléments de l'effet de structure, mention du point 7.4, texte « mesuré avant marge ». `etape_comparaison` : élément `fermetures`, mentions du point 8.4. Tout texte nouveau porte ses caractères non ASCII en échappements (incident de `977a21a`). Le décompte de `MENTIONS_RAPPORT` (138 à `94f1ff3`) change ; **les octets du rapport figé changent pour toute construction** (section `etape_marge`, élément `marge`).

### 11. Refus nommés et leurs modules (indicatifs ; messages visés par `actuary`)

| Motif | Module | Levé | Cas |
|---|---|---|---|
| `marge_sans_table_finale` | `construire_table` | plan | plan sans étape productrice |
| `marge_transition_hors_deces` | `construire_table` | plan | état d'arrivée autre que `deces` (M920, sous réserve) |
| `parametre_manquant`, `parametre_inattendu` (existants) | `construire_table` | plan | étape `marge` sans l'un de ses paramètres ; paramètre conditionnel de #485 ou de #529 absent ou en trop selon son gouvernant |
| `marge_echelle_invalide` | `fermeture` | plan | valeur hors de `qx`, `intensite` |
| `marge_tables_invalides` | `fermeture` | plan | longueurs inégales, désignateur mal formé, en double, ou discordant des clés de `x$table` déduites du plan |
| `marge_facteur_invalide` | `fermeture` | plan | facteur non fini, négatif ou nul |
| `marge_provenance_absente` | `fermeture` | plan | provenance `NA`, vide ou faite de blancs |
| `marge_taux_invalides`, `marge_convention_invalide` | `fermeture` | plan | taux ou convention hors domaine |
| `marge_tables_discordantes` | `fermeture` | exécution | table de `x$table` sans facteur, ou table déclarée absente |
| `effet_structure_invalide`, `effet_structure_hors_combinaison` | `fermeture` | plan | gouvernant hors liste ; `structure_declaree` sous la population regroupée |
| `structure_declaree_invalide` | `fermeture` | plan | longueurs inégales, ligne (segment, âge) en double, effectif non fini ou négatif, total nul, provenance absente, taux ou convention hors domaine |
| `structure_declaree_discordante` | `fermeture` | exécution | segment ou âge déclaré absent de la table unique ; table unique sans ligne |
| `comparaison_fermeture_methode_non_admise` | `validation` | plan | méthode hors liste, dont `kannisto_k2` |
| `comparaison_fermeture_lignes_invalides` | `validation` | plan | longueurs inégales, couple en double, couple non cité par une ligne de comparaison, âge non entier, provenance absente |
| `comparaison_fermeture_table_generation` | `validation` | entrée | table à axe de génération déclarée pour une fermeture (M917) |
| `comparaison_fermeture_hors_domaine` | `validation` | entrée | raccordement au-delà du dernier âge imprimé plus un, âge de fin non supérieur à ce dernier âge ou supérieur à `AGE_ABERRANT`, plage d'ajustement hors des âges imprimés, q = 1 imprimé avant le raccordement, domaine de la méthode |

**Aucun refus** pour un q porté à 1 (règle restituée), ni pour l'usage déclaré (E2.16 : « sans refuser »). Un témoin rouge avant le code par motif.

### 12. Fiche, `VERSION_FICHE`, rejeu, empreintes

12.1. **Aucun champ de fiche nouveau ; `VERSION_FICHE` reste 7** (proposé ; point D à l'acceptation). Les paramètres de `marge`, de l'effet de structure et des fermetures de comparaison vivent dans `fiche$plan` ; la table finale n'est pas dans la fiche ; l'avertissement suit le chemin de tous les avertissements ; la table de comparaison fermée n'a pas d'identité propre (point 8.3). Ni l'ensemble des champs possibles, ni les types canoniques, ni l'ordre canonique d'aucune valeur du plan ne changent : la règle de l'ADR 0011, point 10 (c), n'est pas déclenchée (précédents : ADR 0017, point 6 ; ADR 0020, point 12.1 ; ADR 0022, point 9.1). À confirmer par la mesure au commit de #530 : `fiche/@noms` et `fiche/version_fiche` identiques dans R1 à R24. Si `coder` constate qu'un champ est nécessaire, il s'arrête et le signale.

12.2. **Ce que B59 fait pour la première fois** (à l'attention du mainteneur ; point E). Deux gouvernants **requis** s'ajoutent à deux étapes **déjà fusionnées** (`table_unique`, `comparaison`). Un plan de B58 qui porte l'une d'elles est refusé `parametre_manquant` tant qu'il ne déclare pas `aucune` ; une fiche de version 7 produite avant B59 avec l'une d'elles est refusée de même au rejeu, par ce refus nommé de `valider_plan()` (*hypothèse* pour le chemin du rejeu, à mesurer au commit de #529), l'empreinte du code et la version du package dans la fiche disant l'écart. C'est la conséquence voulue de « aucun défaut implicite » (ADR 0007, point 5.1) : l'absence n'est jamais lue comme `aucune`, donc aucune confusion n'est possible, et `version_fiche` n'a rien à distinguer (elle ne numérote pas le catalogue des paramètres : une fiche à étape `comparaison` rejouée par un code antérieur est refusée `etape_inconnue`, ADR 0022, point 9.2). Coût mesuré dans `tests/` (`grep -rh … | wc -l`, `grep -rl … | wc -l`) : 16 lignes portant `voie = ` dans 5 fichiers, 19 lignes portant `cellules_tarif = ` dans 3 fichiers, constructeur des références compris.

12.3. **Rejeu et empreintes.** Signatures de `construire_table()` et de `rejouer_fiche()` inchangées ; rejeu d'une fiche à marge `identical` hors `execution`. Empreinte du résultat : elle couvre `table/marge` et `etapes/marge`. Empreinte du code : changée par les étapes (1), (3) et (4), comparée par jeton. Aucune représentation n'est créée ni incrémentée ; la grammaire `tablexp plan 1` n'est pas étendue (vecteurs parallèles de types de base : *hypothèse*, sur le précédent de l'ADR 0023, à mesurer par un aller-retour `lire_plan(ecrire_plan())`).

### 13. Références, transitions, visas

13.1. **Effet attendu sur R1 à R24** (*hypothèse*, à mesurer à chaque commit ; toute autre ligne est une régression) :

| Commit | Références | Lignes |
|---|---|---|
| (1) #530 | R10, R13, R15 à R24 (les douze qui portent une table) | `table/@noms` (six noms → sept) ; ligne nouvelle `table/marge<TAB>NULL<TAB>0` ; `fiche/empreintes/resultat` (en-tête) |
| (1) #530 | R1 à R9, R11, R12, R14 | aucune (jeton de l'empreinte du code seul) |
| (3) #529 | R23, R24 | plan : `…/comparaison/@noms` et `methode_fermeture_comparaison` = `aucune` ; `etapes/comparaison/resultat/@noms` (dix noms → onze), `fermetures` `NULL` ; colonne `lecture` des cinq éléments ; colonne nouvelle de `tables` ; `parametres` de l'étape ; empreinte du résultat |
| (4) #485 | R21 | plan : `…/table_unique/@noms` et `effet_structure` = `aucune` ; `etapes/table_unique/resultat/@noms` (quatre noms → huit) ; valeurs nouvelles de `effet_structure_attendus` et de `effet_structure_attendus_ages` ; deux éléments `NULL` ; empreinte du résultat |
| (4) #485 | R22 | plan : `effet_structure` = `aucune` ; empreinte du résultat |

**Aucune table finale, aucun verdict, aucune valeur existante ne change.** Chaque commit déclare sa transition dans `TRANSITIONS_EN_COURS`.

13.2. **Visas.** Structure de `x$table` et paramètres nouveaux : `actuary-approfondi` (aucune valeur de table finale ne change) ; le mainteneur accepte le septième élément avec le présent ADR (point B). Grandeurs nouvelles de R21 : `actuary-approfondi`. Références nouvelles : **mainteneur**.

13.3. **Références nouvelles** (proposition, soumise au plan d'`actuary-approfondi`) : **R25** (#530 : échelle `qx`, majoration, table fermée par Denuit-Goderniaux, usage best estimate : plafonnement et avertissement) ; **R26** (#530 et #485 : échelle `intensite`, abattement, table unique par combinaison, `effet_structure = structure_declaree`) ; **R27** (#529 : comparaison à une table du moment sous une fermeture déclarée, une ligne avec décalages). Créées une seule fois, à l'étape (R), après l'audit structurel (A) ; annotation de l'ADR 0009 à (R).

### 14. Ordre des commits (confirme le § 1.62)

(1) **#530**, d'abord : il fixe le contrat de `x$table` que lisent la comparaison et l'export, et porte `cles_table_plan()`. (3) **#529**, puis (4) **#485** : sans dépendance entre elles (l'une dans `R/validation.R` et une fonction de `R/fermeture.R`, l'autre dans `calculer_table_unique()`) ; #485 en dernier, parce qu'elle est la première à sortir en cas de repli (§ 1.62, risque (i)). Puis (A), audit structurel sur les clés du point 9, et (R), étape de références unique. Un commit `moteur:` par issue, avec son tableau avant / après et sa transition. Avant (1), si M922 est confirmée : commit `docs:` de versement des extraits européens.

### 15. Critères mécaniques et tests qui protègent la décision

Critères : `graphe_modules.R` vert sans modification d'`ORDRE_MODULES` ni d'`APPELS_AUTORISES` ; une définition de `table_finale`, trois sites d'appel au plus, tous dans `construire_table()` ; une définition de `facteur_rente`, d'`appliquer_marge`, de `cles_table_plan` et de chaque fonction de méthode de fermeture ; aucun code d'usage dans `R/fermeture.R` ; sections `etape` concordantes avec `ETAPES$etape` ; complétude de la matrice des recettes ; invariant des gouvernants de profondeur 1. Tests : témoins T1 à T11 de la spécification de #530 et T5a à T5e de l'arbitrage ; marge neutre : six éléments `identical()` à ceux du plan sans l'étape, sous les deux échelles ; chaque invariant (m-i) à (m-viii) violé seul lève l'erreur de programmation ; recalcul du point 3.3 sur l'objet rendu ; `qx_avant` `identical()` au `qx` du plan sans l'étape ; recoupement par calcul direct (`k*q`, `cumprod(1 - q)`, tolérance relative 10⁻¹²) ; un témoin par refus du point 11 ; unicités du point 9 ; lignes de comparaison hors `fermee` `identical()` à celles de R23 et R24 hors colonne `lecture` ; identité exacte R_x = 1 quand s_x = π_x sous la combinaison en l_x (spécification de #485) ; aller-retour du plan, sous `LC_ALL=C` compris ; rejeu `identical` hors `execution`. Scénarios adverses de l'étape (6) : ceux du § 1.62, plus la comparaison d'une table plafonnée en cours de table.

### 16. Statuts (E2.20)

Textes fixes des modules, visés par `actuary` (spécification, § 12, *rapporté*). k : convention de l'utilisateur. q après marge : transformation déterministe de la table avant marge, résultat exact en arithmétique exacte, approximation numérique en double précision ; **ce n'est plus une estimation de la loi de la transition, mais un écart déclaré à cette estimation**. e_x, e̊_x, facteurs, écarts et rapports : textes de l'étape `comparaison` (ADR 0023, point 11). Effet de structure : calcul déterministe à tables fixées ; la structure déclarée et le poids sont des conventions ; aucun intervalle, aucun verdict. Lecture `fermee` d'une table de comparaison : hypothèse de l'utilisateur, non la table imprimée. Aucune de ces grandeurs n'est un constat de simulation.

### 17. Écarts à la spécification et aux lectures, soumis à l'examen d'`actuary-approfondi`

(i) plafonnement nommé et restitué, non déclaré (point 2.2) ; (ii) l'état `plafonnee` est un état de marge de `valeurs_marge`, non une valeur de `valeurs$etat` (points 3.2 et 3.6) ; (iii) état `arrondie_un` sous l'échelle `intensite`, que la spécification ne prévoit pas (« aucun plafonnement n'est nécessaire » : vrai de la règle, non de l'arrondi) ; (iv) `qx_avant` dans l'étape, non dans `x$table` (point 3.8) ; (v) `intensite_analytique` `NULL` pour toutes les tables dès que la marge n'est pas neutre, tables de facteur 1 comprises ; (vi) grandeurs « avant » et « après » en colonnes d'une même ligne (point 5.2) ; (vii) convention de paiement de la marge prise dans les trois valeurs de `facteur_rente()` ; (viii) #485 : quatre éléments pour deux grandeurs, éléments absents (et non `NULL` nommés) sous la population regroupée, gouvernant requis sous cette voie avec la seule valeur `aucune` ; (ix) #529 : `lecture` à `NA` sous le porteur `table_experience` et `imprimee` sous la conjonction, une méthode par plan, fermeture propre au couple (table, sexe lu) ; (x) dénombrement de l'avertissement : tables de facteur différent de 1 ; (xi) témoin T7 de la spécification (`identical(x$table, appliquer_marge(table_finale(…)))`) reformulé en recalcul par `table_finale(…, marge = …)` (point 3.3), `appliquer_marge()` portant sur des q_x et non sur une table.

### 18. Annotations

Écrites avec la présente proposition, **pour prendre effet à l'acceptation** : ADR 0020 (points 1.1, 2.2 à 2.4, 3.1, 3.3 à 3.6, 4.1, 5.2, 8.1, 9, 10.1, 11.2, 11.3, 12.1) et ADR 0023 (points 1.1, 2.1, 2.3, 3.4, 5.2, 5.4, 6.2, 8.4, 9, « Ce que l'ADR ne règle pas », annotation du 11/12/2026, (a)). À porter par `architect` à l'acceptation : ADR 0007 (point 5.2 : paramètres de `marge`, gouvernants ajoutés ; liste des étapes), ADR 0012 (point 2.6 : section `etape_marge`, mentions), ADR 0022 (points 2, 3.5 et 5 : gouvernant `effet_structure`, troisième site d'appel, éléments de l'effet de structure), ADR 0015 (point 1.2 : une clé citée aussi par une fermeture de comparaison) ; ADR 0009 à l'étape (R).

## Options écartées

Les options propres à un point sont à ce point (1.7, 2.5, 3.9, 4.3, 6.5, 7.5, 8.5). Options d'ensemble :

- **Pas d'ADR, annotations des ADR 0020 et 0023 seulement** (D4 (c) du § 1.62, écartée par M906) : une étape, un élément de `x$table` et deux gouvernants touchent deux contrats partagés (objet résultat, format du plan).
- **Trois ADR** (marge ; effet de structure ; fermeture d'une table de comparaison) : les trois issues touchent les mêmes lieux (`x$table`, `fermeture`, étape `comparaison`, plan), partagent la question de `VERSION_FICHE`, la règle des clés naturelles et l'unique étape de références.
- **Marge hors de la construction**, sur un objet `construction` déjà rendu : ni fiche, ni empreinte, ni rejeu ; la table employée ne serait pas celle que la fiche décrit.
- **Marge par quantile dans B59** : écartée par M912 ; aucune table fermée ni table unique ne porte d'incertitude définie.

## ADR rouverts ou annotés

Le présent ADR **contredit la lettre** de deux ADR acceptés, et dit pourquoi les rouvrir.

- **ADR 0020** : point 3.1 (six éléments) ; point 2.2 annoté le 07/12/2026 (deux sites d'appel au plus) ; points 1.1 et 4.1 (valeur `estimee` `identical()` à la table construite) ; point 5.2 et M652, R3 (avec une fermeture, `Inf` à ω seulement) ; point 3.5 (`intensite_analytique` présent sous Kannisto). *Pourquoi* : la table finale y était, par construction, la table construite prolongée ; l'ADR 0022 y a ajouté une première transformation ; la marge en est la seconde, et la première qui s'écarte volontairement de l'estimation. Les invariants ne sont pas relâchés : ils valent, inchangés, pour la **table avant marge**, que `controler_table_finale()` contrôle toujours ; la table après marge reçoit son contrôle propre (point 4).
- **ADR 0023** : point 5.4 (la marge et #485 liraient `etapes$comparaison$resultat`) ; point 3.4 (« aucune étape ne reçoit le bloc »). *Pourquoi* : l'ordre des modules place la marge et la table unique avant la comparaison ; E2.16 demande l'effet de la marge sans qu'une comparaison soit déclarée ; l'avertissement est une règle de métier qu'une étape doit émettre.

## Conséquences

- **Fichiers** (indicatif) : `R/construire_table.R` (`ETAPES`, `PARAMETRES_ETAPES`, `valider_plan()`, `cles_table_plan()`, boucle des étapes, `controler_table_finale()`, `controler_table_apres_marge()`) ; `R/fermeture.R` (`calculer_marge()`, `appliquer_marge()`, `table_finale()`, `calculer_table_unique()`, `fermer_suite_qx()`) ; `R/validation.R` (étape `comparaison`) ; `R/donnees.R` (prédicat d'usage, matrice des recettes) ; `R/rapport.R` (section, mentions) ; `tests/` ; `docs/latex/` par `docwriter` à l'étape (5), dont la forme de `x$table` (« six éléments », `docs/latex/doc_outil_tables.tex:6741` et `:20678`) et les renvois à E2.16 (`:32882`, `:32899`). `NAMESPACE`, `DESCRIPTION`, `ORDRE_MODULES`, `CLAUDE.md` : inchangés.
- **Effet sur les résultats** : point 13 ; aucune table finale ni aucun verdict existants changés ; `EMPREINTE_CODE` changée ; octets du rapport figé changés pour toute construction ; trois références nouvelles proposées.
- **Plans existants** : point 12.2.
- **Taille de `R/fermeture.R`** (3 554 lignes à `94f1ff3`, `wc -l`) : le module grandit d'une étape et d'une restitution ; un découpage en plusieurs fichiers demanderait de rouvrir l'ADR 0007, point 1.2, ce que le présent ADR ne fait pas.
- **Export (#437)** : il lit `x$table`, donc la table après marge, et sait par l'élément `marge` qu'elle en porte une ; la colonne avant marge, s'il la veut, est dans `etapes$marge$resultat$valeurs_marge`. Le contrat se fixe ici une fois (§ 1.62, risque (ii)).
- **Risques.** (i) Une comparaison d'une table plafonnée en cours de table : *hypothèse*, scénario adverse. (ii) Volume du rapport : l'effet à tous les âges et à chaque taux, par table ; constat de mesure au commit, sans seuil (ADR 0012, point 2.9). (iii) Texte de l'avertissement : ses citations ne sont comparables par un test qu'une fois les extraits versés (M922).
- **Ce que l'ADR ne règle pas** : la marge par quantile (#531, `claude/bootstrap`) ; la marge par bande d'âges et celle du rachat (issues B1 et B2 à proposer, M914, M920) ; la marge par sexe avant la combinaison ; une nature « après marge » de `coherence_regularite` ; la fermeture d'une table de comparaison de génération ; la mention best estimate de la zone fermée (point G) ; l'export (#437) ; les rentes différées (#132).

## Points à trancher par le mainteneur à l'acceptation

- **A.** Acceptation de l'ADR, après l'examen de fond d'`actuary-approfondi` (point 17 et questions ci-dessous).
- **B.** Septième élément `marge` de `x$table` (points 3.4 et 3.5), qui change la structure des douze références à table : (a) **oui** (recommandé) ; (b) non, marque dans `etapes$marge` seulement.
- **C.** Lieu de `qx_avant` (M916 ; point 3.8) : (a) **dans `etapes$marge$resultat`**, `valeurs` gardant ses sept colonnes (recommandé) ; (b) colonne de `x$table$valeurs`.
- **D.** `VERSION_FICHE` reste 7 (point 12.1) : (a) **oui** (recommandé) ; (b) 8.
- **E.** Deux gouvernants requis ajoutés à deux étapes fusionnées (point 12.2) : (a) **oui**, les plans de B58 qui portent ces étapes déclarent `aucune` (recommandé) ; (b) autre forme, à instruire.
- **F.** Confirmation de **M920** (transition vers `deces` seule), de **M921** (amendement d'E2.16, versé avec le présent ADR) et de **M922** (versement des extraits européens, avant l'étape (1)).
- **G.** Mention best estimate de la zone fermée (point 6.4 (ii)) : (a) **non rétablie en B59**, issue à proposer (recommandé) ; (b) abandon consigné ; (c) dans B59, périmètre étendu.
- **H.** Variante « certificateur » de l'avertissement (point 6.4 (i)) : (a) **non retenue** (recommandé) ; (b) retenue, texte à viser par `regulatory`.

## Questions à `actuary-approfondi` (examen de fond, avant l'acceptation)

1. Sous des facteurs différents par table, l'ordre entre segments (Lignes directrices, chap. 4, II.3) peut changer après marge, alors que `coherence_regularite` lit la table avant marge : la mention fixe du point 10.3 suffit-elle en B59 ?
2. L'état `arrondie_un` (point 3.2) : nom, et place dans les dénombrements d'âges portés à 1.
3. `zone_fermee` décrit la fermeture de la table avant marge (point 3.6) : faut-il restituer l_ω/l_{x_r} après marge, et où ?
4. « Survie jusqu'au premier âge plafonné » : depuis quel âge ?
5. `intensite_analytique` `NULL` pour une table de facteur 1 sous une marge non neutre (point 17 (v)).
6. Effet de structure mesuré avant marge (point 7.4) ; âges que la structure déclarée doit couvrir ; pondération du rapport global.
7. Sous la lecture `fermee` : fenêtres, état de l'ordre à l'âge de fin (q = 1 écrit, sans marque R1), vocabulaire d'état par âge.
8. Définition des écarts et des rapports de l'effet (q avant nul, facteur avant nul).
9. Plan des références nouvelles (point 13.3) et classes de tolérance.

Issues : #530, #529, #485 ; #531 (hors B59, M912) ; #437 (lecteur à venir de `x$table`) ; #524 (constat F1). Décisions M903 à M922. ADR 0002, 0004, 0005, 0007, 0009, 0011, 0012, 0015, 0016, 0017, 0020, 0022, 0023. Branche `claude/marge` (B59), PR #537.
