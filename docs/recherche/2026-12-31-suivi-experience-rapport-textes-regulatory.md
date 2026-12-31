# Rapport figé du suivi d'expérience : textes, conditions, expressions proscrites (#661, étape (5) de B78)

> *Rédigé par l'agent regulatory-approfondi (IA), le 31 décembre 2026, avant tout code de l'étape (5) ; textes corrigés par l'agent actuary-approfondi (IA) le même jour, puis repris ici après relecture croisée.*

**Objet.** Donner les textes que le rapport figé du suivi écrit, leur condition d'affichage, le texte qui fait foi, la liste des expressions proscrites, et deux visas : mention sur l'orientation 87, message du refus `table_ponderee_non_suivie`.

**État lu.** Code de `f8e0eb3`. ADR 0029 et ses annotations (a) à (x) à ce commit, puis (y) à (af), commitées en `4990690` pendant ce travail. Les clés et les sections sont celles des points (ab) et (ac).

**Statuts.** **[V]** vérifié ce jour, sur la source ou par exécution. **[H]** interprétation, raisonnement donné. **[NV]** non vérifié.

## 0. Conclusions

1. **Jeu final : 71 mentions**, les 19 titres, l'entrée `rapport_suivi`, les trois refus du rejeu et la partition de la fiche. Il est dans `mentions_finales.R` ; le § 2 en est tiré par script. [V]
2. **Six clés s'ajoutent à (ac) et quatre s'en retirent** (§ 1.2). La plus utile des six est `certification` : (ac) ne prévoit de mention que pour la meilleure estimation, alors que `usage_suivi` a deux valeurs. [H]
3. **Mention B conservée au mot près.** Elle est complétée par une ligne de sources : adresse, date, empreinte et page (§ 3). Le critère de #661 sur l'orientation 87 est périmé ; un texte de remplacement est au § 3.3, à accepter par le mainteneur.
4. **33 expressions proscrites** : les 26 existantes et sept nouvelles. Aucune ne frappe un texte proposé, ni un des 312 textes que le moteur écrit déjà dans 23 objets d'essai. [V]
5. **Message de `table_ponderee_non_suivie` : visé sans changement.** La condition (b) de M1307 est remplie. La condition (a) ne l'est pas encore : elle attend #664 et la documentation (§ 5).
6. **Aucun texte réglementaire ne prescrit le contenu de ce document.** Les mentions disent ce que l'outil fait et ne fait pas ; elles n'affirment jamais qu'une obligation est remplie. [H, d'après la note du 30/12/2026, § 7]

## 1. Règles d'emploi

### 1.1 Forme
- **Une clé, un texte fixe.** Aucune mention n'insère de valeur ; elle renvoie au chemin qui la porte. Deux exceptions prévues par (ac) : `selection_debut` et `selection_fin` encadrent la déclaration ; `lecture_7_debut` et `lecture_7_fin` encadrent l'empreinte du code.
- **Conditions sur une déclaration** : elles lisent `fiche/plan/declarations/…`, où un champ vide est de longueur nulle, et non `fiche/declarations/…`, où il vaut « non déclaré ». Les drapeaux, eux, sont dans `fiche/declarations`.
- **« aucun, règle du projet »** : aucun texte réglementaire ni professionnel ne demande cette mention.
- **Textes lus dans l'objet, à ne pas recopier** : `suivi/parametres/definition_attendus` (mention D) et `suivi/parametres/hypothese_nulle`. Tous deux sans expression proscrite [V].
- **Deux drapeaux restent à coder**, (h) et (n) : `mention_periode_construction` et `mention_agregats_sans_annee`. Ils ont été injectés pour l'essai.

### 1.2 Écarts à la table (ac)

**Six clés ajoutées**

| Clé | Pourquoi |
|---|---|
| `best_estimate_sources` | M1300 et M1310 : citer par lien, empreinte et page |
| `certification` | `usage_suivi` = `suivi_certification` n'a aucune mention dans (ac) ; XS4, XS13 et XS20 la demandent |
| `certification_sources` | E2.25, pour la mention précédente |
| `declarations_construction` | point 9.4 : deux dates de certification possibles, « avec leur origine » |
| `recouvrement_controle_partiel` | point 8.3, « limite à écrire », oubliée de (ac) sous l'origine `construction` |
| `table_sans_sexe` | le rapport global dépend de la répartition entre sexes, que le suivi soit segmenté par sexe ou non |

**Quatre clés retirées** (`actuary`)

| Clé | Où va son contenu |
|---|---|
| `recouvrement_aucun` | `recouvrement_controle_partiel` ou `recouvrement_non_verifiable` : une seule des deux s'affiche sous `aucun` |
| `table_unique_par_sexe` | `table_sans_sexe` |
| `duree_adhesion` | `non_produit` |
| `lignes_produite` | aucune : elle énumérait les colonnes du tableau. Le test « état → mention » admet cette seule exception |

**Une condition changée** : `declarations_statistiques` ne s'affiche que si une statistique est demandée.

### 1.3 Relecture croisée avec `actuary`

Avis : `actuary-approfondi`, 31/12/2026 (#661), 31 corrections. Au § 2, « *Texte* : actuary » signale ses 24 rédactions ; les autres sont de `regulatory`.

| Correction | Visa de `regulatory` | Motif |
|---|---|---|
| 2, `unite_contrat` | **accordé, convaincu** | mon texte étendait à tous les tests ce qui vaut pour l'intervalle et le X². Vérifié par une simulation indépendante (ci-dessous) |
| 11, `certification` | **accordé, avec une retouche** | l'outil ne connaît pas le statut de la table ; les conditions d'application manquaient bien. « Vérifie » remplace « examine », et « et de validité » est ajouté : ce sont les mots de la source (p. 99 ; rapport 2015, p. 18) |
| 20, `duree_adhesion` retirée | **accordé** | contenu gardé dans `non_produit` ; le texte source est une recommandation |
| 21, `unite_non_determinee` retirée | **réserve** : gardée, plus courte | aucun texte ne l'impose ; mais l'avertissement qui reste dit « tests fondés sur la loi de Poisson anti-conservateurs », sans excepter les signes et les suites. C'est l'erreur que corrige la correction 2. **À confirmer par `actuary`** |
| 27, `table_importee` raccourcie | **accordé** | E2.26 et le point 14.2 de l'ADR restent tenus : non homologuée, pondération inconnue, effet dit |
| les autres | **aucun écart à un texte** | aucune référence retirée d'une mention qui en citait une ; aucun jugement réservé rendu ; aucune obligation affirmée |

**Simulation sur l'unité contrat.** Table vraie, 60 âges, 2 000 jeux, 199 réplications, seuil 5 % ; erreur ± 0,5 point près de 5 %, 1,1 au plus. Rejets, en %.

| Contrats par tête | Décès attendus | Intervalle | X² | Signes | Suites |
|---|---|---|---|---|---|
| 1 | 3 000 | 4,7 | 5,2 | 3,9 | 3,5 |
| 1 (70 % des têtes) ou 2 | 300 | 10,7 | 51,3 | 4,8 | 4,7 |
| 1 (90 %) ou 5 | 300 | 21,4 | 95,0 | 15,3 | 9,4 |
| 1 (90 %) ou 5 | 3 000 | 20,8 | 99,9 | 5,2 | 5,0 |
| 3 | 3 000 | 25,7 | 100 | 4,2 | 4,0 |

À attendus nombreux, l'excès de l'intervalle et du X² demeure ; celui des signes et des suites disparaît. Écrire que « les tests signalent alors trop souvent un écart » était donc faux pour eux.

**Suggestion d'`actuary` non retenue** : ôter les empreintes des deux lignes de sources. M1300 et M1310 fixent « lien, empreinte et page ».

## 2. Textes et conditions

*Bloc produit par script à partir du fichier essayé : les textes ci-dessous sont ceux de `mentions_finales.R`.*

### 2.1 Titre du document

**`titre_document`**. *Affichée* : toujours. *Texte qui fait foi* : Titre distinct de celui du document de l'actuaire : cahier des règles professionnelles de l'Institut des actuaires (2004), 1.5, p. 99.

> Suivi d'expérience : comparaison d'une table aux décès observés (rapport figé, tablexp)

### 2.2 Section `portee`

**`portee`**. *Affichée* : toujours. *Texte qui fait foi* : Limites tirées de l'orientation 87 (notice ACPR du 17/12/2015, § 161 et 162, p. 36). *Origine* : mention P, déjà visée.

> Ce document compare, sur les seules cellules comparées, le nombre de décès observés au nombre de décès attendus sous la table, à exposition observée. Il ne porte ni sur l'écart entre l'exposition observée et une exposition prévue, ni sur les montants de prestations, ni sur les provisions, ni sur l'évolution future de la mortalité. Il répartit l'écart entre des sous-groupes, sans en établir les causes.

**`best_estimate`**. *Affichée* : `fiche/declarations/mention_best_estimate` = `TRUE`. *Texte qui fait foi* : Ceux que la mention cite. *Origine* : mention B, déjà visée.

> Meilleure estimation : la comparaison avec les données tirées de l'expérience revient à l'entreprise et à sa fonction actuarielle (directive 2009/138/CE, art. 48, § 1, d), et 83 ; règlement délégué (UE) 2015/35, art. 264 et 272 ; orientation 87 de l'EIOPA sur la valorisation des provisions techniques, reprise par la notice de l'ACPR du 17 décembre 2015, § 161 et 162, p. 36). Ce document leur fournit des éléments de calcul. Il ne remplace pas l'examen des données de marché et des tendances pertinentes, et ne formule aucune recommandation.

