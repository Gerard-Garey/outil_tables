# Avis de fond sur l'ADR 0029 (suivi d'expérience), B78, étape (0″)

> *Rédigé par l'agent actuary (IA), le 30 décembre 2026. Copie examinée : `0029-fige.md`. Code mesuré : `0940fe9` (`git archive`, bibliothèque temporaire), R 4.3.3, hôte de session. Scripts : dossier `m/`.*

## Verdict : validé avec corrections

L'architecture est bonne : elle sépare le suivi de la construction, réemploie le cœur de calcul et refuse au lieu de deviner. Aucun constat ne la remet en cause. **Sept constats majeurs (C1 à C7) sont à corriger avant l'étape P** : tels qu'écrits, ils laissent passer un résultat trompeur, un cas non traité ou un oubli de la spécification. C8 à C14 sont mineurs. C3 corrige aussi ma propre spécification.

## Constats majeurs

### C1. Le numéro de fiche ne protège pas les chemins lus (points 2.5, 2.6, 15)
**Preuve.** La fiche 8 date du 14/12 (`8ea868c`). L'élément `table/ponderation` date du 24/12 (`04829ca`), sans changement de numéro. Objet du plan de R25 construit par le code du 21/12 (`4f2f61d`) : fiche 8, **sept** éléments dans `table`, sans `ponderation`. Le code courant l'accepte : empreinte égale, `ecrire_rapport()` rend 894 632 octets (`m8a.R`, `m8b.R`).
Deux phrases du point 2.5 sont donc fausses : « Un incrément force donc la décision » et « aujourd'hui : aucun cas ».

**Correction, point 2.5.** « Le numéro de fiche ne suffit pas : la structure d'un chemin lu peut changer sans lui (`table/ponderation`, ajouté le 24/12/2026 sous la fiche 8). La forme de chaque chemin de la liste (présence, type, colonnes) est donc contrôlée à la lecture, et un test la compare à un relevé figé : tout écart impose la décision, que `VERSION_FICHE` change ou non. Cas connu : `table/ponderation` absent sous la fiche 8 se lit "sans pondération", car la table finale pondérée est postérieure à cet élément (`1600284`). »
**À ajouter.** Un changement de `REPRESENTATION_RESULTAT` rendrait insuivables toutes les constructions passées : il relève de la même décision annotée.

### C2. Table avant marge et table après marge : pas les mêmes cellules comparables (points 3.3, 6.3, 7.3)
L'objet prévoit un seul `etat` par cellule et un seul décompte des non comparés, pour deux tables.

**Preuve.** R25, femmes : q vaut 1 après marge de 120 à 129 ans, contre 0,858 à 0,998 avant. Ces âges sont comparables avant marge, non comparables après. Sous l'origine `reference`, rien n'impose que la table `avant_marge` couvre les mêmes âges : arrêtée à 90 ans, elle compare 4 208 décès, contre 4 228 pour la table suivie (`m1.R`, `m9.R`). Les deux rapports seraient lus côte à côte sans porter sur les mêmes décès.

**Correction, point 7.3.** « L'état de comparaison, les décomptes et l'identité sont donnés **par table** (`suivie`, `avant_marge`) ; `non_compares` porte la colonne `table`, `cellules` la colonne `etat_avant_marge`. Une cellule non comparée sous une seule des deux tables est signalée à côté des deux rapports. » **Point 3.3.** « Sous `reference`, la table avant marge a les mêmes clés et les mêmes âges que la table suivie ; sinon refus `avant_marge_discordante`. »

### C3. Table unique : des tests par âge et sexe rejettent une table juste (points 5.4, 7.5)
Hommes et femmes n'ont pas la même mortalité : sous une table unique, l'hypothèse testée par sexe est fausse par construction. L'ADR ne prévoit qu'un avertissement. **Oubli de ma spécification (§ 3 et § 6.3), repris par #660.**

