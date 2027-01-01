# Rapport figé du suivi d'expérience : avis de fond sur les textes (#661, étape (5) de B78)

> *Rédigé par l'agent actuary-approfondi (IA), le 31 décembre 2026, avant tout code de l'étape (5).*

> *Note de versement (31/12/2026, session principale)* : après relecture croisée, l'auteur de cet avis a retiré la correction 21 : `unite_non_determinee` reste, en version courte. Le jeu final compte donc quatre retraits et 71 clés ; les § 0, 4 et 8 se lisent avec cette réserve. Texte final de `certification` et des autres mentions : `2026-12-31-suivi-experience-rapport-textes-regulatory.md`. `textes.md`, cité ici, désigne la première version de cette note (75 mentions).

**Objet.** Juger les 75 mentions proposées par `regulatory-approfondi` (`textes.md`), répondre à ses six points, valider la partition de la fiche et les six clés ajoutées.

**État lu.** Dépôt à `4990690` ; code installé de `f8e0eb3` ; R 4.3.3, hors plateforme de référence. Aucun fichier du dépôt modifié.

**Statuts.** **[V]** vérifié ce jour (code, source ou commande). **[D]** dérivation donnée ici. **[S]** constat de simulation de ce jour, erreur Monte-Carlo donnée. **[NV]** non vérifié.

## 0. Conclusions

1. **Verdict : validé avec corrections.** 46 mentions sont validées sans changement, 24 changent de texte, 5 sont retirées. Restent 70 clés.
2. **Trois erreurs de fond à corriger avant le code** :
   - le X² réagit lui aussi au niveau général, et le texte ne le dit que des signes et des suites. L'erreur vient de ma spécification ; elle est aussi dans un statut déjà codé (correction 30) ;
   - en unité contrat, le sens de l'erreur des tests des signes et des suites n'est pas établi, alors que le texte l'affirme ;
   - le plafond d'intervalles est une moyenne, que le nombre constaté dépasse dans plus de 30 % des suivis d'une table vraie.
3. **Les 75 mentions pèsent surtout par répétition.** Un document passe de 34 à 46 mentions à 31 à 41. Le nombre de mots change peu (1 418 à 2 088 avant, 1 319 à 2 123 après), car les retraits financent les précisions qui manquaient.
4. **Partition de la fiche : validée avec une correction.** `tables_reference` et `construction_suivie` passent de « rejeu » à « calculé » (§ 5).
5. **Six clés ajoutées : validées**, dont `certification` avec un texte corrigé.
6. **Un seul texte dépend vraiment de #662** : la dernière phrase d'`intervalle_table_exacte`. Il peut être codé maintenant (§ 6).

## 1. Méthode

- Mentions lues contre la spécification du 30/12/2026, l'ADR 0029 (points 6 à 14 ; seconde annotation), le code de `R/validation.R` et les objets d'essai de `cas.R`.
- Textes corrigés passés aux 33 motifs de `regulatory` : aucune frappe, sous `C.UTF-8` et sous `C` [V].
- Sources relues pour `certification` : cahier des règles professionnelles, p. 98 et 99 ; rapport 2015, p. 17 et 18 [V]. Lignes directrices, p. 39/40 et 7/40, pour le sens du rapport et la structure [V].

## 2. Mesures à l'appui [S]

Décès de Poisson, exposition fixe, 60 âges, seuil 5 %. Mesures 1 et 2 : 2 000 jeux, 199 réplications ; erreur Monte-Carlo ± 0,5 point près de 5 %, 1,1 au plus. Les p sont recalculées hors du moteur et recoupées avec `tests_suivi()` sur un jeu.

**Mesure 1. Table connue, mortalité égale à la table multipliée par un même facteur.** Rejets, en %.