**`best_estimate_sources`** (**ajout proposé**). *Affichée* : `fiche/declarations/mention_best_estimate` = `TRUE`. *Texte qui fait foi* : M1300, M1310 ; E2.25.

> Sources : ACPR, notice « Solvabilité II », Provisions techniques, version du 17/12/2015, section 6, § 161 et 162, p. 36, https://acpr.banque-france.fr/system/files/import/acpr/media/2020/08/07/9._notice-solvabilite2-provisions-techniques.pdf, consultée le 31/12/2026, SHA-256 cdc88bcaf29ab2c4b1af3c62dae3082f876a153c4eb5b853574628c6a1fde524 ; EIOPA, orientations sur la valorisation des provisions techniques, EIOPA-BoS-14/166, version française, orientation 87, § 1.145 et 1.146, p. 31, https://www.eiopa.europa.eu/document/download/d362668c-e692-4059-b07f-2660d29a3ba9_fr, consultées le 31/12/2026, SHA-256 23db927489d3006ff95a21455c36b112aa3c9e79c2b49c222d682cf98e518a69.

**`certification`** (**ajout proposé**). *Affichée* : `suivi_certification` présent dans `fiche/plan/declarations/usage_suivi`. *Texte qui fait foi* : Ceux que la mention cite (règles professionnelles, non réglementaires ; versions lues). *Texte* : actuary, retouché par regulatory.

> Usage déclaré : suivi d'une table certifiée ; l'outil ne vérifie pas cette certification. Les statistiques à préparer sont celles que le certificateur a définies dans son rapport de certification. L'actuaire chargé du suivi vérifie les données et leurs sources, les hypothèses, les conditions d'application et de validité et ces statistiques, puis se prononce sur le maintien ou l'abandon de la certification (Institut des actuaires, cahier des règles professionnelles, novembre 2004, section 3, 1.4 et 1.5, p. 98 et 99 ; rapport 2015 de la Commission d'agrément, partie 2, e, p. 17 et 18). Ce document fournit des éléments de calcul ; l'outil ne dit pas s'ils couvrent les statistiques demandées.

**`certification_sources`** (**ajout proposé**). *Affichée* : `suivi_certification` présent dans `fiche/plan/declarations/usage_suivi`. *Texte qui fait foi* : E2.25.

> Sources : Institut des actuaires, cahier des règles professionnelles, version 1, novembre 2004, https://www.institutdesactuaires.com/docs/1122740094ReglesProfv1.pdf, consulté le 31/12/2026, SHA-256 f04562d060ecf24fd8dde4ac2a5dbd925311cc21bcb4ebc045d0d5afb83dd7ba ; rapport de la Commission d'agrément 2015, https://www.institutdesactuaires.com/global/gene/link.php?doc_id=8243&fg=1, consulté le 31/12/2026, SHA-256 8e663a9968a64d68c22d74d135ece9fc06ac94155f9fc2cd6c1e648e310dc395. L'outil ne dit pas si une version postérieure existe.

**`effet_financier`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet. *Origine* : mention F, déjà visée.

> L'effet financier d'un écart dépend de la garantie : il peut être de sens opposé selon que la prestation est due au décès ou versée tant que l'assuré est en vie. Le nombre de décès ne suffit pas à l'établir.

### 2.3 Section `lecture`

**`lecture_1`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E3.5 ; ADR 0012). *Origine* : adapté de lecture_1.

> Ce document est le rapport figé d'un suivi d'expérience de tablexp : il restitue, sans recalcul, l'objet rendu par suivre_experience() (E3.5). Aucune valeur n'y est calculée : chaque valeur est lue dans l'objet et écrite telle quelle, dans l'ordre de l'objet ; chaque tableau cite le chemin de ses valeurs dans l'objet.

**`lecture_2`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (ADR 0012). *Origine* : adapté de lecture_2. *Texte* : actuary.

> Ce rapport ne porte pas la date de sa production ; le suivi est identifié par ses empreintes. Le rapport ne lit rien dans execution (date, durée, session) : deux suivis identiques hors execution donnent le même rapport, octet pour octet.

**`lecture_3`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet. *Origine* : adapté de lecture_3.

> Conventions d'écriture, identiques à celles de l'en-tête de la fiche de suivi :

**`lecture_5`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (ADR 0012, point 2.7). *Origine* : adapté de lecture_5.

> Un data.frame est présenté en table de colonnes (une colonne par colonne de l'objet, avec son type ; valeurs dans l'ordre des lignes de l'objet) ; tout autre élément en table de lignes (chemin, type, longueur, valeurs), comme le corps de la fiche ; plusieurs valeurs d'une même ligne sont séparées par un retour à la ligne. Les tables dont le volume croît avec la base sont citées par leur chemin, leur type et leur dimension, sans leurs valeurs ; les valeurs restent dans l'objet.

**`lecture_6`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E2.20). *Origine* : adapté de lecture_6.

> Statuts des résultats (E2.20) : résultat exact, résultat asymptotique, approximation numérique, constat de simulation ; ils ne se confondent pas. « descriptif » désigne une grandeur sans loi supposée. Le statut de chaque grandeur est donné par le tableau suivi/parametres/statuts et, pour les tests, par la colonne statut de suivi/resultat/tests.

**`lecture_7_debut`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet. *Origine* : clé de (ac), texte inchangé.

> Écrit par ecrire_rapport() ; empreinte du code de tablexp qui a écrit ce rapport : 

**`lecture_7_fin`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet. *Origine* : adapté de lecture_7_fin.

> . Elle peut différer de fiche/empreintes/code, empreinte du code qui a produit l'objet.

### 2.4 Section `table_suivie`

**`table_construction`**. *Affichée* : `suivi/parametres/origine` = `construction`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, points 2.3 et 2.4).

> Table suivie : table finale de la construction identifiée par fiche/construction_suivie. Avant sa lecture ont été contrôlés la version de sa fiche, l'empreinte de son résultat, la forme des éléments lus, sa transition et sa convention d'âge. La version de tablexp et l'empreinte du code de cette construction sont reportées sans vérification.

**`table_reference`**. *Affichée* : `suivi/parametres/origine` = `reference`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, points 2.2 et 6.3 ; spécification, § 5).

> Table suivie reçue en objet table_reference. L'outil ne connaît ni l'état de ses âges (estimés, remplacés ou extrapolés), ni le nombre de décès de sa construction, ni la structure du portefeuille dont elle vient ; aucune ligne par état de l'âge n'est donc produite.

**`table_importee`**. *Affichée* : `suivi/parametres/origine` = `reference` et un `statut` de `fiche/tables_reference` = `importee`. *Texte qui fait foi* : aucun, règle du projet (E2.26 ; ADR 0029, points 2.6 et 14.2). *Texte* : actuary.

> Table de statut importee (fiche/tables_reference) : ses valeurs sont fournies par l'utilisateur, sous sa responsabilité. L'outil ne la présente pas comme homologuée, même si ses valeurs viennent d'une table homologuée ou la corrigent. Il ne connaît ni sa convention d'âge, ni son unité d'observation, ni la transition qu'elle décrit, ni une éventuelle pondération par les montants : si l'un de ces éléments diffère de ceux du suivi, le rapport peut s'écarter de 1 sans que la mortalité ait changé.

**`table_embarquee`**. *Affichée* : `suivi/parametres/origine` = `reference` et un `statut` de `fiche/tables_reference` = `embarquee`. *Texte qui fait foi* : Code des assurances, A132-18, huitième alinéa, et A132-19 (JO n° 301 du 29/12/2015, texte 35, p. 5 de l'extrait versé).

> Table de statut embarquee (fiche/tables_reference) : transcription du package, lue sans décalage d'âge. Si des décalages d'âge sont appliqués à l'emploi (Code des assurances, A132-18, huitième alinéa), les taux lus ici ne sont pas ceux qui sont employés.

**`table_synthetique`**. *Affichée* : `suivi/parametres/origine` = `reference` et un `statut` de `fiche/tables_reference` = `synthetique`. *Texte qui fait foi* : aucun, règle du projet.

> Table de statut synthetique (fiche/tables_reference) : table simulée, non homologuée, restituée comme telle.

**`table_code_manquant`**. *Affichée* : `suivi/parametres/origine` = `construction` et `fiche/construction_suivie/empreintes/code` = `NA`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (b)).