**Preuve.** Table unique juste au global, femmes à 0,6 fois les hommes, 60 âges, seuil 5 %, p de Monte-Carlo (`m6.R` : 1 000 jeux, 299 réplications, graines 22 710 201 à 22 710 204 ; erreur Monte-Carlo ± 0,7 point autour de 5 %, 1,6 au plus).

| Décès attendus | Âge × sexe : X² / suites | Âge seul : X² / suites |
|---|---|---|
| 50 | 5,0 % / 7,4 % | 5,3 % / 4,3 % |
| 200 | 11,6 % / 16,1 % | 5,9 % / 4,2 % |
| 500 | **37,9 % / 45,5 %** | 5,4 % / 4,6 % |
| 5 000 | **100 % / 100 %** | 5,0 % / 3,4 % |

**Correction, point 5.4.** « Les cellules des tests sont âge × **clés que porte la table** ; les modalités que la table ne distingue pas y sont réunies. Leurs écarts se lisent dans les lignes ventilées, par leurs intervalles. » Le cas commun du point 5.5 n'est pas touché. À reporter dans #660 et dans la spécification, § 3. Mention : sous une table unique, le test suppose aussi la même répartition entre sexes que celle de la table.

### C4. Recette « agrégats » sans exposition centrale : refus perdu (points 5.1, 9.2)
**Preuve.** Le refus actuel (`etape_exige_exposition_centrale`) dépend de la présence de l'étape `validation`. Le plan réduit du suivi ne l'a pas : `controler_plan_roles()` accepte, la table d'exposition n'a pas de colonne `exposition_centrale`, et `attendus_cellules()` rend un vecteur d'attendus **de longueur nulle, sans erreur** (`m2.R`).

**Correction, point 9.2.** « `exposition_centrale_absente` : recette `agregats` sans le rôle `exposition_centrale`. Le plan réduit n'a pas d'étape `validation` : `coder` relève les refus liés à cette étape et les reprend, chacun avec son test. »

### C5. Tranches d'âges : des décès peuvent sortir des lignes sans mention (points 7.2, 9.1)
Le suivi n'a pas de `plage_ages`, or `controler_tranches_age()` exige que la première borne en soit le minimum.

**Preuve.** Âge 18, bornes 20 et 50 : `findInterval()` rend 0 (`m9.R`). La cellule n'entre dans aucune tranche, alors que le global la compte.

**Correction, point 9.1.** « La première borne de `tranches_age` est au plus égale au plus petit âge qui porte exposition ou décès, sinon refus `tranches_age_incompletes`, qui cite cet âge ; la dernière tranche est ouverte. Contrôlé : la somme des tranches égale le global. »

### C6. Les cellules sans exposition n'ont pas d'état dans la liste fermée (points 6.4, 7.3)
**Preuve.** R8 mis par année, étendue des âges exposés : 1 500 cellules = 1 389 comparées + 95 sans exposition ni décès + 16 exposées hors table (`m10.R`). Les 80 cellules « sans valeur de table » de la mesure C en comptent 64 sans exposition. Restent 31 cellules, dans la plage de la table et sans exposition, qui n'ont aucun motif : l'identité sur les cellules échoue.

**Correction, point 7.3.** « Une cellule sans exposition ni décès a l'état `sans_exposition` ; elle est hors de l'identité et n'est ni comparée, ni non comparée. L'état se lit dans cet ordre : `sans_exposition` ; clé, génération ou âge sans valeur ; `evenement_sans_exposition` ; q = 1 ; q = 0. »

### C7. Deux contenus requis de la spécification manquent
**(a) Intervalles de fluctuation par âge** (spécification, § 3 : « tels quels, tracé et table par âge »). Le point 5.4 ne garde que signes, suites et X² ; le point 6.3 n'a ni table par âge, ni les cellules réunies sur lesquelles portent les tests. Cela contredit aussi le point 6.5 : les tests ne seraient pas vérifiables depuis l'objet.

**Correction, point 6.3.** « `ages` : une ligne par cellule du cumul (clés de la table × âge) : exposition, observés, attendus, rapport, bornes **exactes** de fluctuation, état. Bornes données pour la table testée seule, et seulement quand des tests sont produits. »