| Attendus | Facteur | X² | Signes | Suites | Un au moins des trois | Intervalle global exclut 1 |
|---|---|---|---|---|---|---|
| 150 | 1 | 5,1 | 3,6 | 3,3 | 11,5 | 4,0 |
| 150 | 1,1 | 14,0 | 11,8 | 3,1 | 25,2 | 24,4 |
| 150 | 1,3 | 53,6 | 64,6 | 9,0 | 79,4 | 92,8 |
| 1 000 | 1 | 5,7 | 3,6 | 4,1 | 12,6 | 5,1 |
| 1 000 | 1,1 | **36,4** | 51,5 | **12,3** | 68,0 | 87,0 |
| 1 000 | 1,3 | 100 | 100 | 93,9 | 100 | 100 |

**Mesure 2. Table estimée, mortalité inchangée.** Rejets, en %. « Coefficient » : un facteur estimé. « Droite » : deux paramètres (niveau et pente selon l'âge).

| Décès construction / suivi | Table | X² | Signes | Suites | Intervalle global |
|---|---|---|---|---|---|
| 1 000 / 1 000 | coefficient | 5,6 | 10,3 | 4,2 | 17,8 |
| 1 000 / 1 000 | droite | 8,8 | 8,9 | 6,0 | 16,8 |
| 5 000 / 1 000 | coefficient | 5,7 | 4,9 | 4,2 | 7,0 |
| 5 000 / 1 000 | droite | 5,1 | 4,4 | 4,8 | 7,9 |
| 150 / 150 | coefficient | 7,0 | 10,0 | 5,3 | 16,6 |
| 150 / 150 | droite | 8,0 | 8,1 | 5,5 | 14,8 |

L'intervalle est donc le plus touché, puis les signes et le X² ; pour les suites, aucun excès n'est établi. D'où « les tests **peuvent** ».

**Mesure 3. Table vraie, 30 intervalles** (2 sexes, 5 années, 4 tranches, regroupements du moteur hors état de l'âge), plafond 1,5 ; 20 000 jeux, erreur 0,4 point au plus.

| Attendus | Nombre moyen qui excluent 1 | Nombre supérieur au plafond | Au moins le double du plafond |
|---|---|---|---|
| 150 | 1,18 | 31 % | 15 % |
| 1 000 | 1,37 | 36 % | 19 % |
| 10 000 | 1,43 | 38 % | 20 % |

*Portée* : ordres de grandeur sur une seule forme de portefeuille ; aucun de ces chiffres n'entre dans le rapport.

## 3. Corrections

Le texte cité remplace le texte en entier. Une mention retirée n'a pas de texte.

### 3.1 Corrections de fond

**1. `tests_produite`** — corrigée (corrige aussi ma propre phrase)

Le texte n'attribue qu'aux signes et aux suites la sensibilité au niveau général. Le X² y est sensible aussi, plus que les suites à 10 % d'écart : 36 % de rejets contre 12 % (§ 2, mesure 1). « Peut atteindre 3 α » se lit comme une valeur atteinte ; c'est une borne, et la mesure donne 11,5 à 12,6 % pour α = 5 %. S'y ajoute qu'une grande p n'établit rien.

> État produite. Les tests des signes, des suites et du X² portent sur la table que nomme suivi/parametres/table_testee, toutes années réunies ; leurs p viennent d'une simulation de Monte-Carlo sous l'hypothèse testée. Une grande valeur de p n'établit pas cette hypothèse. Les trois tests portent sur les mêmes décès et ne sont pas indépendants. Si chacun est lu au seuil α, la probabilité qu'un au moins donne une p inférieure ou égale à α peut dépasser α, sans dépasser 3 α, sous l'hypothèse testée. Tous trois réagissent aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui. L'outil ne propose aucun seuil.

**2. `unite_contrat`** — corrigée ; **désaccord de fond avec `regulatory`**

Le texte dit que « les tests » signalent trop souvent un écart quand les attendus sont nombreux. C'est établi pour les intervalles et le X², non pour les signes et les suites : la mention `validation_unite_contrat` du dépôt (`R/rapport.R`) dit ce sens « non établi, à tout attendu ». Le facteur de sur-dispersion peut rester absent : il n'est pas calculable ici.

> Unité d'observation : contrat, sans identifiant de tête. Un décès compte une fois par contrat, et les décès des contrats d'une même tête ne sont pas indépendants. Quand les décès attendus sont nombreux, les intervalles et le test du X², s'ils sont produits, signalent alors trop souvent un écart. Quand ils sont peu nombreux, et dans tous les cas pour les tests des signes et des suites, le sens de l'erreur n'est pas établi. L'effet ne se mesure pas sans identifiant de tête.

**3. `intervalle_table_exacte`** — complétée

Deux messages manquent. (a) Un intervalle qui contient 1 n'établit rien : avec 10 décès, il va de 0,48 à 1,84 (spécification, § 2.2). (b) L'effet de l'incertitude de la table n'est pas négligeable (point 3 du § 7 de la note). Le niveau y passe, depuis `lignes_sens` : il n'a de sens que si des intervalles existent. **La dernière phrase dépend de #662** (§ 6).

> Le niveau des intervalles (suivi/parametres/niveau) est un choix de l'utilisateur, non une norme. Un intervalle qui contient 1 n'établit pas que la mortalité est celle de la table : avec peu de décès, il est large. L'intervalle, et les tests quand ils sont produits, ne mesurent que l'aléa des décès du suivi. Ils tiennent la table pour exacte et ne comprennent pas l'incertitude de son estimation. Si la table a été estimée sur un nombre de décès qui n'est pas très supérieur à celui du suivi, les intervalles excluent 1 plus souvent que leur niveau ne l'annonce, même à mortalité inchangée, et les tests peuvent donner plus souvent de petites valeurs de p.

**4. `plafond_produite`** — complétée

Sans précision, le lecteur prend le plafond pour un maximum. Sous une table vraie, le nombre constaté le dépasse dans 31 à 38 % des suivis, et atteint son double dans 15 à 20 % (mesure 3).

> Décompte des intervalles, état produite : si la mortalité est celle de la table dans chaque cellule, le nombre moyen d'intervalles qui excluent 1 ne dépasse pas le plafond indiqué. Ce plafond porte sur une moyenne : même dans ce cas, le nombre constaté dans un suivi peut le dépasser.

**5. `marge_non_declare`** — complétée

Sous `non_declare`, l'objet rend un plafond (`etat_plafond` = `produite`, constaté sur le cas `non_declare`). Si la table porte une marge, ce plafond est faux au même titre que les tests ; la mention ne le disait pas.

> L'utilisateur n'a pas déclaré si la table suivie porte une marge. Si elle en porte une, 1 n'est pas la valeur attendue du rapport, le plafond du décompte des intervalles ne vaut pas, et l'hypothèse des tests est fausse par construction : un intervalle qui exclut 1 ou une petite valeur de p peuvent venir de la seule marge.

**6. `structure_produite`** — corrigée (point 1)

« Ne décrit pas tous les groupes de la même façon » est juste, mais vague. La condition exacte vient d'une identité : le rapport global est la moyenne des rapports des groupes, pondérée par leurs attendus.

> État produite : répartition de l'exposition centrale reçue, pour le suivi et pour la construction, cellules non comparées comprises. Le rapport global est la moyenne des rapports des groupes, pondérée par leurs décès attendus. Si ces rapports diffèrent, un changement de répartition peut donc le déplacer, même à mortalité inchangée dans chaque groupe ; l'outil ne mesure pas cet effet. La ligne avant_premiere_tranche, si elle paraît, porte les âges de la construction inférieurs à la première tranche déclarée.

**7. `lignes_sens`** — complétée

Il manque la limite la plus courante des ventilations : la table ne distingue pas le segment, et l'écart d'un segment peut dater de la construction. Le cas du sexe n'en est qu'un exemple.

> Lecture du rapport des décès observés aux décès attendus : au-dessous de 1, la table donne plus de décès que le nombre observé ; au-dessus de 1, elle en donne moins. Ce document ne qualifie pas l'écart. Pour un groupe que la table ne distingue pas (sexe ou segment), un rapport différent de 1 peut exister dès la construction, sans changement de la mortalité.

**8. `non_compares_lecture`** — corrigée

« Taux nul, avec ou sans décès » ne dit pas quel motif est lequel. Et la mise à l'écart de décès sans attendu abaisse le rapport (ADR 0029, (e), pour `evenement_sans_exposition` ; même calcul sous un taux nul, puisque A = 0).

> L'exposition et les décès des cellules non comparées n'entrent dans aucun rapport ; ils sont décomptés ici par table et par motif. age_hors_table : la table n'a pas de valeur à cet âge. evenement_sans_exposition : décès sans exposition. taux_table_egal_un : taux de 1 à un âge exposé, aucun nombre attendu fini. evenement_sous_taux_nul : taux nul, avec décès. taux_table_nul : taux nul, sans décès. Écarter des décès de motif evenement_sans_exposition ou evenement_sous_taux_nul abaisse le rapport, car aucun décès attendu ne leur répond.

**9. `lignes_exclues`** — complétée

Les décès déclarés tard manquent aussi (spécification, § 9.1). L'avertissement `suivi_delai_nul` ne naît que si le délai vaut zéro : les mentions proposées ne disaient rien d'un délai trop court.

> Les décès déclarés par les lignes exclues (suivi/resultat/lignes_exclues) ne sont pas dans les décès observés. Exclure des lignes selon leur issue peut déplacer le rapport vers le haut ou vers le bas. Les décès déclarés après l'extraction manquent aussi, si le délai de déclaration du plan est trop court : cela abaisse le rapport, surtout pour la dernière année. L'outil ne corrige rien.

**10. `lignes_zone_fermee`** — complétée

Les tests portent aussi sur les âges remplacés et extrapolés : sur le cas `mar_pos`, 36 lignes de `ages` sur 224, pour les deux tables.

> Lignes de regroupement etat_age : âges estimés, âges remplacés et âges extrapolés à la fermeture de la table. Les valeurs des âges remplacés et extrapolés reposent sur des hypothèses de construction. La ligne globale et les tests, s'ils sont produits, les comprennent ; la ligne estimee les laisse de côté.

**11. `certification`** — corrigée ; **à viser par `regulatory`**

« Suivi d'une table certifiée » fait dire à l'outil un statut qu'il ne connaît pas (même motif que N5). Les deux sources demandent aussi d'examiner les conditions d'application et de validité (p. 99 ; p. 18), omises.

> Usage déclaré : suivi d'une table certifiée ; l'outil ne vérifie pas cette certification. Les statistiques à préparer sont celles que le certificateur a définies dans son rapport de certification. L'actuaire chargé du suivi examine les données et leurs sources, les hypothèses, les conditions d'application et ces statistiques, puis se prononce sur le maintien ou l'abandon de la certification (Institut des actuaires, cahier des règles professionnelles, novembre 2004, section 3, 1.4 et 1.5, p. 98 et 99 ; rapport 2015 de la Commission d'agrément, partie 2, e, p. 17 et 18). Ce document fournit des éléments de calcul ; l'outil ne dit pas s'ils couvrent les statistiques demandées.

**12. `declarations_reportees`** — corrigée

« Ne changent aucun calcul » se lit dans une section qui contient le recouvrement et la marge, deux déclarations qui changent ce qui est produit (ADR 0029, point 9.4).

> Les déclarations de fiche/declarations sont reportées telles quelles et ne changent aucun calcul ; le recouvrement et la marge, déclarés dans le bloc suivi du plan, changent ce qui est produit. « non déclaré » : l'utilisateur n'a rien déclaré, et l'outil n'en déduit rien. Il ne calcule ni durée ni échéance, ne compare aucune date à celle du jour, et ne dit pas si une certification a encore effet. Sans usage déclaré, aucune mention propre à un usage n'est affichée ; cela ne dit rien des obligations de l'entreprise.

**13. `lecture_2`** — corrigée

« Ne porte pas de date » est inexact : le document porte des dates déclarées et des dates de consultation des sources.

> Ce rapport ne porte pas la date de sa production ; le suivi est identifié par ses empreintes. Le rapport ne lit rien dans execution (date, durée, session) : deux suivis identiques hors execution donnent le même rapport, octet pour octet.

### 3.2 Fusions

**14. `recouvrement_controle_partiel`** — absorbe `recouvrement_aucun`

Un document sous `aucun` portait deux à quatre mentions sur la même déclaration. Ajout utile : suivre les mêmes têtes est admis (spécification, § 8).

> Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne vérifie cette déclaration qu'en partie, en comparant les périodes et les données à celles de la construction. Une nouvelle extraction du même portefeuille, ou les mêmes lignes présentées autrement, peuvent ne pas être reconnues.

**15. `recouvrement_non_verifiable`** — absorbe `recouvrement_aucun`

Même motif, origine `reference`.

> Recouvrement déclaré « aucun » : selon l'utilisateur, aucun décès du suivi n'a servi à construire la table ; les mêmes têtes, suivies après la construction, sont admises. L'outil ne connaît pas les données de cette construction et ne peut pas vérifier cette déclaration.

**16. `recouvrement_aucun`** — **retirée**

Sous `aucun`, l'une des deux mentions précédentes s'affiche toujours, et une seule.

**17. `table_sans_sexe`** — absorbe `table_unique_par_sexe`

Les deux disaient le même effet, et l'avertissement `suivi_table_unique_par_sexe` le redit.

> La table suivie ne distingue pas les sexes. Son rapport global dépend aussi de la répartition du portefeuille entre sexes, si leur mortalité diffère. Il se lit avant les lignes par sexe, s'il y en a : 1 n'est pas la valeur attendue de leur rapport, et leurs intervalles sont décomptés à part (intervalles_non_comptes).

**18. `table_unique_par_sexe`** — **retirée**

Voir ci-dessus. Sa condition implique celle de `table_sans_sexe`.

**19. `non_produit`** — absorbe `duree_adhesion`, ne garde que les limites

La liste de ce que le document donne se lit dans le sommaire ; elle était en outre incomplète (croisements, état de l'âge). Deux limites ajoutées : évolution du rapport entre années, effet de structure.

> Ce document ne donne ni ventilation par durée écoulée depuis l'adhésion, ni rapport en montants, ni intervalle qui comprenne l'incertitude de la table, ni test de l'évolution du rapport d'une année à l'autre, ni mesure de l'effet d'un changement de structure, ni correction pour comparaisons répétées.

**20. `duree_adhesion`** — **retirée**

Reprise dans `non_produit`.

### 3.3 Retraits sans fusion

**21. `unite_non_determinee`** — **retirée**

`fiche/avertissement_unite`, écrit dans la même section, dit déjà tout, et le tableau des avertissements le répète. Pour `unite_contrat`, au contraire, l'avertissement ne parle ni des intervalles ni des tests : la mention reste.

**22. `lignes_produite`** — **retirée**

Elle énumère les colonnes du tableau qu'elle précède. Le test « état → mention » admet alors une exception nommée : `lignes/etat` = `produite`.

### 3.4 Allègements

**23. `lignes_recouvrement_declare`** — raccourcie

La raison est déjà à la section des déclarations.

> État recouvrement_declare : aucun intervalle, en raison du recouvrement déclaré.

**24. `lignes_recouvrement_inconnu`** — raccourcie

Même motif.

> État recouvrement_inconnu : aucun intervalle, car le recouvrement est inconnu.

**25. `tests_recouvrement_declare`** — raccourcie

Même motif.

> Tests non produits : le recouvrement déclaré fait que l'hypothèse des tests ne tient plus.

**26. `marge_avec_marge`** — raccourcie, conséquence ajoutée

Dit ce que le lecteur doit en tirer pour l'intervalle.

> Table suivie avec marge. Sous l'origine construction, l'objet reçu le dit ; sous l'origine reference, c'est la déclaration de l'utilisateur, que l'outil ne vérifie pas. Là où la marge est appliquée, 1 n'est pas la valeur attendue du rapport : un intervalle qui exclut 1 peut venir de la seule marge. Quand la table avant marge est connue, ses résultats sont à côté, sous le nom avant_marge.

**27. `table_importee`** — raccourcie

La dernière phrase répétait, pour la seule pondération, la conséquence déjà énoncée pour tous les éléments inconnus.

> Table de statut importee (fiche/tables_reference) : ses valeurs sont fournies par l'utilisateur, sous sa responsabilité. L'outil ne la présente pas comme homologuée, même si ses valeurs viennent d'une table homologuée ou la corrigent. Il ne connaît ni sa convention d'âge, ni son unité d'observation, ni la transition qu'elle décrit, ni une éventuelle pondération par les montants : si l'un de ces éléments diffère de ceux du suivi, le rapport peut s'écarter de 1 sans que la mortalité ait changé.

**28. `declarations_statistiques`** — raccourcie

**Condition changée** : afficher seulement si `statistiques_demandees` n'est pas vide. Un champ vide s'écrit déjà « non déclaré ».

> Statistiques demandées (fiche/declarations/statistiques_demandees) : reportées telles que l'utilisateur les a écrites. L'outil ne les interprète pas et ne signale pas celles qu'il ne produit pas.

**29. `rejeu_2`** — raccourcie

Le détail des contrôles est dans `TEXTE_REJEU_FICHE_SUIVI`, juste après. Forme à confirmer par `architect`.

> Rejeu outillé : rejouer_fiche(donnees, fiche, tables_reference, construction), sur la fiche relue par lire_fiche(), contrôle la fiche, les données et la table suivie, refuse à la première discordance, puis appelle suivre_experience() une seule fois ; elle rend le suivi et un bilan de rejeu. Une table embarquée est relue dans le package ; toute autre table se fournit. L'objet construction doit être le même, bit pour bit : refait sur une autre machine, il peut différer au dernier chiffre, et le rejeu le refuse. Le rapport du suivi rejoué s'écrit par ecrire_rapport() appliquée à l'élément suivi de ce résultat.

### 3.5 Hors des mentions

**30. Statut de la p du X², `GRANDEURS_TESTS_SUIVI` (`R/validation.R`)** — à compléter dans le même commit que l'étape (5), avant R37 et R38. Les statuts des signes et des suites finissent par la phrase « Le test réagit aussi au niveau général… » ; celui du X² ne l'a pas. L'ajouter à la ligne `khi2_pearson` / `p_monte_carlo` :

> 1/(B + 1), B étant le nombre de réplications. Le test réagit aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui

Aucune valeur ne change ; l'empreinte du résultat d'un suivi change, sans référence existante.

**31. Annotations** — l'ADR 0029, (u) et (ac), et ma spécification, § 4.2, « Limite à écrire », ne citent que les signes et les suites : ajouter le X². (ac) reçoit aussi les cinq retraits, l'exception `lignes_produite` et la condition de `declarations_statistiques`.

## 4. Réponses aux six points du § 7

| Point | Réponse |
|---|---|
| 1. `structure_produite` | Idée **juste**, énoncé vague. Condition exacte : les rapports des groupes diffèrent [D] ; identité contrôlée sur un cas, 0,6504148 des deux côtés [V]. Correction 6. |
| 2. `unite_contrat`, `unite_non_determinee` | Omettre le facteur de sur-dispersion : **accepté**. Le sens annoncé pour « les tests » est **faux** pour les signes et les suites. Correction 2 ; la seconde mention se retire (21). |
| 3. `intervalle_table_exacte` | Incise **acceptée**. **Oui, il faut dire** que cette part n'est pas négligeable, sans chiffre : la variance de O − A vaut environ A × (1 + A/O₀), donc plus que A dans tous les cas [D]. Correction 3. |
| 4. `tests_produite` | Dépendance des tests : juste, à écrire en borne. Niveau général : à étendre au X². Correction 1. |
| 5. `suivis_repetes`, `plafond_produite` | Première : **validée**, exacte par inclusion d'événements [D]. Seconde : juste, mais trompeuse si l'on n'ajoute pas qu'il s'agit d'une moyenne. Correction 4. |
| 6. N8, « degrés de liberté » | **Validé** pour ce rapport. La p vient d'une simulation, et l'espérance du X² est le nombre de cellules, car aucun paramètre n'est estimé. Le terme inviterait à lire une table du khi-deux, qui rejette jusqu'à 16 % au lieu de 5 % (spécification, § 4.2). Le rapport de construction le garde. |

## 5. Fiche, clés ajoutées, formes

**Partition `BLOCS_LECTURE_FICHE_SUIVI`** : complète, sans doublon, 27 champs [V]. Affectation retenue :

- **calculé** : `plan`, `declarations`, **`tables_reference`**, **`construction_suivie`**, `transition_code`, `fin_effective`, `unite_observation`, `recette`, `convention`, `unite_exposition`, `par_annee` ;
- **hypothèses** : inchangé ;
- **rejeu** : `version_fiche_suivi`, `versions`, `plateforme`, `roles`, `provenance`, `provenance_mention`, `empreintes`, `graine`, `graine_mention`, `generateur`.

*Pourquoi.* Dans un suivi, la table est l'objet du calcul, non une entrée parmi d'autres. Sous l'origine `construction`, seul `construction_suivie` dit laquelle est suivie : le lecteur la cherche sous « calculé ». Le rejeu n'y perd rien, car `TEXTE_REJEU_FICHE_SUIVI` nomme les deux champs. `declarations` sous « calculé » suit `validite_usage` dans la fiche de construction : validé.

**Six clés ajoutées**

| Clé | Avis |
|---|---|
| `certification` | **validée, texte corrigé** (11) ; nécessaire, puisque `usage_suivi` a deux valeurs |
| `best_estimate_sources`, `certification_sources` | **validées** sur le fond ; leur forme relève de `regulatory`. *Suggestion* : garder l'adresse et la page dans le rapport, et laisser les empreintes à `docs/sources/README.md`, car un lecteur n'en fait rien |
| `declarations_construction` | **validée** ; chemin exact [V] |
| `recouvrement_controle_partiel` | **validée**, absorbe `recouvrement_aucun` (14) |
| `table_sans_sexe` | **validée**, absorbe `table_unique_par_sexe` (17) |

**Autres formes.** Ordre des sections (ab), choix par état (ac), trois niveaux de contrôle (ad) : validés. Plans de R37 et R38 et leurs déclarations (ae) : validés. La période du suivi, 2025 à 2027, est disjointe de celle de R25, 2015 à 2024 [V] ; R37 et R38 couvrent les deux origines, et la mention `certification` paraît dans R38. `marge` = `non_declare`, l'unité contrat et la table sans sexe restent aux tests unitaires.

**Titres, contrôle avant le rendu, trois refus du rejeu, message `table_ponderee_non_suivie`** : validés sans changement.

## 6. Mentions qui dépendent de #662

Règle proposée : un écart **au-dessous** de la valeur attendue ne change aucun texte. Seuls les cas ci-dessous en changent un.

| Mention | Cas de #662 | Ce qui la ferait changer | Changement |
|---|---|---|---|
| `intervalle_table_exacte`, dernière phrase | `disjointe` | intervalle global excluant 1 dans 5 % des jeux ou moins | retirer la phrase, et revoir le § 4.3 de la spécification |
| la même, « et les tests peuvent… » | `disjointe` | aucun des trois tests au-dessus de 5 % | retirer cette fin de phrase |
| `tests_produite` | `vraie`, `sexe` | un test au-dessus de 5 %, au-delà de la bande | ajouter que le seuil n'est atteint qu'approximativement sur un portefeuille réel ; revoir le statut « asymptotique sous le modèle de survie » |
| `plafond_produite` | `vraie` | nombre moyen au-dessus du plafond restitué | limiter la phrase à l'exposition fixe |
| `recouvrement_chevauchement`, `recouvrement_inconnu` | `chevauchement` | intervalle global excluant 1 aussi souvent que sous `vraie`, ou plus | revoir « tiré vers zéro » |
| statut `lignes/bornes` (objet) | `vraie`, `facteur` | couverture au-dessous de 95 %, au-delà de la bande | revoir le statut |

*État à la lecture* : aucun passage n'est fait. Valeurs attendues écrites pour `vraie` : couverture 95,5 % ; rejets 5,0 %, 3,4 % et 3,4 % ; 0,80 intervalle en moyenne [V, `ref_vraie.log`]. Elles vont dans le sens des textes. Les essais de 100 jeux ne sont pas lus. Les autres mentions ne dépendent pas de #662.

## 7. Mentions validées sans changement (46)

- **Portée et titre** : `titre_document`, `portee`, `best_estimate`, `best_estimate_sources`, `certification_sources`, `effet_financier`.
- **Lecture** : `lecture_1`, `lecture_3`, `lecture_5`, `lecture_6`, `lecture_7_debut`, `lecture_7_fin`.
- **Table suivie** : `table_construction`, `table_reference`, `table_embarquee`, `table_synthetique`, `table_code_manquant`, `marge_sans_marge`, `marge_avant_inconnue`, `marge_neutre`.
- **Déclarations** : `declarations_construction`, `selection_debut`, `selection_fin`, `recouvrement_chevauchement`, `recouvrement_inconnu`, `recouvrement_periode_construction`, `recouvrement_agregats_sans_annee`.
- **Comparaison** : `lignes_aucune_cellule_comparee`, `plafond_sans_objet`, `plafond_sans_intervalle`, `suivis_repetes`, `non_compares_deux_tables`.
- **Tests** : `tests_aucun_residu_non_nul`, `tests_recouvrement_inconnu`, `tests_table_avec_marge`, `tests_aucune_cellule_comparee`, `tests_table_avant_marge`, `ages_produite`, `ages_table_non_testee`.
- **Structure, limites, rejeu** : `structure_construction_inconnue`, `structure_exposition_centrale_absente`, `structure_cle_non_commune`, `jugement`, `rejeu_1`, `rejeu_3`, `TEXTE_REJEU_FICHE_SUIVI`.

Des répétitions subsistent, voulues : une mention d'état explique une valeur manquante là où elle paraît.

## 8. Désaccords avec `regulatory`

1. **Unité contrat (correction 2)** : désaccord de fond, sur un point de statistique. Le dépôt dit déjà le contraire du texte proposé. Le texte corrigé l'emporte.
2. **`certification` (correction 11)** : pas de lecture différente des sources, mais un statut affirmé à tort et une omission. Le nouveau texte cite des règles professionnelles : **son visa par `regulatory` est requis**.
3. **Retraits** : trois mentions fondées sur un texte bougent. `unite_non_determinee` : contenu porté par `fiche/avertissement_unite`. `duree_adhesion` : reprise dans `non_produit`. `table_importee` : raccourcie, le point 14.2 de l'ADR restant tenu. À confirmer dans la même relecture.

Aucun désaccord sur la lecture d'un texte réglementaire.

## 9. Limites

- Mesures sur l'hôte de session, exposition fixe, une seule forme de portefeuille, tables d'un ou deux paramètres. Une table lissée n'a pas été essayée.
- Le document rendu n'existe pas : longueur et lisibilité sont jugées sur les textes, dans 23 cas.
- L'actualité en 2026 des règles professionnelles de 2004 et 2015 reste **[NV]**.

## 10. Scripts

`sim.R` (§ 2 ; graines 31 261 001 à 31 261 300, hors dépôt), `corrections.R` (textes), `controle_c.R` et `loc_c.R` (motifs, décomptes, partition), `voir.R` (objets d'essai), `ecrire.R` (cette note), au bloc-notes de la session. Commande : `LC_ALL=C.UTF-8 Rscript <script>`.
