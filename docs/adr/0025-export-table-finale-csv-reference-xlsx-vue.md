---
status: proposed
date: 2026-12-16
---

# Export de la table finale (E3.5) : `ecrire_table_finale(x)`, module `rapport`, octets d'un fichier CSV unique — en-tête de métadonnées en lignes `#` (mentions, champs de la fiche et éléments de `x$table` hors `valeurs`, dans la grammaire 1), corps `x$table$valeurs` en format long (RFC 4180, `%.17g` par l'écrivain unique, `NA` en champ vide) ; le CSV fait foi, l'xlsx en est une vue transcrite hors du package ; lecteur de référence `utils::read.csv()` paramétré ; aucun module, aucune arête, aucune dépendance, aucun champ de fiche nouveau, `VERSION_FICHE` reste 8

*Proposé par `architect-approfondi` le 16/12/2026, à l'étape (0″) de `claude/export-table-finale` (B63, PR brouillon #567, tête `5cc1ab8`), sur Fable (consultation 1/3 de la branche ; `docs/agents/routage.md`, § 4.1, point 3, rédaction d'un ADR d'architecture ; D3 (a), M1005). Numéros de ligne relevés à `5cc1ab8` ; le nom de l'objet fait foi (M77, (b)). Les noms de fonctions, de constantes, de clés de mention et de motifs marqués « indicatif » sont fixés par `coder` ; les textes nouveaux sont visés par `actuary`, et par `regulatory` pour ceux qui citent un texte.*

*Sources : plan de B63 (`docs/feuille-de-route.md`, § 1.66, étape (0″)) ; issue #437 (corps du 01/12/2026, aucun commentaire, lue par `gh api repos/…/issues/437` et `…/issues/437/comments` le 16/12/2026) ; décisions du mainteneur M93, M653, M681, M1003 à M1006 ; spécification de l'étape (0′) d'`actuary-approfondi` du 16/12/2026 (rapport rendu à la session, recopié par elle hors dépôt avec ses scripts `m1.R` à `m8.R` ; citée ci-dessous « la spécification », § 0 à 4, mentions M1 à M10, textes N1 à N6, questions Q1 à Q11). Le fond — quels champs, quelles mentions, quels textes — est repris de la spécification sans être rejugé ; le présent ADR fixe la forme, et nomme chaque point où elle s'écarte de la spécification (point 13).*

*Mesures : package installé depuis une copie `git archive 5cc1ab8` dans une bibliothèque hors dépôt, R 4.3.3, `LC_ALL=C` et `LC_ALL=C.UTF-8` ; onze constructions de référence à table finale (R15, R18 à R27, objets de la spécification, `m1.R`) ; scripts `a1.R` à `a4.R`, `a7.R` à `a10.R`, `a5.py` et `a6.py`, hors dépôt (bloc-notes de la session, dossier `architect_adr_export/`) ; prototype d'écriture hors dépôt, qui n'est pas l'implémentation. `Rscript tests/controles/graphe_modules.R` et `Rscript tests/controles/table_unique_construite.R` lancés sur l'arbre. Aucune batterie n'a été lancée. Rien n'est vérifié sous Excel ni sous Windows : chaque affirmation qui les concerne est marquée « non vérifié ».*

***Statut : proposé (16/12/2026).*** *Proposé pour examen de fond par `actuary-approfondi`, puis acceptation par le mainteneur **avant l'étape (4)** de B63 (§ 1.66 ; M1005). Les points que le mainteneur tranche à l'acceptation sont repris en fin d'ADR ; deux d'entre eux ne sont pas tranchés ici, à dessein : le lieu de l'écriture xlsx (M1006 ; point 9) et la reprise par l'export des mentions qui citent un texte qui fait foi (point 7.5), qui demande d'abord une lecture de `regulatory-approfondi`.*

## Contexte

### Ce que les décisions antérieures fixent

1. **E3.5** : chaque construction produit « la ou les tables (CSV et xlsx, avec en-tête de métadonnées) », le rapport figé et la fiche de construction. L'ADR 0005, point 7, dit de l'en-tête qu'il est un « résumé de la fiche ».
2. **Frontière des fichiers.** ADR 0002, point 7 : `openxlsx` est admis dans l'application, jamais dans `tablexp` ; le CSV passe par R de base. ADR 0004, point 3 : le moteur ne reçoit ni n'écrit de fichier. ADR 0011, point 8.1, étendu au rapport figé par l'ADR 0012, point 2.1 : un livrable texte est rendu en **octets** par le package (UTF-8, LF, LF final, aucun CR, aucune marque d'ordre des octets), le fichier étant écrit par l'appelant.
3. **Écrivain unique.** ADR 0011, point 3.1 ; ADR 0012, point 2.3 : toute valeur écrite passe par `ecrire_valeurs(x, "texte")` (doubles en `%.17g` correctement arrondi, calculé par `tablexp` sans la bibliothèque C, jetons `NA`, `NaN`, `Inf`, `-Inf`) ; `format()`, `formatC()`, `prettyNum()`, `as.character()` et `paste()` sont interdits sur un double.
4. **Aucun calcul dans un rendu** (ADR 0012, point 2.2), contrôle d'intégrité avant le rendu (point 2.5), document sans date et déterministe (point 2.4).
5. **Second rendu.** ADR 0012, point 1.4, et ADR 0011, annotation du 24/10/2026, (b) : le rendu du rapport figé vit dans `R/rapport.R` ; un module `rendu` « sera décidé par annotation de l'ADR 0012 quand un second rendu existera (tables CSV et xlsx à en-tête, M93 ; rapport figé du suivi, Q26) », la longueur du fichier n'étant pas un motif à elle seule. L'export est ce second rendu : la question est à trancher ici (point 2.4).
6. **Table finale.** ADR 0020, points 3.1 à 3.6 : `x$table` est une liste nue, autoporteuse, lue par les noms (`axes`, `cles`), `valeurs` en format long ; le format large est écarté (point 3.7, (c)). ADR 0022, point 4.5 : sous une table unique construite par l'outil, `zone_fermee` porte une colonne `sexe` hors de `cles`. ADR 0024, points 3.4 à 3.8 : septième élément `marge` ; `x$table` est la table après marge ; « Export (#437) : il lit `x$table`, donc la table après marge » (« Conséquences »). ADR 0020, point 16.11, et M653 : contenu minimal de l'export.
7. **Champs de validité et d'usage.** E3.8 et ADR 0023, point 4.1 : `fiche$validite_usage` les restitue, « non déclaré » compris ; E3.8 dit du rapport figé qu'il porte la mention de l'article L111-7 « et aucune autre ».
8. **Règle A2** (ADR 0022, point 4.1 ; contrôle `tests/controles/table_unique_construite.R`) : un texte restitué qui désigne la table rendue la nomme « table unique construite par l'outil » ; une exception est une ligne de `tests/controles/table_unique_admises.csv`, rattachée au **nom de premier niveau** qui contient la chaîne.
9. **Décisions du mainteneur du 16/12/2026.** M1005 : la forme de l'export fait l'objet du présent ADR. M1006 : le lieu de l'écriture xlsx est pesé ici et **tranché par le mainteneur à l'acceptation**.

### Ce que le code fait aujourd'hui (*vérifié* à `5cc1ab8`)