**(b) Mentions fixes.** « Quatre places » (point 11.5) en omet. **Correction.** « Outre P, D, B et F, le rapport porte les mentions de la spécification : intervalle qui tient la table pour exacte (§ 4.3) ; tests répétés (§ 4.4) ; lecture des signes et des suites quand O/A s'écarte de 1 (§ 4.2) ; sens, jugement, sélection (§ 10) ; table avec marge ; table unique par sexe ; recouvrement ; TF 00-02 importée ; durée depuis l'adhésion et statistiques demandées non produites. »

## Constats mineurs

| N° | Point | Constat et preuve | Correction |
|---|---|---|---|
| **C8** | 5.5 | L'ordre des sommes n'est pas celui de la grille pour le **global** : `statistiques_validation()` somme par séquence (segment × année), puis âge. 34 jeux sur 20 000 diffèrent au dernier chiffre ; sur l'un d'eux, la validation elle-même rend 41384,677405543422 contre 41384,677405543429 (`m4.R`, `m9.R`). La mesure C n'essaie qu'un jeu. | « Global : ordre segment, année, âge ; autres lignes : ordre de la grille. » Et : « cumul = somme des années à 1e-12 près en relatif » (768 jeux sur 2 000 diffèrent au bit près). |
| **C9** | 8.3, 9.4 | Sous `reference`, une `periode_construction` déclarée qui chevauche le suivi avec `aucun` passe sans rien dire. | « L'avertissement `suivi_recouvrement_periodes` vaut aussi pour `periode_construction`, si elle est déclarée ; il ne change aucun calcul. » Exception à écrire au point 9.4. |
| **C10** | 6.3 | Plafond « nombre × α » : faux après marge, et par sexe sous une table unique, où 1 n'est pas la valeur attendue. R25, femmes : O/A 0,829 après marge, 0,997 avant. | « `intervalles` est donné par table ; plafond `sans_objet` pour une table avec marge ; lignes par sexe exclues sous une table unique. » |
| **C11** | 7.5 | Années incomplètes et durée : la période à juger n'est pas dite. Un délai de 180 jours sur trois années civiles ampute la dernière. | « Jugées sur la période **effective** (début, fin effective). » |
| **C12** | 7.4, 7.5 | Modalité de la table sans aucune observation : `grille_plage()` ne la crée pas, rien ne le dit (table H et F, observations H : grille H seule, `m9.R`). | Avertissement `suivi_modalite_sans_observation` ; la modalité figure dans `structure`, exposition nulle. |
| **C13** | 7.5 | Marge neutre partout (R27) : avertir que 1 n'est pas attendu serait faux. Marge neutre pour un sexe (R25, hommes : 0,9945 avant et après) : à dire. | « `suivi_table_avec_marge` naît si un facteur diffère de 1, et cite les tables concernées. » |
| **C14** | 6.3, 9.3 | Structure : la segmentation du suivi peut différer de celle de la construction. Date de certification : deux sources possibles sous `construction`. | « Structures comparées sur les clés communes seules. » « Les deux dates sont restituées avec leur origine. » |

## Réponses aux dix points