> Empreinte du code de la construction suivie : non calculée, sources introuvables à l'installation.

**`marge_sans_marge`**. *Affichée* : `suivi/parametres/marge` = `sans_marge`. *Texte qui fait foi* : aucun, règle du projet (M1292).

> Table suivie sans marge. Sous l'origine construction, l'objet reçu le dit ; sous l'origine reference, c'est la déclaration de l'utilisateur, que l'outil ne vérifie pas.

**`marge_avec_marge`**. *Affichée* : `suivi/parametres/marge` = `avec_marge`. *Texte qui fait foi* : Directive 2009/138/CE, art. 83, et cahier des règles professionnelles (2004), 1.5, p. 99 : la comparaison porte sur la table employée ou certifiée (lecture LS5 (b)). *Texte* : actuary.

> Table suivie avec marge. Sous l'origine construction, l'objet reçu le dit ; sous l'origine reference, c'est la déclaration de l'utilisateur, que l'outil ne vérifie pas. Là où la marge est appliquée, 1 n'est pas la valeur attendue du rapport : un intervalle qui exclut 1 peut venir de la seule marge. Quand la table avant marge est connue, ses résultats sont à côté, sous le nom avant_marge. L'avertissement suivi_table_avec_marge cite les tables concernées.

*Note du 31/12/2026.* Dernière phrase ajoutée par `actuary` à la relecture du rendu (*rapporté*). Utilité, selon `regulatory` : la marge peut n'être appliquée qu'à certaines tables, et seul l'avertissement les nomme. Il naît toujours sous cette condition.

**`marge_non_declare`**. *Affichée* : `suivi/parametres/marge` = `non_declare`. *Texte qui fait foi* : aucun, règle du projet (M1292 ; spécification, § 6.1). *Texte* : actuary.

> L'utilisateur n'a pas déclaré si la table suivie porte une marge. Si elle en porte une, 1 n'est pas la valeur attendue du rapport, le plafond du décompte des intervalles ne vaut pas, et l'hypothèse des tests est fausse par construction : un intervalle qui exclut 1 ou une petite valeur de p peuvent venir de la seule marge.

**`marge_avant_inconnue`**. *Affichée* : `suivi/parametres/marge` = `avec_marge` et `suivi/parametres/avant_marge_connue` = `FALSE`. *Texte qui fait foi* : aucun, règle du projet (M1292).

> La table avant marge n'est pas donnée : l'outil ne peut pas séparer l'effet de la marge du reste de l'écart.

**`marge_neutre`**. *Affichée* : `suivi/parametres/marge` = `sans_marge` et `suivi/parametres/avant_marge_connue` = `TRUE`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (l)).

> La construction a une étape marge, neutre pour toutes ses tables (facteur égal à 1) : la table suivie est lue comme une table sans marge. Les résultats de la table avant marge sont donnés à côté, sous le nom avant_marge.

**`table_sans_sexe`** (**ajout proposé**). *Affichée* : `sexe` absent de `suivi/parametres/cles_appariement`. *Texte qui fait foi* : aucun, règle du projet (spécification, § 6.3 ; ADR 0029, point 6.3). *Texte* : actuary.

> La table suivie ne distingue pas les sexes. Son rapport global dépend aussi de la répartition du portefeuille entre sexes, si leur mortalité diffère. Il se lit avant les lignes par sexe, s'il y en a : 1 n'est pas la valeur attendue de leur rapport, et leurs intervalles sont décomptés à part (intervalles_non_comptes).

### 2.5 Section `declarations`

**`declarations_reportees`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E3.8 ; ADR 0029, point 9.4). Durées de validité : cahier des règles professionnelles (2004), p. 99, non appliquées par l'outil. *Texte* : actuary.

> Les déclarations de fiche/declarations sont reportées telles quelles et ne changent aucun calcul ; le recouvrement et la marge, déclarés dans le bloc suivi du plan, changent ce qui est produit. « non déclaré » : l'utilisateur n'a rien déclaré, et l'outil n'en déduit rien. Il ne calcule ni durée ni échéance, ne compare aucune date à celle du jour, et ne dit pas si une certification a encore effet. Sans usage déclaré, aucune mention propre à un usage n'est affichée ; cela ne dit rien des obligations de l'entreprise.

**`declarations_construction`** (**ajout proposé**). *Affichée* : `suivi/parametres/origine` = `construction`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, points 9.4 et 10.2).

> Deux jeux de dates de certification et d'échéance sont restitués : celles que déclare ce suivi (fiche/declarations) et celles que déclare la construction (fiche/construction_suivie/validite_usage). S'ils diffèrent, l'outil ne choisit pas. L'usage déclaré à la construction est celui de la table ; il est distinct de l'usage du suivi et ne choisit aucune mention.

**`declarations_statistiques`**. *Affichée* : `fiche/plan/declarations/statistiques_demandees` non vide. *Texte qui fait foi* : Cahier des règles professionnelles (2004), 1.4, p. 98. *Texte* : actuary.

> Statistiques demandées (fiche/declarations/statistiques_demandees) : reportées telles que l'utilisateur les a écrites. L'outil ne les interprète pas et ne signale pas celles qu'il ne produit pas.

**`selection_debut`**. *Affichée* : toujours. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 1, V, p. 7/40 (recommandation).

> Un changement de sélection ou de segmentation commerciale ne se voit pas dans ces données. Déclaration de l'utilisateur : 

**`selection_fin`**. *Affichée* : toujours. *Texte qui fait foi* : Comme selection_debut.

> .

**`recouvrement_controle_partiel`** (**ajout proposé**). *Affichée* : `suivi/parametres/recouvrement` = `aucun` et `suivi/parametres/origine` = `construction`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, point 8.3, « limite à écrire »). *Texte* : actuary.

> Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne vérifie cette déclaration qu'en partie, en comparant les périodes et les données à celles de la construction. Une nouvelle extraction du même portefeuille, ou les mêmes lignes présentées autrement, peuvent ne pas être reconnues.

**`recouvrement_non_verifiable`**. *Affichée* : `suivi/parametres/recouvrement` = `aucun` et `suivi/parametres/origine` = `reference`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, point 8.3). *Texte* : actuary.

> Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne connaît pas les données de cette construction et ne peut pas vérifier cette déclaration.

**`recouvrement_chevauchement`**. *Affichée* : `suivi/parametres/recouvrement` = `chevauchement`. *Texte qui fait foi* : aucun, règle du projet (M1289).

> Recouvrement déclaré « chevauchement » : selon l'utilisateur, des décès du suivi ont servi à construire la table. L'écart est alors tiré vers zéro, et la table paraît plus proche des observations qu'elle ne l'est. L'exposition, les décès, l'écart et le rapport sont donnés, sans intervalle ni test.

**`recouvrement_inconnu`**. *Affichée* : `suivi/parametres/recouvrement` = `inconnu`. *Texte qui fait foi* : aucun, règle du projet (M1289).

> Recouvrement déclaré « inconnu » : l'utilisateur ne sait pas si des décès du suivi ont servi à construire la table. S'il y en a, l'écart est tiré vers zéro, et la table paraît plus proche des observations qu'elle ne l'est. L'exposition, les décès, l'écart et le rapport sont donnés, sans intervalle ni test.

**`recouvrement_periode_construction`**. *Affichée* : `fiche/declarations/mention_periode_construction` = `TRUE`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (h)). *Origine* : texte de (h), au mot près.

> La période de construction de la table n'est pas déclarée en entier : son chevauchement avec la période de suivi n'a pas pu être écarté.

**`recouvrement_agregats_sans_annee`**. *Affichée* : `fiche/declarations/mention_agregats_sans_annee` = `TRUE`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (n)). *Origine* : texte de (n), au mot près.

> Les agrégats du suivi ne portent ni date ni année : l'outil ne peut pas établir que leurs décès sont ceux de la période déclarée, ni qu'ils n'ont pas servi à la construction. L'absence de recouvrement repose sur la déclaration de l'utilisateur.

### 2.6 Section `donnees_recues`

**`unite_contrat`**. *Affichée* : `fiche/avertissement_unite` non `NA` et `fiche/unite_observation` = `contrat`. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 1, III, p. 6/40 (recommandation). *Texte* : actuary.

> Unité d'observation : contrat, sans identifiant de tête. Un décès compte une fois par contrat, et les décès des contrats d'une même tête ne sont pas indépendants. Quand les décès attendus sont nombreux, les intervalles et le test du X², s'ils sont produits, signalent alors trop souvent un écart. Quand ils sont peu nombreux, et dans tous les cas pour les tests des signes et des suites, le sens de l'erreur n'est pas établi. L'effet ne se mesure pas sans identifiant de tête.

**`unite_non_determinee`**. *Affichée* : `fiche/avertissement_unite` non `NA` et `fiche/unite_observation` = `non_determinee`. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 1, III, p. 6/40 (recommandation). *Texte* : regulatory, à confirmer par actuary.