- Aucun code n'écrit la table : `NAMESPACE` compte quinze `export()`, dont `ecrire_plan`, `ecrire_fiche`, `ecrire_rapport` ; `grep -n openxlsx` hors `docs/` ne rend que la liste `tests/controles/packages_hors_moteur.csv` (ligne `application,openxlsx,facultatif`), le hook d'installation, `README.md`, `CLAUDE.md` et la documentation.
- `app/` n'existe pas ; aucune couche de lecture ou d'écriture de fichiers n'existe hors du package ; `openxlsx` n'est installé par aucun job de `.github/workflows/ci.yml` (§ 1.66).
- `R/rapport.R` compte 3 849 lignes (1 126 à la rédaction de l'ADR 0012) ; `R/validation.R` 6 067, `R/fermeture.R` 4 701, `R/donnees.R` 4 562.
- `ecrire_rapport()` (`R/rapport.R:3834`) appelle `controler_rapport()` (`:3136`), dont tous les messages commencent par « Rapport figé : », puis choisit le jeu de mentions par `selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x))` (`R/brut.R:268`, `R/rapport.R:2187` et `:3263`).
- `corps_table_finale()` (`:3751`) décide **à la fois** quelles mentions porte une table finale (table non fermée, zone fermée ligne par ligne et sa variante par sexe, phrase neutre, mention best estimate par le drapeau de la fiche, table après marge) et leur balisage HTML (`paragraphe()`, `:3400`). La mention de zone fermée est composée de fragments (`zone_1`, `zone_2`…) autour de valeurs lues.
- La grammaire 1 a un écrivain, `texte_objet()` (`:1590`), et un lecteur strict sans évaluation, `lire_texte()` (`:1779`), tous deux internes ; ils servent la fiche et le plan.
- Les octets du rapport figé ne sont pas des références de non-régression : `tests/reference/` ne porte que R1 à R27 en `.tsv` ; le rapport est contrôlé par ses propriétés (`tests/test_reproductibilite.R`, `tests/unitaires/test_rapport.R`).

### Mesures

| Mesure | Résultat | Script |
|---|---|---|
| Corps d'un prototype (RFC 4180, LF, doubles par `ecrire_valeurs()`), relu par `utils::read.csv()` paramétré (point 8.1) | 11 objets, 74 colonnes : 0 non `identical()` ; `data.frame` entier `identical()` à `x$table$valeurs`, attributs compris (R25) ; 24 `Inf` relus sur 24 ; même résultat sous `LC_ALL=C` et `C.UTF-8` | `a2.R` |
| Lignes `#` en tête et `comment.char = "#"` | mêmes lectures qu'avec `skip` ; une ligne `#` à guillemet impair est sans effet ; un `#` dans un champ entre guillemets est conservé | `a2.R`, `a3.R` |
| `NA` et chaînes | sous `na.strings = ""`, le champ vide **et** `""` sont relus `NA`, `"NA"` est relu chaîne ; sous `na.strings = "NA"`, `"NA"` est relu `NA` | `a2.R` |
| Sans `colClasses` | une colonne `"F"` seule est relue `logical` `FALSE` ; une colonne toute vide, `logical` | `a2.R` |
| Marque d'ordre des octets | la première ligne `#` n'est plus reconnue : lue comme donnée sous `C`, 0 colonne sous `C.UTF-8` | `a2.R` |
| Caractères dans un champ entre guillemets | `"` doublé, virgule, point-virgule, apostrophe, tabulation, LF, espaces de bord : relus à l'identique ; **CR : non relu à l'identique** | `a3.R` |
| Chaîne non ASCII sous `LC_ALL=C` | `utils::read.csv()` relit `é «` en `<c3><a9> <c2><ab>` (17 octets ASCII) ; `identical()` sous `C.UTF-8` | `a8.R`, `a9.R` |
| Lecteur indépendant, Python 3.13 (`csv` et `float()` de la bibliothèque standard) | 3 718 doubles relus, 0 écart de bits, 24 `Inf` | `a5.py` |
| pandas 3.0.5 | lecture par défaut : 3 333 écarts de bits sur 3 718 ; `float_precision="round_trip"` : 0 ; `"NA"` lu manquant par défaut | `a6.py` |
| En-tête en grammaire 1, chaque ligne préfixée de `# `, préfixe retiré puis relu par `lire_texte()` | 11 objets sur 11 `identical()`, sous les deux locales ; 110 à 236 lignes, 9,5 à 21,2 ko (fiche sans trois champs, éléments de `x$table` hors `valeurs`) | `a10.R` |
| Tailles | fiche écrite : 123 à 214 lignes, 16,0 à 23,5 ko ; sans `hypotheses_brut`, `hypotheses_recette`, `generateur` : 93 à 184 lignes, 6,6 à 14,0 ko ; `x$table` hors `valeurs` : 14 à 49 lignes ; `valeurs` : 71 à 217 lignes, 6 ou 7 colonnes | `a1.R` |
| Voie de la table unique | R22 : `fiche/plan/etapes/table_unique/voie` et `etapes/table_unique/parametres/voie` valent `population_regroupee` ; R21 : `combinaison_lx` dans le plan, `combinaison` dans les paramètres de l'étape | `a1.R` |
| `fiche$avertissements` et `x$avertissements` | `identical()` sur les 11 objets | `a1.R` |
| Chaînes de `x$table` | aucune chaîne vide, aucune chaîne `"NA"`, aucun caractère de contrôle ; `transition`, `etat`, `etat_construite` en ASCII | `a1.R`, `a10.R` |
| Coût du contrôle d'intégrité | `controler_rapport()` sur R25 : 0,26 à 0,28 s ; `ecrire_rapport()` : 0,46 à 0,50 s, 892 677 octets | `a4.R` |
| `openxlsx` 4.2.5.2, cellules numériques | 22 colonnes sur 22 non `identical()` à la relecture (15 chiffres écrits) ; tous les `Inf` relus `NA` | `m8.R` de la spécification, rejoué |
| R de base et conteneur xlsx | `utils::zip()` appelle un programme externe (`/usr/bin/zip` ici) ; pas de CRC-32 en R de base | commande citée au point 9.4 |
| Graphe et règle A2 | `graphe_modules.R` : « OK » ; `table_unique_construite.R` : « 11 fichier(s) lu(s) ; 6 occurrence(s) relevée(s), dont 6 couverte(s) » | sur l'arbre |

### Ce qui rend la décision nécessaire maintenant

L'export est le dernier livrable d'E3.5 sans code. Son contenu minimal (M653) précède la table unique, les champs de validité et d'usage et la marge ; la spécification l'a remis à jour. Reste la forme, qui touche trois frontières déjà arrêtées — le package ne lit ni n'écrit de fichier, `openxlsx` reste hors de `tablexp`, un seul écrivain des valeurs — et une interface publique nouvelle, lue par des tiers sans `tablexp` : un certificateur, un outil de tarification, un tableur.

## Décision

Proposée par `architect-approfondi` le 16/12/2026. Chaque point donne la question de la spécification qu'il traite (Q1 à Q11), les options et la recommandation ; les options écartées sont motivées dans la section du même nom. « Proposé » : à confirmer à l'acceptation ; « à trancher » : non décidé ici.

### 1. Périmètre de lecture (Q1) : `x$table` et `x$fiche`, rien sous `etapes`

1.1. **L'export lit `x$table` et `x$fiche`, et rien d'autre** (proposé). Il ne lit ni `etapes`, ni `execution`, ni `x$avertissements` (`identical()` à `fiche$avertissements`, mesuré). C'est le principe autoporteur de l'ADR 0020, point 3.6, et de l'ADR 0024, point 3.5 : qui ne lit que `x$table` sait ce qui est fermé et ce qui porte une marge.

1.2. **Trois faits viennent de `fiche/plan`** (spécification, § 3), qui est dans le périmètre : l'étape productrice, la voie de la table unique, les paramètres de la procédure de type Coale-Kisker. La mention de la voie B se choisit donc par `fiche/plan/etapes/table_unique/voie`, valeur **du plan** (`population_regroupee`), et non par `etapes/table_unique/parametres/voie`, que lit le rapport figé (ADR 0022, point 8.2) : les deux valeurs diffèrent sous la voie A (`combinaison_lx` et `combinaison`, mesuré). Un test établit que les deux sélecteurs s'accordent sur chaque construction de référence (point 14).

1.3. **Aucun calcul** (ADR 0012, point 2.2, étendu). Chaque valeur est lue dans l'objet et écrite par l'écrivain unique, dans l'ordre de l'objet ; ni somme, ni tri, ni arrondi, ni pivot. Une valeur que l'objet ne porte pas n'est pas recalculée : c'est une issue sur l'objet (#437, point 3). `qx` avant marge et l_ω/l_{x_r} après marge restent hors de l'export, par décision (ADR 0024, C (a) et point 3.9, (h)).

### 2. Fonction, module, signature (Q2)

2.1. **`ecrire_table_finale(x)`** (nom proposé ; point C), exportée, un seul argument : l'objet de classe `construction`. Elle rend un vecteur `raw` : les octets d'**un** fichier CSV. L'appelant écrit le fichier (`writeBin(ecrire_table_finale(x), "table.csv")`). Le préfixe `ecrire_` suit `ecrire_plan()`, `ecrire_fiche()` et `ecrire_rapport()` : produire les octets d'un livrable texte, jamais ouvrir un fichier. Un appel, un fichier, toutes les tables de la construction (point 4).

2.2. **Aucune option** : ni séparateur, ni arrondi, ni choix de colonnes, ni format. Une variante serait une seconde définition de la même table (ADR 0012, point 2.1). La vue arrondie relève de Q36 et de l'xlsx (point 9).

2.3. **Module `rapport`, fichier `R/rapport.R`**, section délimitée « Export de la table finale », après la section « Rapport figé ». Les quatre raisons de l'ADR 0012, point 1.1, valent mot pour mot : un certificateur qui n'a que le package installé doit pouvoir produire l'export de son rejeu ; l'écrivain unique, `empreinte_resultat()` et les constantes de mention sont internes ; les textes de l'export sont du texte du moteur, soumis à la concordance et au contrôle de la règle A2, qui ne lit pas `app/` ; le contrôle d'intégrité est un contrôle à sens métier.

2.4. **Pas de module `rendu`** (proposé ; point D ; tranche la question laissée ouverte par l'ADR 0012, point 1.4). Le second rendu existe désormais, mais la scission n'approfondit rien :
- *ce qui est partagé entre les deux rendus* — le contrôle d'intégrité, le choix du jeu de mentions par l'état de départ, la lecture sans dispatch, l'écrivain — vit déjà dans `rapport` ; un module `rendu` n'aurait pas d'interface plus étroite que les deux fonctions exportées d'aujourd'hui ;
- *test de suppression* : supprimer le module `rendu` ne ferait réapparaître aucune complexité chez ses appelants ; il déplacerait environ 1 800 lignes sans changer une interface ;
- *coût* : tableau 2.1 de l'ADR 0007, `ORDRE_MODULES` de `tests/controles/graphe_modules.R` (`:47`), « dix modules » de `CLAUDE.md`, d'E4.1 et de la documentation, trois lignes de `table_unique_admises.csv` rattachées à `rapport.R`, et un déplacement massif dans une branche qui porte déjà quatre issues ;
- *le gain réel d'une scission* serait une règle de sens — la sérialisation et les empreintes n'appellent pas le rendu — que rien ne viole aujourd'hui.
La condition de réouverture est reformulée : **un rendu qui ne partage pas le contrôle d'intégrité et les mentions de `rapport`** (rapport figé du suivi d'expérience, Q26, construit sur un autre objet), ou un rendu xlsx dans le package (point 9.4). La longueur de `R/rapport.R` n'est toujours pas un motif : trois modules sont plus longs.

2.5. **Approfondissement retenu : une seule fonction décide des mentions d'une table finale** (proposé). Les mentions de la section `table_finale` du rapport figé sont extraites de `corps_table_finale()` dans une fonction interne (indicatif `mentions_table_finale(x, m)`) qui rend des **textes nus**, nommés par leur clé ; `corps_table_finale()` les balise par `paragraphe()`, l'export les écrit en lignes d'en-tête. Problème réglé : sans elle, ajouter une mention à la table finale (une table prospective, un nouvel usage déclaré) demande deux modifications, dans deux rendus, que rien ne lie. Effet sur les résultats : **aucun** ; les octets du rapport figé de chaque construction de référence sont identiques avant et après, hors la valeur de l'empreinte du code que le rapport cite (`lecture_7`) — critère d'acceptation, mesuré par `coder` (point 14, T9).

### 3. Contrôle d'intégrité avant l'écriture (Q3)

3.1. **Les contrôles de `controler_rapport()`, les mêmes, dans le même ordre** (proposé) : classe `construction`, `version_fiche` égale à `VERSION_FICHE`, empreinte du résultat recalculée égale à `fiche/empreintes/resultat` (`objet_modifie`), aucun élément hors des sections, forme canonique des sous-arbres hors empreinte, lignes conservées, état de départ de la transition. Règle simple à énoncer et à tester : **un objet est exportable si et seulement si son rapport figé peut être écrit et s'il porte une table finale**. Coût mesuré : 0,26 à 0,28 s sur R25.

3.2. **Messages.** Les messages de `controler_rapport()` commencent par « Rapport figé : ». La fonction de contrôle est partagée et reçoit le nom du livrable (forme indicative ; `coder`) : les messages d'`ecrire_rapport()` restent identiques à l'octet, ceux de l'export nomment l'export. Aucune copie des contrôles.

3.3. **Table finale absente : refus nommé** (proposé ; motif indicatif `export_table_absente`, module `rapport`). `x$table` vaut `NULL` quand le plan ne contient aucune étape productrice (ADR 0020, point 1) : il n'y a rien à exporter, et un fichier d'export sans table se confondrait avec un export. Le message renvoie au rapport figé, qui restitue la construction.

3.4. **Mention d'intégrité** : texte N3 de la spécification (l'empreinte a été recalculée sur l'objet, elle porte sur l'objet entier, elle n'est un témoin d'identité que sur la même machine, elle ne peut pas être recalculée à partir du seul export). Cette dernière limite est l'objet du point 11.

### 4. Un seul fichier (Q4)

4.1. **Un fichier CSV par construction, autoporteur** (proposé ; point E) : l'en-tête (point 5), puis le corps (point 6). Le corps est `x$table$valeurs` **en entier, en format long, sans pivot** (ADR 0020, point 3.7, (c)) ; les éléments de `x$table` autres que `valeurs` sont dans l'en-tête.

4.2. **Raison.** L'ADR 0024, point 3.9, (a), nomme le défaut à rendre impossible : « une table exportée ou affichée sans rien qui dise qu'elle porte une marge, sous un usage best estimate ». Un fichier de valeurs séparé de ses annexes le rend possible dès que les fichiers circulent l'un sans l'autre. Ici, le fichier qui porte les q_x porte aussi leurs états, les statuts des sorties, la zone fermée, la marge, les mentions et l'identité de la construction.

4.3. **Plusieurs tables** (« la ou les tables », E3.5 ; Q10) : toutes dans le même corps, une ligne par (table, âge), identifiées par les colonnes que nomme `table/cles`. Un lecteur lit les colonnes par leur nom, les clés par `cles`, les dimensions par `axes` (ADR 0020, point 3.2) ; l'ajout d'une transition ou d'un axe de durée ne change pas la forme du fichier.

### 5. En-tête de métadonnées (Q5)

5.1. **Lignes de tête commençant par `# `**, avant la ligne des noms de colonnes. Aucune ligne du corps ne commence par `#` : la première colonne, `transition`, est une chaîne, toujours entre guillemets (point 6.4). L'en-tête est donc exactement la suite des lignes de tête qui commencent par `#` ; `comment.char = "#"` le saute, mesuré, y compris quand une ligne d'en-tête porte un guillemet impair.

5.2. **Première ligne : `# tablexp export 1`** (constante indicative `PREMIERE_LIGNE_EXPORT`), version de la forme de l'export, sur le modèle de `tablexp plan 1` et `tablexp fiche 1`. Elle change quand la grammaire, les conventions du corps ou la règle des colonnes changent ; ni un texte de mention retouché, ni un champ de fiche de plus (lu par son nom) ne la changent.

5.3. **Deux sortes de lignes, distinguées sans ambiguïté par la tabulation** :
- **lignes de texte**, `# <clé> : <texte>`, sans tabulation : mentions (point 7), conventions de lecture, et une ligne qui nomme les colonnes du corps, leur **type canonique** dans le vocabulaire de l'écrivain (`double`, `integer`, `logical`, `character`, `Date`, `factor`) et le nombre de lignes, d'où le lecteur de référence tire ses types (point 8.1) ;
- **lignes de la grammaire 1**, `# chemin<TAB>type<TAB>longueur<TAB>valeurs`, rendues par `texte_objet()`, le même écrivain que la fiche, chacune préfixée de `# `.

5.4. **Objet écrit dans la grammaire 1** : une liste à deux éléments, sous les chemins de l'objet résultat —
- `fiche` : les champs de la fiche **retenus pour l'export**, dans l'ordre d'`ORDRE_CHAMPS_FICHE` (`R/rapport.R:1418`) ;
- `table` : **tous** les éléments de `x$table` autres que `valeurs`, lus par `names(x$table)`, dans l'ordre de l'objet — aujourd'hui `axes`, `cles`, `sorties`, `intensite_analytique`, `zone_fermee`, `marge`. Un élément `NULL` s'écrit `chemin<TAB>NULL<TAB>0` : il est dit, non omis (spécification, § 1.B). Un huitième élément de `x$table` entrerait dans l'export sans retouche.

5.5. **Pourquoi la grammaire 1.** Elle écrit `NULL`, les types, les `data.frame` et les chaînes sans règle nouvelle ; les valeurs de l'en-tête sont, caractère pour caractère, celles de la fiche écrite et du rapport figé, qui citent les mêmes chemins : un tiers rapproche les trois livrables sans conversion (ADR 0012, point 2.3). Elle a déjà un lecteur strict, ce qui donne un critère d'aller-retour de l'en-tête sans code nouveau (point 8.3 ; mesuré, 11 objets sur 11). Un tiers sans `tablexp` lit une ligne en la coupant sur les tabulations.

5.6. **Champs de la fiche : une partition, contrôlée par un test** (proposé ; point F). Deux constantes de `R/rapport.R` (indicatives `CHAMPS_FICHE_EXPORT` et `CHAMPS_FICHE_HORS_EXPORT`) partagent `ORDRE_CHAMPS_FICHE` ; un test échoue si un champ possible de la fiche n'est dans aucune des deux, ou dans les deux (précédent : `BLOCS_LECTURE_FICHE`, `:1545`). Un champ ajouté à la fiche ne peut donc ni entrer dans l'export ni en rester dehors par oubli. **Le contenu de la partition est celui de la spécification, § 1.C** : onze champs obligatoires, douze recommandés, trois renvoyés à la fiche (`hypotheses_brut`, `hypotheses_recette`, `generateur`). Deux champs sur vingt-huit n'y sont pas classés, `roles` et `avertissement_unite` : `actuary-approfondi` les classe à l'examen de fond. Un champ retenu est écrit **en entier** : `fiche/empreintes` porte tous ses éléments, lus par leur nom.

5.7. **Version de la fiche et empreinte du résultat** (critère de #437) : `fiche/version_fiche` et `fiche/empreintes/resultat` sont des lignes de l'en-tête, avec le statut des empreintes (mentions M9 de la spécification) et l'empreinte du code qui écrit l'export (texte N4, sur le modèle de `lecture_7`).

5.8. **Taille.** L'en-tête compte de l'ordre de 110 à 240 lignes, autant que le corps (71 à 217 lignes sur les onze objets). C'est le prix d'un fichier autoporteur ; la spécification demande le plan entier, « seule voie portable d'identifier la construction ».

### 6. Corps : CSV (Q6, Q7, Q8)

6.1. **Forme** : une ligne de noms de colonnes, puis une ligne par ligne de `x$table$valeurs`, dans l'ordre de l'objet ; séparateur **virgule** ; séparateur décimal **point** ; champs selon la RFC 4180 (un guillemet dans une chaîne se double). **Deux écarts à la RFC 4180, nommés** : la fin de ligne est LF seul (convention des livrables en octets, ADR 0011, point 8.1 ; la RFC écrit CRLF) ; les lignes `#` de l'en-tête sont une extension.

6.2. **Doubles** (Q6) : `%.17g` par `ecrire_valeurs(·, "texte")` et `octets_17g()` (`R/rapport.R:583`, `:536`), **sans arrondi**, sans guillemets ; `Inf`, `-Inf` et `NaN` par leur jeton. `0,95` s'écrit `0.94999999999999996`. Le contrôle statique du rapport figé (aucun `format`, `formatC`, `prettyNum`, `as.character`, `paste` sur un double) s'étend à la section de l'export.

6.3. **Pas de variante à point-virgule et virgule décimale** (Q7). Elle demanderait un second écrivain des doubles, contre l'ADR 0011, point 3.1, et une seconde définition du fichier. L'utilisateur d'un tableur réglé en français est servi par l'xlsx (point 9) ; l'ouverture directe du CSV par un tel tableur est *non vérifiée* et n'est pas un critère.

6.4. **Chaînes** (Q8) : toujours entre guillemets droits, noms de colonnes compris ; guillemet doublé ; aucune barre oblique d'échappement. La convention de la grammaire 1 (`\"`) n'est pas lue par `utils::read.csv()` (spécification, Q8) ; celle de la RFC l'est (mesuré). Avant l'écriture, les contrôles d'`octets_chaines()` s'appliquent (UTF-8 valide, codage déterminé), avec leurs motifs. L'en-tête et le corps suivent donc deux conventions de chaînes, chacune rappelée par une ligne de conventions : la grammaire 1 dans les lignes `#`, la RFC 4180 dans le corps.

6.5. **`NA` : champ vide, pour tous les types** (proposé ; point G). Raisons : c'est la convention des lecteurs de CSV et celle d'une cellule vide ; `etat_construite` est `NA` à chaque âge hors de la plage de la table construite, et à tous les âges sous la voie A (111 sur 111 pour R21) ; surtout, la chaîne `"NA"` — modalité plausible d'une clé de segmentation — reste une chaîne à la relecture (mesuré sous `na.strings = ""`), alors que sous le jeton `NA` le lecteur de référence la confond avec la valeur manquante (mesuré). L'en-tête, lui, garde le jeton `NA` de la grammaire 1.

6.6. **Deux refus nommés, plutôt qu'une ambiguïté** (proposé ; module `rapport`, motifs indicatifs) : `export_chaine_vide`, pour une chaîne vide dans une colonne du corps (relue `NA`, mesuré) ; `export_caractere_de_controle`, pour un LF ou un CR dans une chaîne du corps (un CR n'est pas relu à l'identique, mesuré ; un LF romprait « une ligne, un enregistrement », sur lequel repose le point 5.1). Aucune des onze constructions de référence n'y est exposée (mesuré : 0 chaîne vide, 0 caractère de contrôle) ; seules les modalités des clés de segmentation, qui viennent des données, pourraient l'être. Une recette ne devine jamais, elle refuse : l'export ne réécrit pas une modalité pour la faire tenir dans un CSV.

6.7. **Autres types** : `integer` en `%d` ; `logical` en `TRUE` / `FALSE` ; `Date` en ISO 8601 ; `factor` par ses libellés, entre guillemets, son type dit `factor` dans la ligne des colonnes. Tous par l'écrivain unique.

### 7. Mentions et règle A2

7.1. **Reprise par référence à la constante, jamais par copie** (règle fixée). Une mention que l'export partage avec le rapport figé ou avec la fiche est **lue dans la constante qui la porte déjà** — l'élément du jeu `selon_etat_de(MENTIONS_RAPPORT_PAR_ETAT_DE, etat_de_rapport(x))`, `CONVENTIONS_TEXTE`, les statuts d'empreinte — et jamais recopiée dans un autre littéral. Trois raisons : un texte visé ne se retouche qu'à un endroit ; les mentions dépendent de l'état de départ de la transition (#479), et l'export d'une table d'une transition de contrat doit recevoir le même jeu que son rapport ; les exceptions de la règle A2 sont rattachées au nom de premier niveau `MENTIONS_RAPPORT_PAR_ETAT_DE`, si bien qu'une copie dans une autre constante ferait échouer le contrôle (spécification, § 2). Une mention **composée** (zone fermée, ligne par ligne) n'est pas recomposée par un second code : elle vient de la fonction du point 2.5.

7.2. **Textes nouveaux** (N1 à N6 de la spécification, noms indicatifs) : dans `R/rapport.R` seulement — le contrôle de la règle A2 ne lit pas `app/` —, dans une constante propre à l'export (indicatif `MENTIONS_EXPORT`), construite par `jeux_par_etat_de()` si un texte parle du décès. Un texte qui désigne la table rendue écrit « table unique construite par l'outil » (N5). Une exception nouvelle à `table_unique_admises.csv` ne s'ajoute qu'avec la lecture de `regulatory-approfondi` sur le diff (§ 1.66, risque (v)). Tout caractère non ASCII d'un texte nouveau s'écrit en échappement (incident de `977a21a`).

7.3. **Sélection par lecture de l'objet, sans calcul** (ADR 0012, point 2.2 ; ADR 0022, point 8.2) : `table/zone_fermee` `NULL` ou non, colonne `sexe` hors de `table/cles`, `table/marge` `NULL` ou non, drapeaux de `fiche/validite_usage`, lignes de `fiche/avertissements`, `fiche/plan/etapes/table_unique/voie` (point 1.2). Les conditions sont celles de la spécification, § 2 (M1 à M10).

7.4. **Renvois au rapport figé.** La mention `table_apres_marge` renvoie à « la section Étape marge » : elle se lit avec le texte N1, qui dit que les sections citées sont celles du rapport figé de la même construction. Une retouche du texte relève du visa d'`actuary`.

7.5. **Mentions qui citent un texte qui fait foi : à trancher** (point B ; non décidé ici). Trois textes de la spécification citent un texte qui fait foi : M3, `zone_fermee_best_estimate` (règlement délégué (UE) 2015/35, art. 22 et 21) ; M6, le message de l'avertissement `marge_usage_best_estimate` (directive 2009/138/CE, art. 77) ; M7, `validite_usage_l111_7` (Code des assurances, art. L111-7 ; loi n° 2023-973). E3.8 dit du rapport figé qu'il porte la mention de l'article L111-7 « et aucune autre » : la phrase admet deux lectures quant à un autre livrable — elle borne les mentions du rapport sans rien dire de l'export, ou elle réserve la mention au rapport. **La question demande une lecture de `regulatory-approfondi`, puis la décision du mainteneur** ; le présent ADR ne la tranche pas. Ce que la forme garantit dans les deux cas :
- les **drapeaux** `fiche/validite_usage/mention_l111_7` et `mention_best_estimate_zone_fermee`, et `fiche/avertissements` en entier, sont des champs de la fiche recopiés (point 5.6), non des mentions ajoutées par l'export ; la lecture de `regulatory-approfondi` dit si recopier le message de l'avertissement, qui cite l'article 77, appelle une réserve ;
- la liste des mentions reprises est une constante : y ajouter ou en retirer M3 et M7 ne change ni la grammaire ni `tablexp export 1` ;
- **à défaut de décision avant l'étape (4)**, la lecture prudente s'applique : drapeaux et avertissements recopiés, textes de M3 et de M7 non repris, et une ligne de texte dit que les mentions que ces drapeaux commandent sont portées par le rapport figé de la même construction (texte à viser). Ajouter ensuite une mention est une évolution compatible.

### 8. Lecteur de référence et critère d'aller-retour

8.1. **Lecteur de référence du corps : `utils::read.csv()` de R de base, paramétré** (proposé ; point H) :

```r
utils::read.csv(fichier, comment.char = "#", quote = "\"", na.strings = "",
                colClasses = types, check.names = FALSE, encoding = "UTF-8",
                strip.white = FALSE)
```

`types` se déduit de la ligne des colonnes de l'en-tête (point 5.3) : `double` → `"numeric"`, `integer` → `"integer"`, `logical` → `"logical"`, `character` → `"character"`, `Date` → `"Date"`, `factor` → `"character"`. Sans `colClasses`, une colonne `"F"` seule est relue `logical` (mesuré) : les types ne sont pas facultatifs. Le fichier seul suffit : le test tire les types de l'en-tête, non de l'objet. Une ligne de conventions de l'en-tête énonce cette lecture.

8.2. **Pourquoi un lecteur standard, et aucun lecteur exporté par `tablexp` en v1.** Le fichier est fait pour être lu sans `tablexp`. Un lecteur du package prouverait que `tablexp` relit son propre dialecte, non qu'un outil standard relit la table. Un `lire_table_finale()` n'a pas de consommateur aujourd'hui (« un adapter, c'est un seam hypothétique ») ; il en aura un le jour où une table exportée redevient une entrée — conversion en objet `table_reference`, suivi d'expérience (ADR 0020, « Conséquences ») : c'est la condition de réouverture.

8.3. **Critère d'aller-retour, vérifiable par un test** (remplace et précise le critère de #437). Pour chaque construction de référence dont `x$table` n'est pas `NULL`, après `writeBin()` dans un fichier temporaire :
- **(AR1) corps, doubles** : `identical()` sur `qx` et sur `intensite`, jeton `Inf` compris (autant d'`Inf` relus que de `qx` égaux à 1), sous `LC_ALL=C` **et** sous `LC_ALL=C.UTF-8` ;
- **(AR2) corps, autres colonnes** : `identical()` colonne par colonne pour les types `integer`, `logical`, `Date` et `character` ; une colonne `factor` est relue en `character`, égale à ses libellés ; mêmes noms, même ordre, même nombre de lignes. Sans clé de type `factor`, le `data.frame` relu est `identical()` à `x$table$valeurs`, attributs compris (mesuré sur R25) ;
- **(AR3) en-tête** : les lignes de la grammaire 1, préfixe `# ` retiré, relues par `lire_texte()`, redonnent `identical()` l'objet du point 5.4, sous les deux locales (mesuré, 11 sur 11) ;
- **(AR4) octets** : identiques sous `LC_ALL=C` et `C.UTF-8`, sous `OutDec`, `scipen`, `digits` quelconques, pour deux rendus du même objet et pour deux constructions identiques hors `execution` ; aucun CR, aucune marque d'ordre des octets, LF final.

8.4. **Statut et limites, à écrire tels quels dans la documentation.** L'écriture d'un double est exacte (arrondi correct, #104). Sa **relecture au bit près est un constat de mesure sous glibc** (ADR 0011, point 3.2), non garanti ailleurs ; sous Windows, *non mesuré* pour `utils::read.csv()`. Les autres types sont exacts. **Limite du lecteur sous `LC_ALL=C`** : `utils::read.csv()` n'y relit pas une chaîne non ASCII (mesuré) ; (AR2) y vaut pour les chaînes ASCII — c'est le cas de `transition`, `etat`, `etat_construite` et des modalités `F` et `H` — et, pour une modalité non ASCII, sous une locale UTF-8 ; les **octets écrits** sont, eux, identiques sous les deux locales (AR4). **Lecteurs tiers** : constats de mesure, hors critère — la bibliothèque standard de Python relit les 3 718 doubles sans écart ; pandas 3.0.5 ne les relit au bit près qu'avec `float_precision="round_trip"`, et lit `"NA"` manquant par défaut. La documentation le dit ; l'outil ne garantit pas le lecteur d'un tiers.

### 9. xlsx (Q9) : lieu de l'écriture — **à trancher par le mainteneur (M1006 ; point A)**

9.1. **Ce qui est proposé quel que soit le lieu : le CSV fait foi, l'xlsx en est une vue.** Mesuré : `openxlsx` 4.2.5.2 écrit 15 chiffres significatifs, et aucune des 22 colonnes de `qx` et d'intensité n'est relue `identical()` ; tous les `Inf` sont relus `NA`. Des cellules texte en `%.17g` rendraient l'xlsx exact, mais inutilisable pour ce à quoi il sert — calculer dans un tableur, où un texte à point décimal n'est pas un nombre sous des réglages français (*non vérifié*). L'xlsx porte donc des **cellules numériques** ; il n'est pas une référence ; une ligne de sa feuille d'en-tête le dit et renvoie au CSV de la même construction (texte à viser).

9.2. **L'xlsx est une transcription des octets du CSV, jamais une seconde lecture de `x$table`.** La couche qui l'écrit reçoit `ecrire_table_finale(x)` et rien d'autre : elle ne choisit ni mention, ni champ, ni règle. Sinon elle devrait soit dupliquer le contrôle d'intégrité et la sélection des mentions, soit obtenir l'export de fonctions internes pour un seul appelant (argument de l'ADR 0012, point 1.1). Structure : feuille `entete`, une ligne par ligne d'en-tête, préfixe retiré, coupée sur les tabulations (chemin, type, longueur, valeurs : la « table de lignes » du rapport figé) ; feuille `valeurs`, le corps, nombres en cellules numériques, `Inf` en texte, `NA` en cellule vide. Des feuilles propres aux annexes (`sorties`, `zone_fermee`, `marge`) demanderaient un lecteur de la grammaire 1 hors du package : elles attendent le lecteur du point 8.2.

9.3. **Critère de l'xlsx**, à fixer par l'issue qui le porte : les nombres relus égalent ceux du CSV à 15 chiffres significatifs ; chaque `Inf` du CSV est une cellule de texte `Inf` ; l'ouverture sous Excel est vérifiée par le mainteneur, aucun agent ne pouvant la mesurer.

9.4. **Voies pesées.**

| Voie | Ce qu'elle demande | Pour | Contre |
|---|---|---|---|
| **(a) Branche de l'application** (rang 19), issue nouvelle ; B63 livre la part du package et la structure du point 9.2 | une issue, sur accord ; #437 se ferme sur la part du package (§ 1.66, risque (ii)) | conforme à l'ADR 0002, point 7 (« admis dans l'application ») ; le lieu de la couche mince de lecture et d'écriture se décide une fois, au plan de l'application ; aucun package hors `base` dans la CI | E3.5 reste satisfaite pour le CSV seul jusqu'au rang 19 ; d'ici là, l'utilisateur de R écrit l'xlsx lui-même à partir du CSV |
| **(b) Couche mince hors `tablexp` dès B63** | un premier fichier hors du package (`app/` n'existe pas), donc l'emplacement de la couche de fichiers décidé avant le plan de l'application ; `openxlsx` installé dans la CI (commit `repo:`, version consignée) ou une couche non testée en CI ; `app-review` déclenché | E3.5 satisfaite en entier dès B63 | une décision d'architecture de l'application prise pour un seul adapter ; B63 porte déjà quatre issues (risque (i)) ; premier package hors `base` dans la CI |
| **(c) Octets xlsx rendus par le package, sans dépendance** | un conteneur ZIP et les parties OOXML écrits à la main dans `tablexp` : `utils::zip()` appelle un programme externe (mesuré : `Sys.which("zip")` rend `/usr/bin/zip`), R de base n'a pas de CRC-32 (`exists("crc32")` : `FALSE`) | un certificateur qui n'a que le package obtient l'xlsx ; octets déterministes ; nombres écrits à 17 chiffres | de l'ordre de deux cents lignes sans rapport avec le métier dans le moteur ; la propriété qui compte — le fichier s'ouvre sous Excel sans réparation — n'est mesurable ni dans la CI ni par un agent ; relit l'ADR 0002, point 7, à la lettre contre son esprit |

**Recommandation : (a).** Le format de référence, celui du critère d'aller-retour et de la certification, est livré en B63 ; l'xlsx est une vue dont le seul écrivain éprouvé vit là où l'ADR 0002 l'a placé. La décision est au mainteneur.

### 10. Divers (Q10)

10.1. **Sans date, déterministe** : l'export ne lit rien dans `execution` et ne porte aucun horodatage (texte N2) ; deux constructions identiques hors `execution` donnent les mêmes octets ; un export se compare par son MD5.

10.2. **UTF-8 sans marque d'ordre des octets, LF** : avec la marque, la première ligne `#` n'est plus reconnue par le lecteur de référence (mesuré). L'affichage des accents à l'ouverture directe du CSV sous Excel sans la marque est *non vérifié* ; il ne touche que les textes — les nombres, les états et les codes sont en ASCII —, et l'utilisateur d'Excel est servi par l'xlsx.

10.3. **Nom du fichier** : affaire de l'appelant ; le présent ADR n'en fixe pas.

### 11. Empreinte de la table (Q11)

11.1. **L'export v1 ne porte aucune empreinte qui lui soit propre.** Un MD5 du corps calculé à l'écriture serait une quantité absente de l'objet (point 1.3) ; il identifierait le fichier, non la table de la construction.

11.2. **Constat.** `fiche/empreintes/resultat` couvre l'objet entier et ne se recalcule pas à partir de l'export (texte N3) : qui ne détient que le CSV ne peut pas établir que son corps est celui de la construction que l'en-tête identifie.

11.3. **Suite proposée : une issue sur l'objet, hors B63** (point I ; spécification, § 3) — une empreinte de `x$table` consignée dans `fiche/empreintes`. L'export la citerait **sans retouche**, `fiche/empreintes` étant recopié en entier par les noms (point 5.6). Elle change la fiche : `VERSION_FICHE` 8 → 9, fiche et rapport de R1 à R27, aucune table finale ni verdict. Le présent ADR ne la décide pas.

### 12. Graphe des modules (ADR 0007)

12.1. **Aucun module, aucune arête nouvelle.** `ecrire_table_finale()` vit dans `rapport`, dernier d'`ORDRE_MODULES` : elle appelle `rapport` (écrivain, `texte_objet()`, contrôle d'intégrité, constantes de mention), `brut` (`selon_etat_de()`) et `outils` (`refuser()`, `formuler()`, `texte_moteur()`, `lire_champ()`, `lire_chemin()`) — arêtes déjà employées par `ecrire_rapport()`. Les textes de `sorties` et les états se lisent dans `x$table`, non dans les constantes de `fermeture`. `ORDRE_MODULES`, `APPELS_AUTORISES` et le tableau 2.1 de l'ADR 0007 ne changent pas.

12.2. **Ce que l'export n'appelle pas** : ni `construire_table()` (interdit à un module, ADR 0007, point 2.1), ni une fonction d'étape, ni `table_finale()` (`R/fermeture.R:4575`), dont les seuls appels restent dans `construire_table()` (ADR 0024, point 3.3). `construire_table()` n'appelle pas l'export : l'objet ne porte pas ses livrables.

12.3. **Appels dynamiques** : aucun (point 2.3 de l'ADR 0007). L'en-tête n'est jamais évalué ; son lecteur, dans les tests, est `lire_texte()`.

12.4. **Export au `NAMESPACE`** : `export(ecrire_table_finale)`, motivé par ses appelants hors package (application, tests, tiers), cité dans `docs/latex/` par `docwriter` ou inscrit dans `tests/concordance_attente.csv` avec renvoi à #437 d'ici là (ADR 0007, point 3.4). Contrat partagé touché : un export nouveau et sa signature ; la signature de `construire_table()`, le format du plan et de la fiche et l'objet résultat sont inchangés.

### 13. Écarts à la spécification, soumis à l'examen de fond d'`actuary-approfondi`

- **`NA` en champ vide dans le corps** (point 6.5), et non le jeton `NA` de l'écrivain : la spécification relevait la confusion de `NA` et de `"NA"` (Q8) sans arrêter la règle.
- **Refus d'une chaîne vide, d'un LF et d'un CR dans le corps** (point 6.6) : ajout.
- **Annexes dans l'en-tête, en grammaire 1**, et non en quatre fichiers ni en feuilles (Q4, Q5).
- **Mention de la voie B choisie par `fiche/plan`** (point 1.2), sous un test de concordance avec le sélecteur du rapport.
- **M3, M6, M7** : non tranchés (point 7.5).
- **M10** : la ligne `doubles` de `CONVENTIONS_TEXTE` dit « à l'import, toute écriture décimale est admise », qui ne vaut que pour `lire_plan()` et `lire_fiche()` (spécification, § 2). Les conventions de l'en-tête reprennent par référence les lignes qui valent pour l'export, et reçoivent pour le corps un texte nouveau, à viser.
- **`roles` et `avertissement_unite`** : à classer (point 5.6).

### 14. Tests qui protègent la décision

Fichier nouveau sous `tests/unitaires/` (indicatif `test_export.R`), et un bloc de `tests/test_reproductibilite.R` sur les constructions de référence à table finale.

- **T1** aller-retour (AR1) à (AR4) du point 8.3, sous les deux locales, par sous-processus comme `tests/controles/locale_c.R`.
- **T2** construction fermée et non fermée (critère de #437) : `etat`, `etat_construite`, `qx`, `intensite` dans le corps ; `zone_fermee`, provenance de ω, l_ω/l_{x_r} et textes de `sorties` dans l'en-tête ; mention de table non fermée dans le second cas ; `NULL` écrit, non omis.
- **T3** voie A, voie B, marge sur `qx` (12 `Inf` pour R25, dont 10 hors de ω selon la spécification, § 0), marge sur l'intensité, marge neutre, Kannisto, Coale-Kisker : mentions attendues présentes, mentions inattendues absentes.
- **T4** intégrité : objet altéré d'un ulp → `objet_modifie` ; classe ; `version_fiche` ; `export_table_absente` ; messages d'`ecrire_rapport()` inchangés.
- **T5** partition des champs de la fiche (point 5.6) : complète et disjointe ; chaque élément de `x$table` hors `valeurs` présent dans l'en-tête.
- **T6** règle A2 du point 7.1 : chaque mention reprise est `identical()` à l'élément de sa constante, et figure, échappée, dans `ecrire_rapport(x)` du même objet ; `table_unique_construite.R` rend le même décompte qu'à la tête de la branche avant #437, ou un écart expliqué par une exception admise.
- **T7** sélecteurs de la voie B (point 1.2) concordants sur chaque référence.
- **T8** cas adverses du corps : guillemet, virgule, point-virgule, `#`, apostrophe, tabulation, espaces de bord, `"NA"`, modalité non ASCII (sous UTF-8) relus ; chaîne vide, LF, CR refusés ; clé `factor`, `Date`, `logical`.
- **T9** rapport figé inchangé par le point 2.5 : octets identiques avant et après pour chaque référence, hors la valeur de l'empreinte du code ; tableau avant / après au commit.
- **T10** contrôle statique : aucun `format`, `formatC`, `prettyNum`, `as.character`, `paste` sur un double dans la section de l'export.
- `graphe_modules.R`, `identite_batteries.R`, `locale_c.R` OK ; les trois batteries vertes ; concordance `--strict`.

Aucune référence d'octets de l'export n'est créée : l'export est une fonction de l'objet, lui-même protégé par R1 à R27, et le critère d'aller-retour en est l'oracle (précédent : le rapport figé). **L'étape (R) de B63 reste sans objet.**

### 15. Effet sur les résultats

**Aucun** sur l'objet résultat, la fiche, `VERSION_FICHE` (8), les références R1 à R27, une table finale ou un verdict. Changent : `EMPREINTE_CODE` (jeton, comparé par jeton) ; `NAMESPACE` (+1 `export()`) ; les octets du rapport figé par la seule valeur de l'empreinte du code (T9). Livrable nouveau. Visa : `actuary-approfondi` (contenu et textes).

## Options écartées

- **Lire `etapes`** (Q1) pour `qx` avant marge, les statuts de l'étape productrice ou la voie : l'export dépendrait de la forme de chaque étape et cesserait de suivre le contrat de `x$table` ; l'ADR 0024, point 3.8, a placé `qx_avant` dans l'étape à dessein.
- **Rendu sous `app/` ou dans une couche hors package** (Q2) : interdit le rejeu par un tiers qui n'a que le package, soustrait les textes à la concordance et à la règle A2, et oblige à exporter l'écrivain et les constantes pour un seul appelant (ADR 0012, point 1.1).
- **Un argument `format`, ou une liste d'octets par fichier** (Q2, Q4) : le package rendrait plusieurs fichiers que rien ne retient ensemble (point 4.2), et l'xlsx ne se rend pas en R de base (point 9.4, (c)).
- **Corps et quatre annexes en fichiers séparés** (Q4) : chaque fichier serait un CSV rectangulaire sans extension, mais le fichier des q_x circulerait sans sa zone fermée, sa marge ni ses mentions.
- **Plusieurs tableaux empilés dans un même CSV**, séparés par des lignes vides : aucun lecteur standard ne les relit sans un découpage propre ; il faudrait un lecteur du package.
- **Format large** (une colonne par segment) : écarté par l'ADR 0020, point 3.7, (c).
- **En-tête dans un fichier à part** (Q5) : même défaut que les annexes séparées ; E3.5 dit « avec en-tête ».
- **En-tête en lignes « clé : valeur » libres** : types ambigus, `NULL` et `data.frame` sans écriture, règles de citation à inventer (ADR 0011, point 6.6) ; aucun critère d'aller-retour.
- **Fiche entière dans l'en-tête** (Q5) : pas de liste à tenir, mais 30 lignes et 9,4 ko de plus (mesuré), dont le tableau des statuts des taux bruts, sans rapport avec la table ; l'ADR 0005, point 7, dit « résumé ». La partition testée donne la même garantie contre l'oubli. *Option ouverte au mainteneur (point F).*
- **Jeton `NA` dans le corps** (Q8) : confond la chaîne `"NA"` et la valeur manquante au lecteur de référence, et affiche le texte « NA » dans une colonne de nombres.
- **Convention de chaînes de la grammaire 1 dans le corps** (`\"`) : non lue par `utils::read.csv()` (spécification, Q8).
- **Point-virgule et virgule décimale** (Q7) : second écrivain des doubles.
- **Arrondi, ou colonne arrondie à côté** (Q6) : une valeur de plus que l'objet ne porte pas ; la vue arrondie relève de Q36 et de l'xlsx.
- **Marque d'ordre des octets, CRLF** (Q10) : la première rompt le lecteur de référence (mesuré) ; le second, lu sans dommage (mesuré), s'écarte sans gain de la convention des livrables en octets.
- **Lecteur exporté `lire_table_finale()` dès la v1** : point 8.2 ; un analyseur strict, ses refus nommés et ses cas adverses pour aucun consommateur.
- **Module `rendu`** : point 2.4.
- **Références d'octets de l'export sous `tests/reference/`** : doubleraient R1 à R27 sans rien contrôler de plus que l'aller-retour, et ajouteraient une étape (R).
- **Empreinte du corps calculée par l'export** : point 11.1.

## ADR précisés — annotations à porter à l'acceptation

Par `architect`, datées, sans réécrire ; aucun ADR n'est remplacé.

- **ADR 0012**, point 1.4 : le second rendu est arrivé ; pas de module `rendu` ; condition de réouverture reformulée (point 2.4). Points 2.1 à 2.5 : étendus à l'export (octets, aucun calcul, écrivain unique, sans date, contrôle d'intégrité partagé).
- **ADR 0011**, point 8.1 : quatrième livrable en octets ; point 3.1 : sixième consommateur de l'écrivain, qui garde sa forme « texte » pour les valeurs, la citation RFC 4180 et le champ vide de `NA` étant propres au corps du CSV ; point 9.4 et annotation du 24/10/2026, (b) : renvoi au point 2.4 ; point 10 : `tablexp export 1`, cinquième identifiant de version, sans effet sur les quatre autres.
- **ADR 0020**, point 16.11 : forme fixée ici ; contenu minimal complété par la spécification du 16/12/2026.
- **ADR 0024**, « Conséquences », ligne « Export (#437) » : confirmée (point 1.3).
- **ADR 0002**, point 7, et **ADR 0004**, point 3 : inchangés ; lus comme l'ADR 0012 les lit (le package rend des octets, l'appelant écrit le fichier).
- **ADR 0007**, tableau 2.1 : inchangé (point 12).

## Conséquences

- **Fichiers** (étape (4) de B63, après acceptation) : `R/rapport.R` (section « Export de la table finale », fonction des mentions de la table finale, contrôle d'intégrité partagé, constantes) ; `NAMESPACE` ; `tests/unitaires/test_export.R` (nouveau), `tests/test_reproductibilite.R`, `tests/concordance_attente.csv` jusqu'au passage de `docwriter` ; `docs/latex/` à l'étape (5).
- **`CLAUDE.md`, « Architecture »** (commit `claude:` de la session, après accord du mainteneur ; point J) : dans la ligne « Package `tablexp` », après « rendu du rapport figé (octets HTML, sans calcul ; ADR 0012) », ajouter « , export de la table finale (octets CSV, sans calcul ; ADR 0025) ».
- **`docs/exigences.md`** (document du mainteneur ; point J) : note de lecture proposée pour E3.5 — « la table est produite en CSV par `ecrire_table_finale()`, en octets, le fichier étant écrit par l'appelant ; le CSV fait foi ; l'xlsx en est une vue à cellules numériques, écrite hors du package (ADR 0025) » — et, pour E4.1, l'extension de la note du 24/10/2026 à l'export. Sous la voie (a) du point 9.4, l'écart à E3.5 (xlsx non produit avant la branche de l'application) est à y nommer.
- **`CONTEXT.md`**, à l'acceptation (§ 1.66) : entrée « Export de la table finale » (le fichier CSV autoporteur d'une construction : en-tête de métadonnées en lignes `#`, corps `x$table$valeurs` en format long ; produit en octets par `ecrire_table_finale(x)` ; fait foi devant l'xlsx, qui en est une vue) ; « lecteur de référence » ; l'entrée « Rapport figé » inchangée.
- **Plan de B63** : les dépendances du § 1.66 sont confirmées — (#563, #565) → #437, l'en-tête nommant la table unique construite par l'outil (texte N5, mention de la voie B) ; l'étape (R) reste sans objet ; `regulatory-approfondi` entre à l'étape (6) si l'en-tête cite un texte qui fait foi, et **avant l'acceptation** pour le point 7.5. Sous la voie (a), `Closes #437` vaut pour la part du package et une issue nouvelle porte l'xlsx (risque (ii)).
- **Effet sur les résultats** : point 15.
- **Ce que l'ADR ne règle pas** : la liste exacte des champs et le mot à mot des textes (spécification, puis visa) ; le lieu de l'xlsx (point 9) ; les mentions qui citent un texte qui fait foi (point 7.5) ; l'empreinte de la table (point 11) ; un lecteur du package et la conversion d'une table exportée en objet `table_reference` (point 8.2) ; le nom des fichiers et l'export du plan par l'application (Q36, #193) ; l'export d'un rapport de suivi d'expérience (Q26) ; le PDF (hors v1) ; l'ouverture sous Excel et la relecture sous Windows, non mesurées (#49).

## Points à trancher par le mainteneur à l'acceptation

A. **Lieu de l'écriture xlsx** (M1006 ; point 9.4) : (a) branche de l'application, issue nouvelle, #437 fermée sur la part du package ; (b) couche mince hors `tablexp` dès B63 ; (c) octets xlsx rendus par le package, sans dépendance. Avec, quel que soit le lieu : le CSV fait foi, l'xlsx est une vue à cellules numériques, transcrite des octets du CSV (points 9.1 et 9.2). **Recommandation : (a).**

B. **Mentions qui citent un texte qui fait foi** (M3, M6, M7 ; point 7.5), **après lecture de `regulatory-approfondi`** : (a) l'export reprend les mêmes mentions que le rapport figé ; (b) l'export recopie les drapeaux et les avertissements de la fiche et renvoie au rapport figé pour les textes ; (c) autre, selon la lecture. **Aucune recommandation avant la lecture** ; à défaut de décision avant l'étape (4), (b) s'applique.

C. **Nom de la fonction** (point 2.1) : (a) `ecrire_table_finale` ; (b) `ecrire_table` ; (c) autre, à dire. **Recommandation : (a)** (le terme de `CONTEXT.md` ; `ecrire_table` deviendrait ambigu avec un export du suivi d'expérience).

D. **Module** (point 2.4) : (a) `rapport`, aucun module `rendu` ; (b) module `rendu` créé avant #437, par un commit de déplacement. **Recommandation : (a).**

E. **Un seul fichier** (point 4) : (a) en-tête et corps dans un CSV unique ; (b) un fichier par élément de `x$table`. **Recommandation : (a).**

F. **Champs de la fiche dans l'en-tête** (point 5.6) : (a) sélection de la spécification, par une partition testée ; (b) fiche entière. **Recommandation : (a).**

G. **`NA` et chaînes du corps** (points 6.5 et 6.6) : (a) champ vide pour `NA`, refus nommés d'une chaîne vide, d'un LF et d'un CR ; (b) jeton `NA`, aucun refus, confusion de `"NA"` documentée. **Recommandation : (a).**

H. **Lecteur de référence** (point 8) : (a) `utils::read.csv()` paramétré, aucun lecteur exporté en v1 ; (b) `lire_table_finale()` exportée dès B63. **Recommandation : (a).**

I. **Issue « empreinte de la table finale consignée dans la fiche »** (point 11.3) : création, hors B63 ? **Recommandation : oui**, rattachement à un point d'étape, de préférence dans une branche qui incrémente déjà `VERSION_FICHE` (ADR 0011, point 10, (a)).

J. **Textes de `CLAUDE.md` et notes de lecture d'E3.5 et d'E4.1** (« Conséquences ») : accord sur les textes proposés ? **Recommandation : oui**, la note d'E3.5 étant ajustée à la réponse au point A.

Issues : #437 ; #563, #565 (contrôle de la règle A2, avant les textes de l'en-tête) ; #193, Q36 (application) ; #49 (Windows). Décisions M93, M653, M681, M1003 à M1006. Branche `claude/export-table-finale`, PR #567.