1. **Cas commun** : bonne définition, avec l'ordre des sommes de C8. Préciser « mêmes âges pour chaque sexe ».
2. **Non comparés** : classement **validé**. Il dépend de la table, non des décès : q = 0 est écarté avec ou sans décès, ce qui ne biaise pas O/A sur les cellules comparées. `evenement_sans_exposition` ne vient que de la recette `agregats` : aucun cas dans les quatre essais en lignes (`m3.R`), l'écrire. Ajouter C6. Tolérance : celle d'`identite_montants()`, max(1e-12 ; 8·n·ε) en relatif.
3. **Tests et table testée** : règle **validée**, y compris pour une marge neutre sur certaines tables : la table avant marge est toujours une table sans marge. Voir C2, C3 et C13.
4. **Recouvrement** : comparer par la fin effective est **juste**, bornes comprises : les décès postérieurs n'ont pas servi à la construction. L'empreinte ne reconnaît pas une nouvelle extraction du même portefeuille ; l'avertissement doit en donner l'effet : l'écart est tiré vers zéro. Voir C9.
5. **Transition et convention** : refus **validés**. **Unité différente : avertissement, pas refus** (`suivi_unite_differente`, avec les deux unités). L'effet dépend du portefeuille : il est nul si le nombre de contrats n'est pas lié à la mortalité. Il peut être fort : têtes à un contrat (q = 0,02) et à trois contrats (q = 0,01), en nombres égaux, O/A = 1,2 sans aucun changement.
6. **Décès de la construction** : garder la somme de la table d'exposition, sous le nom « décès observés pendant la construction », avec la mention « au plus ce nombre a servi à l'estimation ». R25 : 4 228, dont 4 208 dans la plage du lissage.
7. **`usage_suivi`** : liste et nom **validés**. E3.8 dit que la certification n'est pas un usage **de la table** : écrire « usage du suivi, distinct de l'usage déclaré de la table ». La mention B dépend de `usage_suivi` seul ; l'usage déclaré à la construction est affiché à côté, sans la déclencher.
8. **`par_annee = FALSE`** : admis, car des agrégats peuvent ne pas porter l'année. La spécification requiert les lignes par année : ajouter l'avertissement `suivi_annees_non_produites` si la période effective couvre plus d'une année civile.
9. **Construction ancienne importée** : l'outil ne sait pas que la table en vient. Le **message de refus** ajoute aux pertes : **convention d'âge**, unité, pondération, transition, intégrité non contrôlée ; il demande de déclarer la marge et la période de construction. Une table `age_atteint_annee` ainsi importée donne O/A = 1,047 sur ses propres données, intervalle 1,015 à 1,079 (`m7.R`). Le **rapport** écrit, pour toute table importée, que ces éléments sont inconnus.
10. **Grandeurs gardées** : signes : `positifs`, `negatifs`, `nuls`, `effectif`, `esperance_positifs_h0`, p de Monte-Carlo, erreur ; suites : `sequences`, `runs`, p, erreur ; X² : `statistique`, p, erreur, avec le nombre de cellules (espérance exacte de X² sous H0, exposition fixe). `esperance_positifs_h0` est nécessaire : sans elle, le lecteur compare à la moitié. Écarter `esperance` et `variance` des suites, ainsi que `ddl` : ils servent aux p écartées.

## Points à trancher par le mainteneur

- **P1 : (a)**, une fois C1 à C7 intégrés.
- **P2 : (a)**, avec C1. À lui dire : l'objet à conserver contient la copie des lignes individuelles (10,4 Mo sur 10,8 pour R25), et on ne peut pas les retirer, car le contrôle avant lecture les vérifie. Leur durée de conservation revient à l'entreprise.
- **P3 : (a)**. Aucun enjeu de fond.
- **P4 : (a)**. Un refus vaut mieux qu'un faux écart (exemple : O/A = 1,375 sans aucun changement).
- **P5 : (a)**. R37 et R38 couvrent des chemins différents. Table unique (C3), cellules différentes avant et après marge (C2) et agrégats (C4) vont aux tests unitaires.

## Conformité à la spécification

Portés sans contradiction : § 2.1, 2.2, 4.1, 4.3, 5, 6.1, 7, 8, 9.1, 9.2, 13 et 14. Manques ou écarts : § 2.3 (C5, C14), § 3 (C3, C7), § 4.4 (C10), § 10 (C7). § 6.2 : renvoyé à #663, comme décidé (M1290). Écart assumé à XS6 (années écoulées non calculées) : accord.

## Limites
- `suivre_experience()` n'existe pas : les constats portent sur les briques et sur le texte.
- Mesures sur l'hôte de session, hors plateforme de référence. C3 est un constat de simulation, sur un seul jeu d'hypothèses.
- Non vérifiés : mesures V et O de l'ADR ; « aucune table n'a été livrée » sous les fiches 1 à 7 ; annotations des autres ADR et point 14 final, encore en rédaction.