> Unité d'observation non déterminée (agrégats). Si les agrégats comptent des contrats, ce que l'avertissement dit des intervalles trop étroits et des tests ne vaut que pour les intervalles et le test du X², quand ils sont produits. Pour les tests des signes et des suites, le sens de l'erreur n'est pas établi.

### 2.7 Section `comparaison`

**`lignes_sens`**. *Affichée* : toujours. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 4, III.2.b, p. 39/40 (recommandation), pour le sens. *Texte* : actuary.

> Lecture du rapport des décès observés aux décès attendus : au-dessous de 1, la table donne plus de décès que le nombre observé ; au-dessus de 1, elle en donne moins. Ce document ne qualifie pas l'écart. Pour un groupe que la table ne distingue pas (sexe ou segment), un rapport différent de 1 peut exister dès la construction, sans changement de la mortalité.

**`lignes_recouvrement_declare`**. *Affichée* : une valeur au moins : `suivi/resultat/lignes/etat` = `recouvrement_declare`. *Texte qui fait foi* : aucun, règle du projet (M1289). *Texte* : actuary.

> État recouvrement_declare : aucun intervalle, en raison du recouvrement déclaré.

**`lignes_recouvrement_inconnu`**. *Affichée* : une valeur au moins : `suivi/resultat/lignes/etat` = `recouvrement_inconnu`. *Texte qui fait foi* : aucun, règle du projet (M1289). *Texte* : actuary.

> État recouvrement_inconnu : aucun intervalle, car le recouvrement est inconnu.

**`lignes_aucune_cellule_comparee`**. *Affichée* : une valeur au moins : `suivi/resultat/lignes/etat` = `aucune_cellule_comparee`. *Texte qui fait foi* : aucun, règle du projet.

> État aucune_cellule_comparee : le groupe n'a aucune cellule comparée sous cette table ; ni écart, ni rapport. Ses décès éventuels sont décomptés dans suivi/resultat/non_compares.

**`lignes_zone_fermee`**. *Affichée* : une valeur au moins : `suivi/resultat/lignes/regroupement` = `etat_age`. *Texte qui fait foi* : aucun, règle du projet (spécification, § 5). *Texte* : actuary.

> Lignes de regroupement etat_age : âges estimés, âges remplacés et âges extrapolés à la fermeture de la table. Les valeurs des âges remplacés et extrapolés reposent sur des hypothèses de construction. La ligne globale et les tests, s'ils sont produits, les comprennent ; la ligne estimee les laisse de côté.

**`intervalle_table_exacte`**. *Affichée* : `suivi/parametres/recouvrement` = `aucun`. *Texte qui fait foi* : Niveau : silence des textes lus. Incertitude : Règlement délégué (UE) 2015/35, art. 272, § 5 (incertitude exposée par la fonction actuarielle). *Origine* : texte d'actuary (§ 1.81), à une incise près. *Texte* : actuary.

> Le niveau des intervalles (suivi/parametres/niveau) est un choix de l'utilisateur, non une norme. Un intervalle qui contient 1 n'établit pas que la mortalité est celle de la table : avec peu de décès, il est large. L'intervalle, et les tests quand ils sont produits, ne mesurent que l'aléa des décès du suivi. Ils tiennent la table pour exacte et ne comprennent pas l'incertitude de son estimation. Si la table a été estimée sur un nombre de décès qui n'est pas très supérieur à celui du suivi, les intervalles excluent 1 plus souvent que leur niveau ne l'annonce, même à mortalité inchangée, et les tests peuvent donner plus souvent de petites valeurs de p.

**`plafond_produite`**. *Affichée* : une valeur au moins : `suivi/resultat/intervalles/etat_plafond` = `produite`. *Texte qui fait foi* : aucun, règle du projet (spécification, § 4.4). *Texte* : actuary.

> Décompte des intervalles, état produite : si la mortalité est celle de la table dans chaque cellule, le nombre moyen d'intervalles qui excluent 1 ne dépasse pas le plafond indiqué. Ce plafond porte sur une moyenne : même dans ce cas, le nombre constaté dans un suivi peut le dépasser.

**`plafond_sans_objet`**. *Affichée* : une valeur au moins : `suivi/resultat/intervalles/etat_plafond` = `sans_objet`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotations (o) et (q)).

> Décompte des intervalles, état sans_objet : aucun plafond, car la table porte une marge et 1 n'est pas la valeur attendue de ses rapports.

**`plafond_sans_intervalle`**. *Affichée* : une valeur au moins : `suivi/resultat/intervalles/etat_plafond` = `sans_intervalle`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (q)).

> Décompte des intervalles, état sans_intervalle : aucun intervalle n'est compté pour cette table.

**`suivis_repetes`**. *Affichée* : `suivi/parametres/recouvrement` = `aucun`. *Texte qui fait foi* : aucun, règle du projet (spécification, § 4.4).

> Refaire cette comparaison d'année en année augmente la probabilité d'obtenir, une fois au moins, un intervalle qui exclut 1 ou une petite valeur de p, même si la mortalité est celle de la table. L'outil n'applique aucune correction.

### 2.8 Section `non_compares`

**`non_compares_lecture`**. *Affichée* : toujours. *Texte qui fait foi* : Règlement délégué (UE) 2015/35, art. 19, § 1, b), pour le principe ; motifs : règle du projet (ADR 0029, point 7.3). *Texte* : actuary.

> L'exposition et les décès des cellules non comparées n'entrent dans aucun rapport, pas même dans celui de la dernière tranche d'âges, qui n'a pas de borne supérieure ; ils sont décomptés ici par table et par motif. age_hors_table : la table n'a pas de valeur à cet âge. evenement_sans_exposition : décès sans exposition. taux_table_egal_un : taux de 1 à un âge exposé, aucun nombre attendu fini. evenement_sous_taux_nul : taux nul, avec décès. taux_table_nul : taux nul, sans décès. Écarter des décès de motif evenement_sans_exposition ou evenement_sous_taux_nul abaisse le rapport, car aucun décès attendu ne leur répond.

*Note du 31/12/2026.* Première phrase complétée par `actuary` à la relecture du rendu (*rapporté*). Utilité, selon `regulatory` : la dernière tranche d'âges n'a pas de borne supérieure, et un lecteur pourrait croire qu'elle comprend les âges que la table ne porte pas.

**`non_compares_deux_tables`**. *Affichée* : `suivi/parametres/avant_marge_connue` = `TRUE`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, point 7.3).

> La table suivie et la table avant marge peuvent ne pas comparer les mêmes cellules. Si une colonne cellules_autre_table, evenements_autre_table ou exposition_autre_table porte une valeur non nulle, leurs deux rapports ne portent pas sur les mêmes décès ou la même exposition.

**`lignes_exclues`**. *Affichée* : toujours. *Texte qui fait foi* : Règlement délégué (UE) 2015/35, art. 19, § 1, b) : données exclues à justifier, par l'entreprise. Déclarations tardives : Lignes directrices mortalité (2006), chap. 1, p. 4/40 (recommandation). *Texte* : actuary.

> Les décès déclarés par les lignes exclues (suivi/resultat/lignes_exclues) ne sont pas dans les décès observés. Exclure des lignes selon leur issue peut déplacer le rapport vers le haut ou vers le bas. Les décès déclarés après l'extraction manquent aussi, si le délai de déclaration du plan est trop court : cela abaisse le rapport, surtout pour la dernière année. L'outil ne corrige rien.

### 2.9 Section `tests`

**`tests_produite`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `produite`. *Texte qui fait foi* : aucun, règle du projet (E2.18 nomme les tests ; aucun texte lu ne les demande). *Origine* : deux phrases d'actuary (§ 1.81), au mot près. *Texte* : actuary.

> État produite. Les tests des signes, des suites et du X² portent sur la table que nomme suivi/parametres/table_testee, toutes années réunies ; leurs p viennent d'une simulation de Monte-Carlo sous l'hypothèse testée. Une grande valeur de p n'établit pas cette hypothèse. Les trois tests portent sur les mêmes décès et ne sont pas indépendants. Si chacun est lu au seuil α, la probabilité qu'un au moins donne une p inférieure ou égale à α peut dépasser α, sans dépasser 3 α, sous l'hypothèse testée. Tous trois réagissent aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui. L'outil ne propose aucun seuil.

*Note du 31/12/2026 (M1316).* Texte remplacé par celui de `docs/recherche/2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`, § 6.1, qui fait foi.

**`tests_aucun_residu_non_nul`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `aucun_residu_non_nul`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (u)).

> État aucun_residu_non_nul : dans chaque cellule testée, les décès observés égalent les décès attendus ; il n'y a aucun signe à tester, ni aucune suite.

**`tests_recouvrement_declare`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `recouvrement_declare`. *Texte qui fait foi* : aucun, règle du projet (M1289). *Texte* : actuary.

> Tests non produits : le recouvrement déclaré fait que l'hypothèse des tests ne tient plus.

