# Examen de fond de l'ADR 0027 : tables pondérées par les montants (B72, étape (0″))

> *Rapport de l'agent `actuary-approfondi` (IA), rendu le 23 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629), versé tel quel par la session. Porte sur l'ADR 0027 à `b882029` ; ses corrections C1 à C15 sont portées dans le texte actuel de l'ADR. Scripts cités restés hors du dépôt. Le projet d'issue du § 4 n'était pas créé à la date du rapport.*


Marques : **[V]** vérifié (mesure exécutée ou texte lu), **[D]** démontré ici, **[H]** hypothèse, **[NV]** non vérifié.
Mesures : R 4.3.3, moteur à `499d5a3` (bibliothèque `lib0` de l'architecte, sources par `git archive`), hors plateforme de référence. Dépôt non modifié par moi.

## 0. Verdict : **visa sous corrections**

Aucune formule ni aucun choix de forme n'est à reprendre. Les onze points sont tranchés. Quinze corrections de texte sont au § 2.

**Quatre sont à porter avant l'acceptation :**
- **C1** : le dernier palier se lit **avant** le bornage à la période. La lecture littérale du point 6.4 perd des décès.
- **C2** : le montant est converti en `double` avant toute somme. Une colonne `integer` donne sinon `NA`.
- **C3** : la liste des tolérances est incomplète, et les paliers n'y figurent pas.
- **C4** : « Montant au décès » est ambigu dans `CONTEXT.md`.

**Point 11 : défaut confirmé, antérieur à B72.** Le projet d'issue est au § 4.

## 1. Les onze points

### 1. Dernier palier = règle W_h : oui, dans tous les cas, si on lit le palier non borné

**Démonstration [D].** Soit une tête dont le décès est compté le jour s, avec début ≤ s < B.
1. Le premier décès s_d vérifie s_d ≤ s < B. Après le refus ou l'exclusion de `tete_observee_apres_deces`, aucune ligne conservée ne finit après s_d. Donc s = s_d, et c'est la plus grande fin de la tête.
2. Toute ligne de fin s est dans une même composante K, la dernière. Après une ligne de fin s, une ligne ne peut ouvrir une composante que si son entrée dépasse s, ce qui est exclu.
3. **K de durée positive.** Soit t la dernière borne avant s. Le dernier palier [t, s) porte les lignes d'entrée ≤ t et de fin s. Toute entrée < s d'une ligne de K est une borne, donc ≤ t. C'est exactement A_h = {entrée < s ≤ fin}.
4. **K de durée nulle.** Toutes ses lignes ont entrée = fin = s, et A_h est vide. Le palier unique est le repli {entrée = s}.

Un motif de ligne exclu ne casse pas l'argument : les lignes conservées sont un sous-ensemble des lignes évaluées. C'est vrai aussi sous le point 4.4.

**Tirage aléatoire [V]** (`a1_dernier_palier.R`) : 6 graines, 18 000 têtes, 40 891 lignes, 1 à 5 contrats, délai de 30 jours, `tete_observee_apres_deces` exclu par règle (4 024 lignes écartées). La règle directe est écrite sans le moteur et refait l'exclusion.

| Grandeur | Résultat |
|---|---|
| Décès comptés, moteur / règle directe | 8 965 / 8 965, mêmes têtes |
| Écarts sur W_h | **0** |
| Décès où plusieurs contrats comptent | 1 672 |
| Repli (aucun contrat en vigueur juste avant) | 3 520 |
| Une ligne entre et sort le jour du décès | 3 850 |
| Décès où la règle à bornes fermées serait fausse | 330 |
| Jours pondérés et w_M, contre un balayage jour par jour | identiques |

**Contre-exemple à la lettre du point 6.4 [V].** Il borne les paliers à la période, puis 6.5 prend « le dernier palier ». Sur les paliers bornés, 3 648 décès sur 8 965 perdent leur montant : décès du premier jour de la période (855) et observations de durée nulle. On aurait D = 1 et D^w = 0. Le prototype de l'architecte lit le palier non borné : il est juste, c'est le texte qui ne le dit pas (**C1**).

### 2. Somme des carrés par observation = par tête : oui

- **[D]** Une seule observation par tête se ferme par le décès compté (étapes 1 et 2). **[V]** Aucun doublon de tête sur 8 965 événements ; sommes des carrés égales.
- Chaque tête n'a qu'un événement, donc une seule cellule. V̂ s'ajoute donc aussi sur une plage d'âges, une année ou un segment (point 13.1 de l'ADR) **[D]**.
- **Limite** : vrai sous l'unité tête. Sans `id_tete`, c'est par contrat, et le point 6.6 le dit.

### 3. `montant_maximal` = 0 sans tête exposée ni décédée : oui, 0 plutôt que `NA`

- **[D]** Les montants conservés sont strictement positifs. Donc 0 équivaut à « aucune exposition et aucun événement » : la valeur n'est pas ambiguë.
- **[D]** 0 est l'élément neutre du maximum sur les nombres positifs. En B73, le maximum d'une plage est exact sans traitement particulier. `NA` se propagerait, et l'écarter par `na.rm` masquerait un vrai défaut.
- Le 0 ne produit jamais de borne : la cellule est dans l'état `exposition_nulle`.
- À tester : `montant_maximal == 0` si et seulement si `exposition_jours == 0` et `evenements == 0`.

### 4. `concentration_montant` et `deces_effectifs` à `NA` sans décès : oui

- Les deux divisent par V̂ = 0 : 0/0 et w²/0. Écrire `NA_real_` explicitement, car le calcul direct donne `NaN` ou `Inf`.
- **Risque de lecture** : `NA` peut passer pour « rien à signaler », alors que c'est le cas le moins favorable. Le rapport doit écrire « non défini : aucun décès dans la cellule » (**C7**).
- Sous `evenement_sans_exposition`, les deux grandeurs restent définies.
- Invariants offerts au test **[D]**, **[V]** (30 cellules) : 1 ≤ décès effectifs ≤ D ; concentration ≥ 1/D ; concentration × décès effectifs ≥ 1.

### 5. Partage des trois motifs : accepté, à écrire en clair

| Valeur | Motif(s) **[V]** |
|---|---|
| `NA`, `NaN` | `montant_manquant` |
| `+Inf` | `montant_non_fini` |
| `-Inf` | `montant_non_fini` **et** `montant_non_positif` |
| 0, négatif | `montant_non_positif` |

`NaN` va avec « manquant », comme pour les agrégats. Le double motif de `-Inf` suit la règle « tous les motifs, sans court-circuit ». Conséquence : l'avertissement `exclusion_montant` compte des lignes **distinctes** (**C9**).

### 6. Pas de motifs propres pour agrégats et stocks : acceptable

- **[V]** Message obtenu : « Rôle déclaré que la recette « agregats » n'emploie pas : « montant » (colonne « m », employé par la recette « lignes_dates_completes ») ; l'ignorer changerait le sens du résultat, la construction est refusée. » Il nomme le rôle, la recette et la voie de sortie.
- **Le vrai danger est ailleurs, et un motif propre ne l'éviterait pas.** Des montants placés dans les rôles `evenements` et `exposition_centrale` sont admis. **[V]** À même taux (0,0167), l'intervalle « exact » passe de [0,0141 ; 0,0196] à [0,01658 ; 0,01675] quand l'unité monétaire est divisée par 1 000.
- L'hypothèse `evenements_transition` dit déjà « nombres d'unités non pondérés (E2.8) ». La documentation doit y joindre cet avertissement (**C8**).

### 7. Motifs et textes

**Noms des motifs : visés.** Réserve pour B73 : `positionnement_pondere` désignera seulement `brass` et `glm_reference`, alors que `smr` sera admis. Préférer `positionnement_modele_pondere`, à arrêter à son plan.

**Une phrase de l'ADR est inexacte** : `ponderation_etape_non_admise` serait « le motif d'une étape dont la forme pondérée n'est pas spécifiée ». Le positionnement, la fermeture et la validation le sont ; ils ne sont pas encore codés (**C10**).

**Textes déjà rendus par l'avis (0′), revisés :**
- § 1 (transition du contrat) : visé.
- § 8 (`exclusion_montant`) : visé.
- § 9 (montant à la sortie) : visé. Chiffres remesurés **[V]** : 0,7964 et 1,2924, soit −20 % et +29 %.

**Raisons des refus d'admission** (à la suite de « Rôle « montant » : ») :

| Motif | Texte |
|---|---|
| `ponderation_etape_non_admise` | « l'étape « %s » n'est pas prise en charge sous ce rôle dans cette version du moteur : sa forme pondérée par les montants n'est pas mise en œuvre ; retirer l'étape du plan, ou construire sans le rôle « montant ». » |
| `binomial_pondere` | « l'estimateur « binomial » est refusé : l'intervalle d'un taux binomial pondéré par les montants n'est pas spécifié ; retenir « poisson ». » |
| `kaplan_meier_pondere` | « l'estimateur « kaplan_meier » est refusé : sa variance est établie sur des décomptes et ne vaut pas pour une survie pondérée par les montants ; retenir « poisson ». » |
| `lissage_pondere` | « l'étape « lissage » est refusée : sous wh_poisson, la vraisemblance et le choix du paramètre de lissage portent sur des décomptes et dépendraient de l'unité monétaire ; wh_quadratique exige l'estimateur binomial, refusé sous ce rôle. » |
| `positionnement_pondere` | « la méthode « %s » est refusée : son inférence repose sur la vraisemblance de Poisson de décomptes, qui ne vaut pas pour des montants ; retenir « smr ». » |
| `kannisto_k2_pondere` | « la méthode « kannisto_k2 » est refusée, comme méthode et comme variante : elle maximise une vraisemblance de Poisson de décomptes, qui ne vaut pas pour des montants. » |
| `table_unique_ponderee` | « l'étape « table_unique » est refusée : la forme pondérée par les montants de la table unique et de sa structure par sexe, fondée sur des décomptes, n'est pas spécifiée. » |
| `homogeneite_ponderee` | « l'étape « homogeneite » est refusée : la loi de ses statistiques est établie sur des décomptes ; faire le test par une construction sans le rôle « montant ». » |
| `importance_exclusions_ponderee` | « l'étape « importance_exclusions » est refusée : la mesure en montants du poids des exclusions n'est pas spécifiée ; la faire par une construction sans le rôle « montant ». » *Remplacé le 24/12/2026 : voir l'ADR 0027, point 3.* |

**Définition du montant (point 5.3)** :
- `definition_montant_invalide` : « La définition du montant (definition_montant) doit être une liste nommée de trois chaînes uniques, sans autre attribut : nature (texte non vide), date_mesure (constant, entree_contrat ou debut_observation) et reassurance (brut ou net). »
- `date_mesure_inconnue` : « Date de mesure du montant inconnue : « %s » (valeurs admises : constant, entree_contrat, debut_observation). »
- `definition_montant_manquante` : « Le rôle « montant » est déclaré : le plan doit porter le champ definition_montant (nature, date_mesure, reassurance) ; aucune valeur par défaut. »
- `definition_montant_inattendue` : « Le plan porte le champ definition_montant alors que le rôle « montant » n'est pas déclaré : la construction ne serait pas pondérée. »

**Autres textes** :
- `ponderation_unite_contrat` : « Rôle « montant » sans identifiant de tête : les carrés des montants sont sommés par contrat. Si une tête a plusieurs contrats, la variance des événements pondérés est sous-estimée et les intervalles sont trop étroits ; le plus grand montant d'une cellule est celui d'un contrat, non d'une tête. »
- `poisson_pondere_evenement_sans_exposition` : « Poisson pondéré par les montants : %d cellule(s) à exposition pondérée nulle qui comptent %d événement(s) : taux et bornes non définis (NA, état evenement_sans_exposition). »
- `ponderation_hors_plage` : « Total de « %s » hors de la plage de calcul du moteur ; vérifier la colonne du rôle « montant » et son unité ; la construction est refusée. »
- `validation_ponderee_sans_tirage` : « Étape validation sous le rôle « montant » : aucun test n'est défini sur des montants et aucun tirage n'est effectué. Les paramètres replications et graine, exigés par la forme du plan, sont sans effet sur les résultats. Les tests relèvent d'une construction sans le rôle « montant » sur les mêmes données. »

**Hypothèses déclarées (point 9)**, statut `STATUT_HYPOTHESE_DECLAREE` :

| Code | Énoncé | Nature |
|---|---|---|
| `definition_montant` | « montant déclaré : « %s », %s de réassurance ; la table ne vaut que pour cette définition » | hypothèse de données |
| `date_mesure_montant` | « montant mesuré : %s ; donc connu au plus tard au début de l'exposition, condition sans laquelle le taux pondéré est biaisé » | hypothèse de données |
| `montant_tenu_constant` | « un montant par contrat, tenu constant dans le calcul sur toute la durée du contrat, même si le montant réel varie ensuite » | convention |
| `montants_par_tete` | « montants des contrats en vigueur d'une même tête sommés ; au décès, contrats en vigueur juste avant » ; sans `id_tete` : « montants pris contrat par contrat, non sommés par tête » | convention |

### 8. Paliers voisins de même montant non réunis : sans effet

- **[D]** D^w et V̂ ne lisent que le dernier palier ; le maximum est inchangé ; les jours pondérés s'ajoutent. L'écart ne peut être que d'arrondi, couvert par 1e-12.
- Seul le **nombre de paliers** change. Le diagnostic ne doit pas se lire comme un nombre de changements de montant.

### 9. Classes de tolérance : 1e-12 visé, liste à compléter

**[V]** (`a9_tolerances.R`) 104 310 lignes, montants log-normaux σ = 2, 4 123 décès, 4 permutations des lignes : écart relatif maximal **1,3e-14** sur les grandeurs de l'ADR et les bornes, soit une marge d'environ 75.

| Grandeur | Écart maximal |
|---|---|
| Jours pondérés ; E^w | 1,1e-14 ; 1,3e-14 |
| D^w ; V̂ ; w_M | 1,0e-15 ; 8,5e-16 ; 0 |
| Taux et quatre bornes | 1,2e-14 |
| Concentration ; décès effectifs | 9,3e-16 ; 2,1e-15 |

**Trois manques (C3)**
- `exposition_centrale_ponderee`, `concentration_montant`, `deces_effectifs` et les totaux des diagnostics ne sont pas listés. Un double sans classe est un échec (ADR 0009, point 3.4).
- `resultat$paliers` n'est pas traité. Il doit entrer dans `RESUMES_PAR_EMPREINTE`, comme `observations`, sinon R32 recopierait tous les paliers.
- Une empreinte se compare au bit. Les montants de R32 doivent donc être **entiers**, pour que les sommes par palier soient exactes sur toute plateforme.

### 10. `replications` et graine sans effet : acceptable pour un certificateur, sous quatre conditions

**L'ADR cite les mauvais précédents. Il en existe un direct [V]** : sous `ajustee_hors_outil`, `validation` exige déjà `replications` et la graine sans rien tirer. J'obtiens `tirages_effectues = 0`, des statistiques `identical()` sous les graines 1 et 2, et un refus sans graine. La règle est écrite à l'ADR 0015, point 7.2 : le caractère aléatoire est une constante de l'étape, et un nombre de réplications nul n'est pas admis. L'écart déclaré est donc plus petit que ne le dit le point 13.3.

Conditions (**C6**) :
1. `monte_carlo$tirages_effectues` vaut `0L` et reste restitué.
2. Chaque test non calculé garde sa ligne avec un état nommé ; il ne disparaît pas.
3. L'avertissement et une mention de la section `validation` le disent. La fiche affichera « graine du plan » (`graine_mention`), ce qui laisse croire à un tirage si rien ne le corrige.
4. La mention renvoie à une construction non pondérée pour les tests. Une table pondérée seule n'est pas testée : c'est ce point, plus que la graine, que le certificateur relèvera.

### 11. Tête exposée après son décès : la règle est voulue, le silence est un défaut

**Fait [V]** (`a11_deces_exclu.R`). Une tête a un contrat clos par un décès le 01/03/2021 et un second en cours.
- Sans autre défaut : refus `tete_observee_apres_deces`.
- Si la ligne du décès porte aussi `segment_manquant`, exclu par règle : la construction passe. La tête compte **deux ans pleins d'exposition et aucun décès**, sans aucun avertissement.

**Décisions antérieures [V]**
- L'évaluation sur les seules lignes sans motif de ligne est voulue : spécification de #11 (« le rapport est ainsi complet en un seul passage ») et test de `test_donnees.R`.
- L'exclusion du contrat seul est voulue : documentation, et M1159 pour les stocks.
- Le masquage est connu, mais ailleurs : la garde d'`importance_exclusions` est faite pour « un motif de tête que les exclusions masquaient (par exemple une observation après décès) ». Dans mon essai, cette étape rend bien `tete_indeterminee_apres_reintegration`. Elle est facultative, et **refusée sous le rôle `montant`**.
- Aucune décision trouvée n'accepte ce masquage à l'étape `donnees`. #459 traite un autre sujet (biais des motifs de ligne).

**Pourquoi c'est un défaut**
- E2.4 veut qu'une observation postérieure au décès entraîne le refus des lignes de la tête.
- La documentation affirme que « les lignes conservées n'en dépendent pas ». C'est faux pour les **autres** lignes de la tête.
- Le biais est toujours à la baisse : un décès perdu, de l'exposition ajoutée **[D]**.

**Pour B72** : le point 4.4 de l'ADR est la bonne réponse pour les motifs de montant. Il est nécessaire **[V]** : le prototype sans 4.4 reproduit le défaut avec un montant remis à zéro au décès. Les autres motifs de ligne relèvent de l'issue du § 4, hors périmètre de B72.

## 2. Corrections exactes

**C1, ADR point 6.5.**
- Ancien : « Le montant d'un événement est celui du **dernier palier de son observation**. Avec les refus en vigueur, c'est la règle de l'avis (0′), § 2 : »
- Nouveau : « Le montant d'un événement est celui du **dernier palier de son observation, lu dans `resultat$paliers` avant tout bornage à la période** : un décès du premier jour de la période, ou d'une observation de durée nulle, est compté sans qu'aucun palier borné n'existe. Avec les refus en vigueur, c'est la règle de l'avis (0′), § 2 : »
- Remplacer aussi « équivalence générale à confirmer par `actuary`, point F » par « équivalence générale démontrée par `actuary`, et vérifiée sur 8 965 décès simulés, le 23/12/2026 ».
- Amendement de #626, critère 2 bis, ajouter : « et un décès le premier jour de la période : D = 1 et D^w = montant de la tête ».

**C2, point 6.2.** Ajouter une puce : « la colonne du rôle est convertie en `double` avant toute somme : une colonne `integer` est admise, et sa somme par `rowsum()` déborderait en `NA` ». **[V]** Deux montants de 2·10⁹ donnent `NA`. Test : colonne `integer` dont une somme dépasse 2 147 483 647.

**C3, point 11.2.**
- Ancien : « proposition : `exposition_jours_ponderee`, `evenements_ponderes`, `somme_carres_montants` et `montant_maximal` comme `exposition_centrale` (1e-12), les taux et bornes pondérés comme ceux de `poisson` (1e-12). »
- Nouveau : « avis d'`actuary` du 23/12/2026 : 1e-12 pour les cinq colonnes du point 7.1, dans la table d'exposition et là où `poisson_pondere` les recopie, pour les totaux `exposition_jours_ponderee` et `evenements_ponderes` des diagnostics, et pour toutes les colonnes `double` de `poisson_pondere`, `concentration_montant` et `deces_effectifs` compris (écart maximal mesuré sous permutation des lignes : 1,3e-14). `paliers` entre dans `RESUMES_PAR_EMPREINTE` ; les montants de R32 sont entiers, pour que cette empreinte ne dépende pas de la plateforme. »

**C4, `CONTEXT.md`, « Montant au décès ».**
- Ancien : « n'y entre que si la tête n'avait aucun contrat en vigueur avant ce jour. »
- Nouveau : « n'y entre que si la tête n'avait aucun contrat en vigueur juste avant ce jour (un contrat clos plus tôt ne compte pas). »

**C5, `CONTEXT.md`, « Montant ».**
- Ancien : « un par ligne, constant sur la durée du contrat, strictement positif »
- Nouveau : « un par ligne, tenu constant dans le calcul sur la durée du contrat, strictement positif »
- Raison : les modalités `entree_contrat` et `debut_observation` admettent un montant réel qui varie ensuite. Même changement au point 9 de l'ADR.

**C6, point 13.3.**
- Ancien : « Précédents : une règle d'exclusion sans objet sous les rôles déclarés est un avertissement, non un refus (#404) ; `niveau` de `table_unique` sans le rôle `sexe` (M810). »
- Nouveau : « Précédent direct : sous `relation_table = ajustee_hors_outil`, `validation` exige `replications` et la graine et n'effectue aucun tirage (`tirages_effectues = 0`), parce que le caractère aléatoire est une constante de l'étape (ADR 0015, point 7.2) ; voir aussi #404 et M810. `tirages_effectues` vaut `0L` ; chaque test non calculé garde sa ligne, avec un état nommé ; la mention du rapport renvoie à une construction non pondérée pour les tests. »

**C7, point 8.2.**
- Ancien : « Les deux dernières colonnes valent `NA` sans décès. »
- Nouveau : « `concentration_montant` et `deces_effectifs` valent `NA_real_` (jamais `NaN` ni `Inf`) sans décès ; le rapport écrit « non défini : aucun décès dans la cellule ». »

**C8, point 1.3.** Ajouter en fin : « La documentation dit aussi que des sommes de montants placées dans les rôles `evenements` et `exposition_centrale` des agrégats sont admises sans alerte, et que l'intervalle dit exact y dépend de l'unité monétaire. »

**C9, point 4.1.** Remplacer la dernière phrase par : « Partage : `NA` et `NaN`, manquant ; `+Inf` et `-Inf`, non fini ; valeur au plus nulle, `-Inf` compris, non positif (motifs non exclusifs, comme pour les agrégats). L'avertissement `exclusion_montant` compte des lignes distinctes. »

**C10, point 3.2.** Remplacer « dont la forme pondérée n'est pas spécifiée dans la version du moteur » par « dont la forme pondérée n'est pas mise en œuvre dans la version du moteur ».

**C11, point 7.1.** Remplacer « même somme, en unité de `exposition_centrale` » par « Σ montant du palier × durée du palier dans la cellule, la durée étant en unité de `exposition_centrale` ».

**C12, point 7.2 (mineur).** Ajouter : « ou si une cellule qui compte un événement a une somme des carrés inférieure à `.Machine$double.xmin`, ou un carré de (D^w + w_M) non fini ». **[V]** À une échelle de 1e-170 par exemple, V̂ s'annule et les bornes sont `NaN` sous l'état `defini`.

**C13, point 11.3 (iv).** Remplacer « somme des jours des paliers » par « somme des jours des paliers bornés à la période ». Ajouter les invariants des points 3 et 4 ci-dessus.

**C14, annotation d'E2.8.** Remplacer « Les carrés sont sommés par tête. » par « Les carrés sont sommés par tête, ou par contrat si aucun identifiant de tête n'est déclaré, ce qu'un avertissement dit. »

**C15, point 3.4 (recommandé, non bloquant).** La complétude ne couvre que les paramètres `character`. Un paramètre logique ajouté plus tard serait admis en silence. Étendre les lignes `valeur` au type `logical` (aujourd'hui `par_annee` seul, admis), ou figer dans le test la liste des paramètres d'un autre type.

## 3. Choix A à F

- **A. Rôle facultatif : oui.** La pondération change la grandeur estimée, pas la façon dont l'exposition se déduit des lignes.
- **B. Option (A), 27 références : oui.** Je vise dans son principe ce changement de structure sans aucun nombre d'estimation, sous réserve du tableau avant / après produit sur la CI.
- **C. Constante centrale fermée : oui, le point le plus utile au fond.** Une méthode de décomptes admise par oubli donnerait des intervalles faux d'apparence normale.
- **D. Refus existant : oui**, avec C8.
- **E. Oui aux deux**, avec C6. La table finale doit dire seule qu'elle est pondérée.
- **F. Rendu** par le présent examen.

**Écart aux décisions M1181 à M1196 : aucun trouvé.** Les écarts à la spécification (motifs d'agrégats et de stocks, version de la fiche) sont déclarés et justifiés.

## 4. Projet d'issue (non créée ; accord du mainteneur requis)

**Titre** : donnees : une tête reste exposée après son décès, sans avertissement, quand la ligne du décès est exclue pour un autre motif de ligne

**Libellés** : `bug`, `needs-triage`

**Corps**

> *Rédigé par l'agent actuary (IA).*
>
> **Constat** (mesuré à `499d5a3`, recette des lignes). Une tête a un contrat clos par un décès le 01/03/2021 et un second contrat en cours. Seule, cette incohérence est refusée (`tete_observee_apres_deces`). Si la ligne du décès porte aussi un motif de ligne exclu par règle (`segment_manquant`), la construction passe : la tête compte toute la période en exposition, aucun décès, et aucun avertissement ne le dit.
>
> **Cause.** `evaluer_motifs()` évalue les motifs de tête sur les seules lignes sans motif de ligne (spécification de #11). Le décès de la ligne exclue n'est donc plus vu.
>
> **Pourquoi c'est un défaut.** E2.4 : une observation postérieure au décès entraîne le refus des lignes de la tête. Le taux est biaisé à la baisse : un décès perdu, de l'exposition ajoutée. La documentation (« Contrôles des données », « motifs de tête ») écrit à tort que les lignes conservées n'en dépendent pas. L'étape `importance_exclusions` peut le révéler (`tete_indeterminee_apres_reintegration`), mais elle est facultative, et refusée sous le rôle `montant`.
>
> **Solutions.** (a) *Recommandée* : évaluer `tete_observee_apres_deces` aussi sur les lignes dont l'identifiant de tête, les dates et la cause sont valides, quel que soit leur autre motif de ligne ; une exclusion déclarée de ce motif écarte alors la tête. Même principe que l'ADR 0027, point 4.4, pour les motifs de montant. (b) Ne rien refuser, mais relever et avertir. (c) Documenter seulement.
>
> **À établir** : la liste des motifs qui laissent la date du décès lisible ; le cas des stocks successifs sous deux identifiants (M1159), non mesuré.
>
> **Critères.** (1) L'exemple ci-dessus est refusé ; avec `tete_observee_apres_deces` exclu, la tête entière est écartée. (2) Un décès dont la date n'est pas valide (`sortie_manquante`, `sortie_avant_entree`) n'est pas employé. (3) Phrase de la documentation corrigée. (4) R1 à R31 : écarts nommés et expliqués, ou aucun.
>
> **Effet sur les résultats** : une construction aujourd'hui admise peut être refusée. Effet sur les références à exclusions : non mesuré.
>
> **Voir aussi** : #459, #400, #69, #11.

## 5. Limites

- Le tirage du point 1 vaut pour l'unité tête, sans segmentation ni `par_annee`, et pour le prototype de l'architecte, non pour le code à venir. La démonstration, elle, ne dépend pas de la mise en œuvre.
- Tolérances mesurées à 10⁵ lignes. À 5·10⁶ lignes, 1e-12 est attendu, non mesuré **[H]**.
- Corps de #626 et #627 lus seulement par les amendements de l'annexe : les fichiers JSON de l'architecte sont vides ou illisibles. Les anciens textes que ces amendements remplacent ne sont pas contrôlés **[NV]**.
- Décompte des 27 références, temps et mémoire : repris de l'architecte, non refaits.
- Recherche de décisions antérieures (point 11) : ADR, feuille de route, documentation, issues par mots-clés, commentaires de #11, #69, #190, #400, #404 et #459. Une décision formulée autrement a pu m'échapper.

Scripts : `/tmp/claude-0/s/865431576882/scratchpad/actuary27/s/` (`a1_dernier_palier.R`, `a5.R`, `a7.R`, `a9_tolerances.R`, `a10.R`, `a11_deces_exclu.R`, `a44.R`).

## Retour

- **Statut** : `complet` sur les onze points.
- **Résultat** : visa sous corrections. C1 à C4 avant l'acceptation ; C5 à C14 dans le même passage ; C15 recommandée.
- **Preuves**
  - *Vérifiées ou démontrées* : points 1 à 5 et 8 à 11 ; message et danger du point 6 ; chiffres du refus « montant à la sortie ».
  - *Hypothèse* : tenue de 1e-12 à 5·10⁶ lignes.
  - *Non vérifié* : point 11 sous les stocks, et son effet sur les références.
- **Informations manquantes** : corps actuels de #626 et #627. L'article de Fay et Feuer (1997) n'est toujours pas lu ; il n'est pas nécessaire à l'ADR.
- **Décisions non résolues** (mainteneur) : acceptation de l'ADR avec les choix A à E ; création de l'issue du § 4 et choix entre ses solutions.
- **Critères déclenchés** : changement de résultat annoncé (27 références en structure, visa de principe donné) ; divergence entre la documentation et le code (point 11). Aucun désaccord avec un ADR accepté.
- **Prochaine action recommandée** : `architect` porte C1 à C15 dans l'ADR et ses annexes, puis la session le soumet au mainteneur avec la question de l'issue du § 4.