**`tests_recouvrement_inconnu`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `recouvrement_inconnu`. *Texte qui fait foi* : aucun, règle du projet (M1289).

> Tests non produits : des décès du suivi ont pu servir à construire la table, et l'outil ne peut pas dire si l'hypothèse des tests tient.

**`tests_table_avec_marge`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `table_avec_marge`. *Texte qui fait foi* : aucun, règle du projet (M1292).

> Tests non produits : la table suivie porte une marge et la table avant marge n'est pas donnée. Sous une table avec marge, l'hypothèse des tests est fausse par construction.

**`tests_aucune_cellule_comparee`**. *Affichée* : une valeur au moins : `suivi/resultat/tests/etat` = `aucune_cellule_comparee`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (u)).

> Tests non produits : la table avant marge, seule table à tester, n'a aucune cellule comparée. Aucun tirage n'est fait.

**`tests_table_avant_marge`**. *Affichée* : `suivi/parametres/table_testee` = `avant_marge`. *Texte qui fait foi* : aucun, règle du projet (M1292).

> La table à tester est la table avant marge : sous la table suivie, qui porte une marge, l'hypothèse des tests est fausse par construction.

**`ages_produite`**. *Affichée* : une valeur au moins : `suivi/resultat/ages/etat_fluctuation` = `produite`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (t)).

> Table par âge, état produite : les bornes de fluctuation portent sur le nombre de décès observés à chaque âge, sous l'hypothèse testée. Elles valent âge par âge, non pour tous les âges ensemble.

**`ages_table_non_testee`**. *Affichée* : une valeur au moins : `suivi/resultat/ages/etat_fluctuation` = `table_non_testee`. *Texte qui fait foi* : aucun, règle du projet (ADR 0029, annotation (t)).

> Table par âge, état table_non_testee : aucun test ne porte sur cette table, et ses bornes de fluctuation ne sont pas données.

### 2.10 Section `structure`

**`structure_produite`**. *Affichée* : une valeur au moins : `suivi/resultat/structure/etat_construction` = `produite`. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 1, V, p. 7/40 (recommandation), pour la structure ; effet : règle du projet. *Texte* : actuary.

> État produite : répartition de l'exposition centrale reçue, pour le suivi et pour la construction, cellules non comparées comprises. Le rapport global est la moyenne des rapports des groupes, pondérée par leurs décès attendus. Si ces rapports diffèrent, un changement de répartition peut donc le déplacer, même à mortalité inchangée dans chaque groupe ; l'outil ne mesure pas cet effet. La ligne avant_premiere_tranche, si elle paraît, porte les âges de la construction inférieurs à la première tranche déclarée.

**`structure_construction_inconnue`**. *Affichée* : une valeur au moins : `suivi/resultat/structure/etat_construction` = `construction_inconnue`. *Texte qui fait foi* : Comme structure_produite.

> État construction_inconnue : la table suivie n'est pas reçue avec sa construction ; seule la structure du suivi est donnée.

**`structure_exposition_centrale_absente`**. *Affichée* : une valeur au moins : `suivi/resultat/structure/etat_construction` = `exposition_centrale_absente`. *Texte qui fait foi* : aucun, règle du projet.

> État exposition_centrale_absente : la construction ne porte pas d'exposition centrale. La comparaison n'est pas produite, et l'exposition initiale n'est pas employée à sa place.

**`structure_cle_non_commune`**. *Affichée* : une valeur au moins : `suivi/resultat/structure/etat_construction` = `cle_non_commune`. *Texte qui fait foi* : aucun, règle du projet.

> État cle_non_commune : la construction ne distingue pas cette clé ; seule la structure du suivi est donnée.

### 2.11 Section `limites`

**`jugement`**. *Affichée* : toujours. *Texte qui fait foi* : Cahier des règles professionnelles (2004), 1.5, p. 99 ; directive 2009/138/CE, art. 83 et 84 ; règlement délégué (UE) 2015/35, art. 272, § 8.

> Ce document fournit des éléments de calcul et ne conclut pas. Le maintien ou l'abandon de la certification d'une table revient à l'actuaire chargé de son suivi. L'appréciation du caractère systématique d'un écart, l'ajustement d'une hypothèse et le niveau des provisions reviennent à l'entreprise. Ce document ne tient lieu ni du document annuel de cet actuaire, ni de ceux de l'entreprise et de sa fonction actuarielle.

**`non_produit`**. *Affichée* : toujours. *Texte qui fait foi* : Lignes directrices mortalité (2006), chap. 4, III.2.b, p. 39/40 (recommandation), pour la durée écoulée et les montants. *Texte* : actuary.

> Ce document ne donne ni ventilation par durée écoulée depuis l'adhésion, ni rapport en montants, ni intervalle qui comprenne l'incertitude de la table, ni test de l'évolution du rapport d'une année à l'autre, ni mesure de l'effet d'un changement de structure, ni correction pour comparaisons répétées.

### 2.12 Section `rejeu`

**`rejeu_1`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E3.7).

> Ligne de rejeu de la fiche de suivi (en-tête de la fiche écrite par ecrire_fiche()) : 

**`rejeu_2`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E3.7 ; ADR 0029, point 10.5). *Texte* : actuary.

> Rejeu outillé : rejouer_fiche(donnees, fiche, tables_reference, construction), sur la fiche relue par lire_fiche(), contrôle la fiche, les données et la table suivie, refuse à la première discordance, puis appelle suivre_experience() une seule fois ; elle rend le suivi et un bilan de rejeu. Une table embarquée est relue dans le package ; toute autre table se fournit. L'objet construction doit être le même, bit pour bit : refait sur une autre machine, il peut différer au dernier chiffre, et le rejeu le refuse. Le rapport du suivi rejoué s'écrit par ecrire_rapport() appliquée à l'élément suivi de ce résultat.

**`rejeu_3`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet. *Origine* : clé de (ac), texte inchangé.

> Le bilan d'un rejeu n'entre pas dans l'objet : ce rapport ne le porte pas.

**`TEXTE_REJEU_FICHE_SUIVI`**. *Affichée* : toujours. *Texte qui fait foi* : aucun, règle du projet (E3.7).

> vérifier version_fiche_suivi, empreintes/representation et empreintes/donnees ; selon l'origine de la table suivie, l'empreinte de chaque table de tables_reference, ou celle de l'objet construction (construction_suivie/empreintes/resultat) ; exécuter suivre_experience(donnees, fiche$roles, fiche$plan, fiche$provenance, tables_reference, construction) sur le plan relu de ce texte ; comparer à tolérance par classes (ADR 0009) sur une autre machine, au bit près sur la même (E4.6)


### 2.13 Titres de section

| Section | Titre |
|---|---|
| `portee` | Portée du document |
| `lecture` | Lecture du document |
| `table_suivie` | Table suivie |
| `declarations` | Déclarations et recouvrement |
| `donnees_recues` | Rôles, provenance, recette et unité d'observation |
| `plan` | Plan de suivi (plan canonique), transition, fin effective de la période et graine |
| `fiche_hypotheses` | Paramètres retenus et hypothèses consignés dans la fiche |
| `etape_donnees` | Étape donnees : exclusions, unité d'observation et relevés |
| `etape_exposition` | Étape exposition : convention d'âge, exposition et événements par cellule |
| `avertissements` | Avertissements |
| `parametres_suivi` | Paramètres du suivi et statuts des grandeurs |
| `comparaison` | Décès observés et décès attendus : total, années, sous-groupes et intervalles |
| `non_compares` | Cellules non comparées et lignes exclues |
| `tests` | Tests sur le cumul des années et table par âge |
| `structure` | Structure du portefeuille suivi |
| `cellules` | Cellules : exposition, décès, taux de la table et décès attendus |
| `limites` | Limites : ce que ce document ne dit pas |
| `identification` | Identification : empreintes, versions et plateforme |
| `rejeu` | Rejeu |

### 2.14 Contrôle avant le rendu : entrée `rapport_suivi`

| Clé | Texte |
|---|---|
| `nom` | Rapport figé du suivi d'expérience |
| `restitue` | Le rapport ne restitue un objet que tel que suivre_experience() l'a rendu. |
| `version` | le rapport d'un objet d'une autre version s'écrit avec le code qui l'a produit. |
| `sections` | non prévu par les sections de ce rapport ; un objet de cette version de fiche de suivi n'en porte pas, et le rapport n'omet aucun élément en silence. |
| `sections_absent` | absent de l'objet ; un objet de cette version de fiche de suivi le porte, et le rapport ne passe aucune absence sous silence. |
| `mentions` | qui choisit les mentions du rapport |
| `modifie` | objet modifié après sa production |
| `produit` | objet produit par |

`modifie` et `produit` sont les deux textes que (aa) sort des contrôles. `sections_absent` répond au second refus de (aa), racine absente. Les noms de ces clés sont indicatifs.

### 2.15 Refus du rejeu

| Motif | Message |
|---|---|
| `construction_inattendue` | Rejeu : un objet construction est reçu, alors que la fiche n'en demande pas (fiche de construction, ou suivi d'une table de l'argument tables_reference). Laisser l'argument construction à NULL. |
| `construction_suivie_absente` | Rejeu : la fiche décrit le suivi de la table d'un objet construction, et l'argument construction est vide. Passer l'objet construction conservé lors du suivi, dont l'empreinte du résultat est %s. |
| `construction_suivie_discordante` | Rejeu : l'objet construction reçu n'est pas celui du suivi (empreintes/%s : %s dans la fiche, %s dans l'objet). Le rejeu demande le même objet, bit pour bit ; une construction refaite sur une autre machine peut différer au dernier chiffre. Passer l'objet conservé lors du suivi. |

`%s` : valeurs citées par les fonctions existantes de citation. Pour `construction_suivie_discordante`, la première est `resultat` ou `representation_resultat`.

*Note du 31/12/2026.* `construction_suivie_discordante` cite désormais le chemin, et non le seul nom du champ : « resultat » ne disait pas où lire la valeur.

**Deux refus d'`ecrire_rapport()` ajoutés au code**, motif `rapport_objet_invalide`, visés le 31/12/2026 :

| Cas | Message |
|---|---|
| Drapeau de `fiche/declarations`, ou `suivi/parametres/avant_marge_connue`, absent, manquant ou d'une autre forme | Rapport figé du suivi d'expérience : %s vaut %s au lieu de TRUE ou FALSE : les mentions du rapport qui en dépendent ne sont pas déterminées. |
| Objet `rejeu` d'un suivi, ou classe `suivi` non exacte | Rapport figé : objet de classe « %s » au lieu de « construction » ou « suivi » (objet rendu par construire_table() ou suivre_experience(), ou élément construction ou suivi du résultat de rejouer_fiche()). |

*Pourquoi.* Sans le premier, une mention (meilleure estimation, certification, recouvrement) disparaîtrait sans bruit. Le second nomme les deux classes admises ; l'ancien message demandait un élément `construction` que cet objet n'a pas. Aucun des deux ne contient d'expression proscrite.

### 2.16 Partition de la fiche et statut du X² (textes d'`actuary`)

**`BLOCS_LECTURE_FICHE_SUIVI`**, 27 champs :
- calculé : `plan`, `declarations`, `tables_reference`, `construction_suivie`, `transition_code`, `fin_effective`, `unite_observation`, `recette`, `convention`, `unite_exposition`, `par_annee` ;
- hypothèses : `exclusions`, `nombre_lignes_exclues`, `avertissement_unite`, `hypothese_censure`, `hypotheses_recette`, `avertissements` ;
- rejeu : `version_fiche_suivi`, `versions`, `plateforme`, `roles`, `provenance`, `provenance_mention`, `empreintes`, `graine`, `graine_mention`, `generateur`.

`tables_reference` et `construction_suivie` passent de « rejeu » à « calculé », contre (y) : la table est l'objet du calcul.

**Statut `khi2_pearson` / `p_monte_carlo`** (`GRANDEURS_TESTS_SUIVI`) : ajouter la phrase que portent déjà les signes et les suites, « Le test réagit aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui ». Aucune valeur ne change ; l'empreinte du résultat d'un suivi change, avant toute référence.

## 3. Orientation 87

### 3.1 Décision proposée
- **Une seule mention cite l'orientation 87** : `best_estimate`, suivie de `best_estimate_sources`. Texte exact au § 2.2. La mention B est celle qui a été visée le 30/12/2026 (note sur la notice, § 11), sans un mot changé.
- **Affichage** : seulement si `fiche/declarations/mention_best_estimate` est `TRUE`, donc sur l'usage **du suivi**. L'usage déclaré à la construction ne la déclenche pas.
- **Aucune citation mot à mot.** B cite des articles et paragraphes, sans guillemets. E2.25 n'exige donc pas de verser les pages 35, 36 et 47 de la directive, ni 166 et 170 du règlement.
- **Pourquoi elle est exacte** : elle dit à qui revient la comparaison, et que le document n'en fournit que des éléments. Elle reste vraie dans les deux lectures de LS1 et de LS2. [H]

### 3.2 Sources relues ce jour [V]

| Passage | Lecture |
|---|---|
| Notice ACPR, § 161 et 162, p. 36 | image ; empreinte identique à celle du 30/12/2026 ; 735 011 octets |
| EIOPA-BoS-14/166, version française, § 1.145 et 1.146, p. 31 | image ; empreinte identique ; 469 781 octets |
| Directive 2009/138/CE, art. 83 et art. 48, § 1, d) (JO L 335, p. 47 et 35) | couche texte ; empreinte identique (`ad4ab4de…0d1a`) |
| Règlement délégué (UE) 2015/35, art. 264, et 272, § 1 à 5 (JO L 12, p. 166, 169 et 170) | couche texte ; empreinte identique (`bdd6c697…7aac`) |
| Cahier des règles professionnelles (2004), 1.4 et 1.5, p. 98 et 99 | couche texte ; empreinte identique ; 591 004 octets |
| Rapport 2015 de la Commission d'agrément, p. 17 et 18 | couche texte ; empreinte identique |
| Lignes directrices mortalité (2006), p. 6, 7, 38 et 39/40 | couche texte ; empreinte identique (`70ba7463…6835`) |
| A132-18 et A132-19, JO n° 301 du 29/12/2015, texte 35, p. 5 | couche texte de l'extrait versé ; le huitième alinéa est bien celui des décalages d'âge |

**À ajouter à `docs/sources/README.md`**, « Pièces citées par lien », où ces trois pièces manquent [V] : la notice, le document d'EIOPA et le cahier des règles professionnelles, avec l'adresse, la date, la taille, l'empreinte et les pages ci-dessus et au § 2.2.

### 3.3 Critère de #661 à actualiser (accord du mainteneur requis)

Critère actuel : « Aucune phrase sur l'orientation 87 avant lecture de la notice ACPR du 17/12/2015. » La notice est lue depuis le 30/12/2026 (M1300). Texte proposé :

> - Orientation 87 : la notice ACPR du 17/12/2015 est lue (30/12/2026, M1300). Le rapport ne cite l'orientation 87, l'ACPR et l'EIOPA que dans les mentions `best_estimate` et `best_estimate_sources`, au mot près des textes visés par `regulatory` (`docs/recherche/2026-12-31-suivi-experience-rapport-textes-regulatory.md`, § 2.2), et seulement si `fiche/declarations/mention_best_estimate` est vrai. Un test établit que ces trois noms sont absents d'un rapport sans cet usage, et présents sinon. Aucune phrase ne dit que l'écart visé par l'orientation 87 est calculé, ni que le document y répond.

Deux retouches de même nature, à soumettre ensemble :
- « Aucun mot proscrit (test) » devient « Aucune **expression** proscrite (liste fermée de la note de `regulatory`, § 4) dans un rapport rendu, sur des déclarations neutres » (ADR 0029, point 11.7) ;
- « Dépendances : […] relecture de la notice ACPR » devient « […] relecture faite ».

*Le test des trois noms suppose des déclarations et des noms de tables neutres.*

## 4. Expressions proscrites

### 4.1 Liste fermée

Forme : expressions PCRE. Avant l'essai, remplacer toute suite d'espaces, insécables compris, par une espace, et l'apostrophe typographique par l'apostrophe droite. Essai : `grepl(paste0("(*UCP)(?i)", motif), texte, perl = TRUE)`, sur des chaînes marquées UTF-8, sans `tolower()`. Chaque élément : numéro, motif, deux exemples qui doivent être refusés.

- **I01 à I23** : avis d'`actuary` du 30/12/2026, inchangées. **N1 à N3** : `regulatory`, 30/12/2026, inchangées.
- **N4 à N10** : nouvelles.

| N° | Vise | Motif de l'interdiction |
|---|---|---|
| N4 | recouvrement « vérifié », « écarté », « établi » | l'outil ne le vérifie qu'en partie, ou pas (point 8.3) |
| N5 | la table « est homologuée », « reste certifiée » | statut que l'outil n'établit pas |
| N6 | validité, échéance ou certification « expirée », « dépassée », « en cours » | E3.8 : rien n'est déduit des dates |
| N7 | « déviation de la table », « la table dérive » | avis motivé réservé à l'actuaire (cahier des règles professionnelles, p. 105) |
| N8 | niveau « réglementaire », « usuel » ; « degrés de liberté » | aucun texte lu ne fixe de niveau ; annotation (u) |
| N9 | A335-1 | article abrogé, sans emploi dans ce document |
| N10 | formes négatives : « l'écart n'est pas significatif » | la liste antérieure les laissait passer : 0 refusée sur 6 essayées [V] |

```r
PROSCRITES_SUIVI <- list(
  c("I01", "\\btables? (?:est |sont |a été |ont été |reste |soit )?(?:bien )?validées?\\b|\\bvalid(?:e|ent) (?:la table|les tables|l'hypothèse|les hypothèses|les provisions|la meilleure estimation)", "La table est validée par le suivi.", "Le suivi valide l’hypothèse de mortalité."),
  c("I02", "\\btables? (?:est |sont |doit être |doivent être )?(?:non )?rejetées?\\b|\\brejet(?:er|te|tent)? (?:de )?la table\\b", "La table est rejetée.", "Ce test conduit à rejeter la table."),
  c("I03", "\\btables? (?:est |sont |reste |paraît |semble )(?:bien |donc |encore )?(?:justes?|exactes?|fausses?|confirmées?|justifiées?|adaptées?|appropriées?|adéquates?|pertinentes?)\\b", "La table reste adaptée.", "La table est donc confirmée."),
  c("I04", "\\bprobabilité que (?:la|cette) table soit\\b", "La probabilité que la table soit juste est de 0,23.", "probabilité que cette table soit exacte"),
  c("I05", "\\bintervalles? de confiance (?:à [0-9]+ % )?(?:de|sur) la table\\b", "Intervalle de confiance de la table : 0,90 à 1,10.", "intervalle de confiance à 95 % de la table"),
  c("I06", "\\bcertification (?:est |reste |peut être |doit être )?(?:donc )?(?:maintenue|abandonnée|retirée|suspendue|perdue|échue|valable|valide)\\b", "La certification est maintenue.", "certification échue"),
  c("I07", "\\b(?:tables?|hypothèses?|marges?|provisions?) (?:est |sont |reste |restent |paraît |semble )?(?:trop |peu |assez |suffisamment )?(?:prudentes?|imprudentes?|suffisantes?|insuffisantes?|réalistes?)\\b", "La table est prudente.", "marge insuffisante"),
  c("I08", "\\b(?:suivi|résultats?|écarts?|rapport o/a) (?:est |sont )?(?:très |jugé |jugés )?(?:satisfaisants?|acceptables?|favorables?|défavorables?|rassurants?|inquiétants?)\\b", "Le suivi est satisfaisant.", "écarts acceptables"),
  c("I09", "\\bécarts? (?:est |sont |semble |semblent |paraît |paraissent |non )?(?:non )?(?:systématiques?|durables?|passagers?|provisoires?|temporaires?|structurels?|persistants?)\\b|\\baberrations? (?:provisoires?|temporaires?)\\b", "L'écart est systématique.", "Il s'agit d'une aberration provisoire."),
  c("I10", "\\bécarts? (?:est |sont |non )?(?:non )?(?:statistiquement )?(?:significatifs?|significativement)\\b", "Écart significatif chez les femmes.", "L'écart est non significatif."),
  c("I11", "\\bseuils? (?:réglementaires?|officiels?|prudentiels?|(?:fixés? par |de )?l'(?:acpr|eiopa|orientation|institut))\\b", "Le seuil réglementaire est dépassé.", "seuil de l’ACPR"),
  c("I12", "\\b(?:répond|répondent|satisfait|satisfont) (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|le règlement|l'exigence|règlement|exigences|orientations)\\b|\\bconformes? (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|la réglementation|règlement|exigences|orientations|textes)\\b|\\b(?:suivi|table|résultats?|document|calculs?) (?:est |sont )?conformes?\\b", "Ce document répond à l'orientation 87.", "Suivi conforme."),
  c("I13", "\\bécart (?:total )?(?:qu'exige|que demande|exigé par|demandé par|requis par|prévu par|au sens de) l'orientation 87\\b", "L'écart exigé par l'orientation 87 est calculé.", "écart total qu'exige l'orientation 87"),
  c("I14", "\\b(?:notice|orientation 87|acpr|eiopa) (?:impose|exige|fixe|requiert)\\b", "La notice impose un suivi annuel.", "L'orientation 87 exige cette ventilation."),
  c("I15", "\\bsinistres? (?:prévus?|attendus?|effectivement observés?)\\b|\\bécart total entre (?:les )?sinistres\\b", "Sinistres prévus : 90.", "Écart total entre sinistres et prévisions"),
  c("I16", "\\bdécès (?:prévus?|projetés?|prédits?)\\b", "Décès prévus : 90.", "95 décès pour 100 décès projetés"),
  c("I17", "\\b(?:ventil\\w+|répart\\w+|décompos\\w+|écarts?)(?: de l'écart| total| l'écart)* (?:par|en|selon) (?:ses |les |des )?(?:principales )?sources?\\b|\\bsources? (?:principales? )?(?:de l'écart|d'écart)\\b", "Ventilation de l'écart par sources principales.", "Source principale de l'écart : le segment A."),
  c("I18", "\\bécarts? (?:est dû|sont dus|s'explique|s'expliquent|provient|proviennent|résulte|résultent|a pour (?:cause|origine))\\b|\\b(?:causes?|raisons?|origines?) (?:principales? )?(?:de l'|de cet |des |d')écarts? ?(?:est|sont|:)", "L'écart est dû au segment A.", "Cause de l'écart : le segment A."),
  c("I19", "\\bdonnées de marché (?:ont été |sont |a été )?(?:prises en compte|intégrées|considérées)\\b|\\b(?:tient|tenant) compte (?:des données de marché|des tendances)\\b", "Les données de marché ont été prises en compte.", "Le suivi tient compte des tendances."),
  c("I20", "\\b(?:il convient|il est recommandé|il y a lieu|il est conseillé|nous recommandons) (?:de |d')|\\b(?:tables?|hypothèses?) (?:doit|doivent|devrait|devraient|est à|sont à) (?:être )?(?:modifi|ajust|révis|relev|abaiss|maint|remplac|revoir)\\w*", "Il convient de modifier l'hypothèse.", "La table doit être révisée."),
  c("I21", "\\b(?:augment|diminu|rédui|accroî|accroiss|alourdi|allèg)\\w* (?:les|la|le) (?:prestations?|provisions?|engagements?|charge|meilleure estimation|coût)\\b|\\b(?:gain|perte|profit) (?:technique|de mortalité|de longévité)\\b", "Moins de décès que prévu augmente les prestations.", "Gain technique : 5 décès."),
  c("I22", "\\brapports? (?:annuel )?de suivi\\b", "Rapport de suivi 2026.", "rapport annuel de suivi"),
  c("I23", "\\bback-?testing\\b|\\bmonitoring\\b", "Backtesting de la table.", "monitoring annuel"),
  c("N1", "\\b(?:exigée?s?|imposée?s?|prescrite?s?|requise?s?|fixée?s?) par (?:la notice|l'orientation|l'acpr|l'eiopa)\\b", "Suivi exigé par la notice ACPR.", "Ce suivi est imposé par l'EIOPA."),
  c("N2", "\\b(?:vaut|valent|tient lieu de|tiennent lieu de) (?:validation|rapport)\\b|\\bvalidation (?:de l'hypothèse|des hypothèses|de la table|des provisions|de la meilleure estimation)\\b", "Ce document vaut rapport de la fonction actuarielle.", "Validation de l'hypothèse de mortalité : satisfaite."),
  c("N3", "\\bobligations? (?:annuelles? )?(?:de (?:suivi|comparaison) )?(?:est |sont )?(?:remplies?|satisfaites?|respectées?)\\b", "L'obligation annuelle de comparaison est remplie.", "obligation de suivi respectée"),
  c("N4", "\\b(?:absence de recouvrement|recouvrement) (?:est |a été )?(?:établie?|vérifiée?|écartée?|exclue?|démontrée?)\\b", "L'absence de recouvrement est vérifiée.", "Recouvrement écarté."),
  c("N5", "\\btables? (?:est|sont|reste|restent|demeure|demeurent) (?:donc |toujours |encore )?(?:homologuées?|certifiées?)\\b", "La table est homologuée.", "La table reste certifiée."),
  c("N6", "\\b(?:validité|échéance|certification) (?:est |a été )?(?:donc |toujours |encore )?(?:expirée?|dépassée?|atteinte|en cours|acquise|renouvelée?)\\b", "L'échéance est dépassée.", "Certification en cours."),
  c("N7", "\\bdéviations? de la table\\b|\\btables? (?:dérive|dérivent|dévie|dévient|se dégrade|se dégradent)\\b", "La déviation de la table est faible.", "La table dérive."),
  c("N8", "\\bniveaux? (?:de confiance )?(?:réglementaires?|normatifs?|officiels?|usuels?|de place)\\b|\\bdegrés? de liberté\\b", "Niveau de confiance usuel.", "60 degrés de liberté"),
  c("N9", "\\ba\\.? ?335-1\\b", "Code des assurances, A335-1.", "article A. 335-1"),
  c("N10", "\\b(?:tables?|hypothèses?|marges?|provisions?|certifications?|suivis?|résultats?|écarts?) (?:n'est|ne sont|n'a|n'ont|ne semble|ne semblent|ne paraît|ne paraissent|ne reste|ne restent) (?:pas |plus |nullement |guère )?(?:été )?(?:jugée?s? |statistiquement )?(?:validée?s?|rejetée?s?|justes?|exactes?|adaptée?s?|appropriée?s?|adéquate?s?|pertinente?s?|prudente?s?|suffisante?s?|réalistes?|maintenue?s?|valables?|valides?|satisfaisante?s?|acceptables?|systématiques?|durables?|passagers?|provisoires?|temporaires?|significatifs?|conformes?)\\b", "L'écart n'est pas significatif.", "La table n'est plus adaptée."))
```

### 4.2 Contrôle par script [V]

R 4.3.3, package installé depuis `f8e0eb3`, hors plateforme de référence.

| Contrôle | Résultat |
|---|---|
| Exemples refusés par leur motif, sous `C.UTF-8` et sous `C` | 66 sur 66, dans les deux |
| Mentions du § 2 frappées, dans les deux locales | 0 sur 71 |
| Titres, contrôle avant le rendu, refus du rejeu et statut du X² frappés | 0 sur 31 |
| Textes déjà écrits par le moteur dans 23 objets `suivi` d'essai, constantes reprises comprises | 0 frappé sur 312 |
| Message de `table_ponderee_non_suivie`, levé réellement | 0 frappe |
| Mentions affichées dans un cas au moins | 71 sur 71 |
| États rencontrés : lignes, plafond, structure, tests, âges | 4/4, 3/3, 4/4, 6/6, 2/2 |
| Chaque état présent affiche sa mention, et elle seule | 23 cas sur 23, pour les cinq tables ; exception : `lignes/etat` = `produite`, sans mention |
| Partition de la fiche, comparée à `ORDRE_CHAMPS_FICHE_SUIVI` | 27 champs, chacun une fois |
| Listes d'états de cette note, comparées à celles du code | égales, pour les trois qui y sont des constantes |

Un document porte de 32 à 42 mentions, soit environ 1 400 à 2 200 mots.

**Limite.** Le document rendu n'existe pas encore : l'essai porte sur les textes, non sur le HTML. Le troisième niveau de (ad) reste à faire par `coder`.

### 4.3 Faux positifs possibles

| Source | Exemple | Conduite |
|---|---|---|
| Textes libres de l'utilisateur | `changement_selection` ou `statistiques_demandees` qui parle de « backtesting » ou de « rapport de suivi » | hors du test ; déclarations neutres dans les cas d'essai |
| Noms et sources reçus | table nommée « table prudente », fichier, segment, colonne | idem |
| Titres du rapport de **construction** | « validation de la table… » (N2), « degrés de liberté » (N8) | la liste ne vise que le rapport du suivi |
| Texte coupé par des balises | deux cellules voisines, une fois les balises remplacées par une espace | essayer ligne par ligne, comme le prévoit (ad) |
| Mes propres mentions, si on les retouche | « rapport annuel de suivi » (I22), « validation des provisions » (N2), « tient lieu de rapport » (N2) | écrire « document annuel de l'actuaire » ; relancer le contrôle à chaque retouche |

Mots voisins admis, vérifiés sans frappe : « maintien ou abandon de la certification », « caractère systématique d'un écart », « causes », « échéance », « table certifiée », « table homologuée ».

**Une liste ne détecte pas une paraphrase.** Toute mention nouvelle ou modifiée se relit.

## 5. Visa du message `table_ponderee_non_suivie`

> Suivi d'expérience : la table de la construction est pondérée par les montants, et le suivi compte des décès : le rapport des décès observés aux décès attendus pourrait s'écarter de 1 sans que la mortalité ait changé. L'outil ne produit pas cette comparaison pour cette table dans cette version ; la comparaison avec les données tirées de l'expérience reste à la charge de l'entreprise.

**Visé, sans modification.**

| Condition (ADR 0029, point 14.3) | Constat | Verdict |
|---|---|---|
| **(b)**, l'outil dit qu'il ne produit pas la comparaison | « L'outil ne produit pas cette comparaison pour cette table dans cette version » | **conforme** |
| **(b)**, la comparaison reste due par l'entreprise | « reste à la charge de l'entreprise » ; mots de l'art. 83 de la directive, qui charge bien l'entreprise, comme l'art. 264, § 1, du règlement délégué | **conforme** |
| **(b)**, ne pas créer d'obligation | la phrase ne dit ni « obligatoire », ni « annuelle » ; elle reste juste si la table ne sert pas à la meilleure estimation [H] | **conforme** |
| **(a)**, écart à E2.18 nommé dans la note de lecture et la documentation | E2.18 écrit toujours « n'importe quelle table » ; #664 ne cite pas ce cas ; le code du refus est absent de `docs/latex/doc_outil_tables.tex` [V] | **écart ouvert**, attendu à cette étape |

**Pour fermer (a)**, sans issue nouvelle :
- étape (6) de B78 : la section du suivi nomme le refus et l'écart à E2.18 ;
- #664 : ajouter à « À faire » : « nommer l'écart de M1307 : une table pondérée par les montants n'est pas suivie en v1 (refus `table_ponderee_non_suivie`), alors qu'E2.18 vise "n'importe quelle table" ». À accepter par le mainteneur.

Pour une table **importée**, le refus ne peut pas jouer. `table_importee` le dit.

## 6. Matrice de conformité

| Élément | Texte ou règle | Verdict |
|---|---|---|
| Titre | cahier des règles professionnelles, 1.5 : « rapport annuel de suivi » est le document de l'actuaire | **conforme** : titre distinct |
| Portée (P), sens, effet financier (F) | orientation 87 ; Lignes directrices, p. 39/40 | **conforme** |
| Meilleure estimation (B) et sources | directive, art. 48 et 83 ; règlement délégué, art. 264 et 272 ; notice, § 161 et 162 | **conforme** |
| Suivi d'une table certifiée | cahier des règles professionnelles, 1.4 et 1.5 ; rapport 2015, p. 17 et 18 | **conforme** aux versions lues ; leur actualité en 2026 est **[NV]** |
| Jugements laissés à leurs auteurs | mêmes textes ; directive, art. 83 et 84 | **conforme** |
| Dates et échéance | E3.8 ; durées du cahier (p. 99) non appliquées | **conforme** : aucune déduction |
| Table suivie après marge | directive, art. 83 : hypothèse réellement employée | **interprétation** LS5, lecture (b), déjà retenue (M1292) |
| Table embarquée sans décalage d'âge | A132-18, huitième alinéa ; A132-19 | **conforme** : la limite est dite |
| Table importée | E2.26 | **conforme** : jamais présentée comme homologuée |
| Cellules et lignes écartées | règlement délégué, art. 19, § 1, b) | **conforme** : décomptées ; leur justification revient à l'entreprise |
| Niveau, seuils | silence des textes lus | **conforme** : niveau déclaré, aucun seuil |
| Refus de la table pondérée | M1307, conditions (a) et (b) | (b) **conforme** ; (a) **écart ouvert** |

## 7. Points pour la suite

**Pour `actuary`** : un seul point. Confirmer `unite_non_determinee` (§ 1.3). S'il maintient le retrait, supprimer la clé du jeu final et noter que l'avertissement reste imprécis pour les signes et les suites.

**Dépend de #662** : la dernière phrase d'`intervalle_table_exacte`, et les autres cas de l'avis d'`actuary`, § 6.

**Pour `architect`** : reporter à (ac) les écarts du § 1.2 ; à (ad), 33 expressions au lieu de 26 ; à (y), la partition du § 2.16 ; à (u), le X² parmi les tests sensibles au niveau général. Confirmer la forme de `rejeu_2`.

**Pour le mainteneur** :
1. accepter le critère de #661 actualisé (§ 3.3) ;
2. accepter l'ajout à #664 (§ 5) ;
3. accepter la mention `certification`, dans son texte du § 2.2. Elle cite des règles professionnelles de 2004 et 2015, sans certitude qu'elles soient les dernières. *Recommandé* : oui ; la mention est datée, et ses sources disent que l'outil n'en sait pas plus.

**Limites.** Les règles professionnelles postérieures à 2015 n'ont pas été trouvées le 30/12/2026, ni recherchées de nouveau. La transposition française des art. 48 et 83 de la directive reste **[NV]** (#656) : aucune mention ne la cite. La simulation du § 1.3 porte sur une seule forme de portefeuille, à exposition fixe.

## 8. Scripts

Au bloc-notes de la session, non versés : `mentions_finales.R` (jeu à coder), `produire_finales.R` (textes de `regulatory`, corrections d'`actuary`, retouches), `controle_final.R`, `cas.R` (23 objets, fixtures de `tests/unitaires/test_suivi.R` à `f8e0eb3`), `unite.R` (§ 1.3 ; graines 41 261 001 à 41 261 012, hors dépôt), `ecrire_note.R`. Commandes : `LC_ALL=C.UTF-8 Rscript controle_final.R cas` ; `LC_ALL=C Rscript controle_final.R`.
