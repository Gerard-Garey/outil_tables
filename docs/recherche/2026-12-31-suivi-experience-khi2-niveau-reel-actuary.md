# Niveau réel du X² sur des portefeuilles individuels : avis de fond (#662, étape (4) de B78)

> *Rédigé par l'agent actuary-approfondi (IA), le 31 décembre 2026, avant le passage de `constat_suivi_portefeuilles.R`.*

> *Note de versement (31/12/2026, session principale)* : le mainteneur a retenu l'**option (a)** le 31/12/2026, avec l'issue du § 4.

**Objet.** L'audit du script de #662 a mesuré, sous une table vraie, 6,60 % de rejets du X² pour un seuil de 5 % (cas `vraie`), et 7,02 % (cas `sexe`). Dire si l'effet est réel, ce que l'outil doit faire, et comment lire le passage.

**État lu.** Dépôt à `da55ca1` ; code installé de `f8e0eb3` ; R 4.3.3, hors plateforme de référence. Aucun fichier du dépôt modifié.

**Statuts.** **[V]** vérifié ce jour ; **[D]** dérivation donnée ici ; **[S]** constat de simulation de ce jour ; **[R]** rapporté de l'audit.

## 0. Conclusions

1. **L'effet est réel, et la cause avancée par l'audit est la bonne.** Ce n'est pas un défaut du code. La p de Monte-Carlo du X² est exacte à exposition fixe ; sur un portefeuille réel, elle est trop souvent petite. [S]
2. **Il peut être bien plus fort que dans #662** : 11 à 15 % de rejets sur un portefeuille de rentiers, et il baisse à peine quand la taille augmente (15 % à 150 décès attendus, 11 % à 5 000). [S]
3. **La validation est touchée aussi**, sous les relations `independante` et `positionnee`. Avec des cellules par année et par segment, le X² rejette une table vraie dans 8 à 34 % des cas. [S]
4. **Signes, suites, intervalles et bornes par âge ne sont pas touchés.** [S]
5. **Recommandation** : garder le X² dans B78 et dire la limite (option O1) ; corriger ensuite la statistique, dans la validation et dans le suivi à la fois, dans la seconde branche du suivi, avec #650. Le choix revient au mainteneur (§ 4).
6. **Le passage de #662 attend ce choix**, car il porte sur la statistique elle-même. Sa règle change pour le X² et pour O − A (§ 5).
7. **Je corrige trois de mes textes** : la borne « sans dépasser 3 α », le statut « asymptotique sous le modèle de survie » du X², et la conduite que j'avais donnée pour `intervalle_table_exacte`.

## 1. La cause

La contribution d'une cellule est (D − A)²/A. Les réplications tirent D en gardant A fixe. Or un décès arrête l'exposition : dans une cellule d'une ou deux têtes, A est petit **parce que** D = 1, et la contribution, voisine de 1/A, devient très grande.

**Cas d'une seule tête par cellule [D].** Soit μ la force et A* l'attendu si la tête survit.
- Le décès arrive avant que l'attendu atteigne a avec la probabilité 1 − exp(−a), soit environ a. La p de cette cellule, prise seule, est donc juste.
- Avec m cellules de ce type, l'une d'elles atteint a avec une probabilité proche de m × a. Mais les réplications ne le voient pas : elles gardent aux autres cellules leur grand A. La p reste proche de a. **L'excès vient du nombre de petites cellules, non de chacune.**
- L'espérance de la contribution est l'intégrale de (1 − a)² exp(−a)/a, qui diverge en 0. L'espérance du X² n'est donc pas le nombre de cellules : elle n'est même pas finie en temps continu.

**Conséquence sur « asymptotique ».** L'énoncé est exact si l'attendu de **chaque** cellule tend vers l'infini. Un portefeuille plus grand ne le garantit pas : il atteint des âges plus élevés, où il reste une ou deux têtes. L'énoncé rassure donc à tort.

## 2. Mesures [S]

**Méthode.** Simulation écrite sans le moteur : têtes tirées une à une, en temps continu, force constante par année d'âge, donc hypothèse nulle exacte. Deux portefeuilles :
- **#662** : entrées de 40 à 80 ans, sorties par rachat, 92 ans au plus à la fin ;
- **rentiers** : population stationnaire de 60 ans et plus, sans rachat.

499 réplications. Erreur Monte-Carlo sur 5 % : 0,15 point (20 000 jeux) ; 0,22 (10 000) ; 0,28 (6 000) ; 0,40 (3 000) ; 0,49 (2 000).

**Mesure 1. Rejets à 5 % d'une table vraie, en %.** « Témoin » : mêmes expositions, décès tirés dans la loi de Poisson.

| Portefeuille | Attendus | Jeux | X² | Témoin | G² | Signes | Suites | X² à 1 % |
|---|---|---|---|---|---|---|---|---|
| #662 | 153 | 20 000 | **6,2** | 4,8 | 5,1 | 3,4 | 3,5 | 1,6 |
| #662 | 510 | 10 000 | **6,0** | 5,5 | 5,1 | 3,4 | 4,1 | 1,5 |
| #662 | 1 020 | 6 000 | 5,7 | 5,2 | 5,3 | 3,3 | 3,1 | 1,4 |
| #662 | 5 109 | 2 000 | 4,2 | 5,6 | 4,6 | 2,9 | 4,0 | 0,7 |
| rentiers | 147 | 20 000 | **14,9** | 4,9 | 6,9 | 4,1 | 3,5 | 6,3 |
| rentiers | 501 | 10 000 | **13,8** | 5,3 | 6,1 | 3,8 | 3,4 | 6,0 |
| rentiers | 1 001 | 6 000 | **13,1** | 5,3 | 6,4 | 3,8 | 3,7 | 5,4 |
| rentiers | 5 004 | 3 000 | **11,3** | 5,6 | 5,6 | 3,6 | 3,9 | 4,1 |

- Mes 6,2 % et les 6,6 % de l'audit diffèrent de 0,4 point, soit moins de deux erreurs types ; mon calcul est en temps continu, le sien au jour.
- Sur #662, l'effet disparaît quand la taille augmente, car l'âge y est borné. Sur les rentiers, il persiste. Une cellule d'attendu inférieur à 0,5 porte le plus grand terme dans 58 à 81 % des rejets (rentiers, et #662 à 153 décès).
- L'effet est relativement plus fort aux petits seuils : 6 fois le seuil de 1 % chez les rentiers.

**Mesure 2. Cellules de la validation** (âge × année × segment : 2 années, 2 segments), 4 000 jeux, erreur 0,34 point.

| Portefeuille | Cellules | X², `independante` | X², `positionnee` | G², `independante` |
|---|---|---|---|---|
| #662, 153 attendus | 207 | 8,4 % | 8,3 % | 6,3 % |
| rentiers, 147 attendus | 171 | **29,7 %** | **33,5 %** | 12,7 % |

**Par le code du moteur** (`statistiques_validation()`, rentiers, 1 000 jeux, 199 réplications) : X² 16,0 % sur le cumul et 30,1 % par année et segment ; G² 7,7 % et 12,5 %.

**Mesure 3. Le reste tient.** Rentiers, 4 000 jeux : l'intervalle global exclut 1 dans 4,3 % des cas ; 0,98 âge hors de ses bornes de fluctuation, pour un plafond de 2,28. Mais **un au moins des trois tests** rejette dans **19,6 %** des cas (11,6 % sur #662) : « sans dépasser 3 α », soit 15 %, n'est vrai qu'à exposition fixe.

**Mesure 4. Statistiques corrigées, table vraie, en %**

| Portefeuille, attendus | X² actuel | X², dénominateur au moins 1 | X², âges regroupés (attendu ≥ 1) | X², âges regroupés (attendu ≥ 5) | G² |
|---|---|---|---|---|---|
| #662, 153 | 6,2 | 5,2 | 5,3 | 5,1 | 5,1 |
| rentiers, 147 | 14,9 | 5,7 | 5,8 | 4,8 | 6,9 |
| rentiers, 501 | 13,8 | 5,3 | 5,4 | 5,0 | 6,1 |
| rentiers, 5 004 | 11,3 | 5,2 | 4,8 | 4,5 | 5,6 |

**Mesure 5. Rejets quand la table est fausse**, 500 décès attendus environ, 2 000 jeux, erreur 1,1 point au plus, en %.

| Écart | Portefeuille | X² actuel | Regroupé (≥ 5) | G² | Signes | Suites |
|---|---|---|---|---|---|---|
| Niveau × 1,1 | #662 | 21 | 27 | 12 | 29 | 7 |
| Pente 2 % par an | #662 | 94 | 99 | 96 | 30 | 60 |
| Écarts qui se compensent (± 20 % par 5 ans) | #662 | 38 | 52 | 47 | **2** | 15 |
| idem | rentiers | 54 | 50 | 50 | **3** | 15 |
| × 1,8 après 88 ans | #662 | 31 | 39 | 23 | 5 | 6 |

**Le X² est le seul des trois tests à bien voir des écarts qui se compensent.** Les petites cellules lui coûtent aussi de la puissance sur #662.

*Portée* : deux formes de portefeuille, deux ans de suivi, table non estimée. Regroupement essayé : depuis l'âge le plus élevé, jusqu'à atteindre l'attendu voulu.

## 3. Réponses de fond

- **Propriété réelle de la statistique ?** Oui. Elle tient au couple « X² et réplications à exposition fixe ». Les signes et les suites y échappent, car ils ne divisent pas par A.
- **Même X² dans la validation ?** Oui, même fonction. Sont concernées les références à p de Monte-Carlo : R8 et R9 (`independante`), R10, R28, R29 et R33 (`positionnee`). La relation `lissee` n'en rend pas. Aucune valeur n'est fausse à exposition fixe ; c'est leur lecture qui l'est. La phrase « seule p_monte_carlo a un niveau garanti sous H0 (i) » reste exacte, mais incomplète.
- **Lien avec #650 ?** Même terrain, les attendus infimes ; cause différente. #650 vient d'une loi « une chance sur deux », que la p de Monte-Carlo corrige. Ici, c'est la p de Monte-Carlo du X² qui est en défaut. Le motif de M1293, un faux signal dans un rapport de validation, vaut pour les deux.

## 4. Que faire en v1

| Option | Niveau (mesures 1 et 4) | Coût | Inconvénient |
|---|---|---|---|
| **O1. Garder, dire la limite** | inchangé : jusqu'à 15 % | textes seulement (§ 6) | le rapport porte une p que l'on sait trompeuse sur un portefeuille âgé |
| **O2. Regrouper les âges à faible attendu, ou borner le dénominateur** | 4,5 à 5,8 % | spécification, choix d'un seuil, code partagé, documentation ; tableau avant / après et visa pour R8, R9, R10, R28, R29, R33 | méthode nouvelle ; revient sur M360 (« aucun seuil sur les attendus ») ; source à lire |
| **O3. Remplacer le X² par le G²** | 5,1 à 6,9 % sur le cumul | faible : la p existe déjà dans la brique | excès réduit, non supprimé ; 12,7 % sur des cellules fines, donc ne corrige pas la validation |
| **O4. Retirer le X² du suivi** | sans objet | faible : quatre lignes de `tests` et cinq mentions | E2.18 ne demande que les signes et les suites, mais plus aucun test ne voit des écarts qui se compensent |

*Écartée d'emblée* : répliquer les têtes une à une au lieu des décès. C'est la réponse exacte, mais elle demande de simuler tout le portefeuille à chaque réplication, et elle est impossible sur des agrégats.

**Recommandation : O1 dans B78, puis O2 dans `claude/suivi-experience-suites`, avec #650, pour la validation et le suivi à la fois.**
- Aucune version n'est livrée entre les deux branches : la limite ne sera jamais la seule réponse remise à un certificateur.
- La brique est commune. Corriger le suivi seul ferait deux X² différents (ADR 0015, point 7.5).
- O2 demande une spécification et une source ; la faire dans l'urgence de B78 serait imprudent.
- *Conséquence à accepter* : R37 et R38, créées dans B78, seront régénérées pour cette correction, avec visa.

**Issue proposée, à créer sur accord** : « Validation et suivi : la p de Monte-Carlo du X² rejette trop une table vraie quand des cellules ont très peu de décès attendus », `bug`, `needs-triage`. Critères d'acceptation :
- rejets à 5 % d'une table vraie d'au plus 6 % sur les deux portefeuilles du § 2, sur le cumul et par année et segment, sur au moins 10 000 jeux ;
- puissance au moins égale à celle du X² actuel sur les écarts qui se compensent, à 2 points près ;
- statuts et texte `PHRASES_ATTENDUS_FAIBLES` corrigés ; tableau avant / après et visa.

Hors périmètre : signes et suites (#650).

### Question au mainteneur

> Le test du X² signale trop souvent un écart quand la table est juste : environ 6 % des cas au lieu de 5 % sur un portefeuille ordinaire, et jusqu'à 15 % sur un portefeuille de rentiers âgés. Le code n'est pas en cause ; la méthode l'est, aux âges où il ne reste que quelques têtes. La validation d'une table a le même défaut. Que faire ?
> - **(a), recommandé** : garder le test dans cette branche, avec une mention claire dans le rapport, et le corriger dans la seconde branche du suivi, avec #650, pour la validation et le suivi. Des références seront alors régénérées, avec votre visa.
> - **(b)** : le corriger dès cette branche. Elle s'allonge, et des références de la validation changent maintenant.
> - **(c)** : garder le test avec sa mention, sans correction prévue en v1.
> - **(d)** : retirer ce test du suivi. L'exigence E2.18 ne le demande pas, mais plus rien ne détecterait des écarts qui se compensent d'un âge à l'autre.

## 5. Règle de lecture de #662

**À consigner** : l'écart du X² a été vu avant le passage, par l'audit puis par la présente note. La règle change donc en connaissance de cause. Pour cette grandeur, le passage n'est plus un essai qui pourrait surprendre.

### 5.1 X², cinq cas (si le X² reste dans B78 : réponses (a) et (c) du mainteneur)
- **Attendu** : une référence sous le modèle de survie, et non plus à exposition fixe. Portefeuilles du même simulateur, expositions et tests calculés sans `suivre_experience()` : la forme d'`ind_suite.R` (audit) convient, étendue aux cinq cas. 20 000 jeux par cas ; `erreur` = racine(p (1 − p)/20 000).
- **Graines** : base + 23 001 à 24 700, dans la plage déjà déclarée et hors de tout usage actuel : base + 23 000 + l et base + 23 500 + l pour les portefeuilles, base + 24 000 + l pour les tests, l = 1 à 200.
- **Marge** : 0,01, inchangée. **Nominal** : `NA` sur les lignes `vraie,rejets_khi2` et `sexe,rejets_khi2`.
- Mes 6,2 % **ne sont pas** l'attendu à inscrire : ils sont en temps continu, le script est au jour.

Les 21 autres lignes gardent leur attendu. L'audit a trouvé les signes et les suites proches du leur [R], et mes mesures aussi.

**Texte à ajouter à l'en-tête, après la règle 2 :**

```
#  2 bis. Exception, X2 : l'audit du 31/12/2026 a mesuré, AVANT le passage et sous
#     d'autres graines, 6,60 % de rejets d'une table vraie (cas vraie) et 7,02 %
#     (cas sexe) pour un seuil de 5 %. Un décès interrompt l'exposition ; dans une
#     cellule de très faible attendu, il réduit l'attendu auquel il est comparé, ce
#     que des réplications à exposition fixée ne voient pas (avis d'actuary du
#     31/12/2026). La valeur attendue de rejets_khi2 vient donc, pour les cinq cas,
#     d'une référence sous le modèle de survie : portefeuilles du même simulateur,
#     expositions et tests calculés sans le point d'entrée, 20 000 jeux, autres
#     graines. Elle n'a pas de nominal. « Conforme » y dit que l'outil rend ce que
#     rend un calcul indépendant, non que le seuil de 5 % est respecté.
```

Dans la règle 2, « Sous une table vraie, chaque valeur attendue respecte le nominal » devient « Sous une table vraie, chaque valeur attendue, **sauf celle du X2 (2 bis)**, respecte le nominal ». Dans la règle 3, (b), « rejets d'une table vraie au-dessus de 5 % » devient « rejets **des signes et des suites** d'une table vraie au-dessus de 5 % ».

**Réponse (d)** : retirer les cinq lignes `rejets_khi2` ; 21 comparaisons, 5,7 % au plus de dépassement fortuit. **Réponse (b)** : référence recalculée sur la statistique retenue, nominal 0,05 rétabli.

### 5.2 O − A
La moyenne nulle est exacte en temps continu : mes dix séries sous table vraie donnent des écarts de moins de deux erreurs types [S]. Le simulateur arrondit les dates au jour, d'où un biais positif infime : +0,02 décès par jeu calculé, +0,15 ± 0,06 mesuré [R]. **Marge nulle abandonnée ; marge 0,5 décès**, soit 0,3 % des attendus, sans effet sur la lecture d'un rapport dont l'intervalle s'étend sur ± 16 %.

**Textes** : dans la règle 2, « Moyenne de O − A sous une table vraie : 0, exact (spécification, § 4.1). » devient :

```
#     Moyenne de O - A sous une table vraie : 0, exact en temps continu
#     (spécification, § 4.1) ; l'arrondi des dates au jour y ajoute un biais
#     positif, calculé à 0,02 décès environ par jeu (audit du 31/12/2026).
```

Dans la règle 3, « aucune pour O - A, dont la moyenne nulle est exacte » devient « 0,5 décès pour O - A, dont la moyenne n'est nulle qu'à l'arrondi des dates près ». Lignes `vraie,moyenne_O_moins_A` et `sexe,moyenne_O_moins_A` : marge `0.5`.

### 5.3 Ce que le passage prouve encore
- **Il n'apprend plus rien sur le niveau du X² sous une table vraie.** Pour cette grandeur, il devient un recoupement de l'outil par un calcul indépendant.
- **Il reste utile pour** la chaîne complète, de `construire_table()` à `suivre_experience()`, dans les cas `disjointe`, `chevauchement` et `facteur`, que personne n'a mesurés à cette échelle ; et pour le nombre d'intervalles qui excluent 1.
- **20 000 jeux ne sont pas indispensables.** Avec 5 000 jeux (environ 1 h 20 au lieu de 5 h 25), la bande serait de 0,9 point autour de 5 %, encore sous la marge de 1 point ; elle la dépasserait pour les proportions de 10 à 21 %. J'avais demandé 20 000 « si le coût le permet ». **Je recommande de les garder** : le coût n'est que du temps de machine, et la précision sert aux trois cas ci-dessus. Si ce temps bloque la branche, 5 000 est acceptable, à fixer avant le lancement.
- **Ne pas lancer avant la décision du § 4** : elle peut changer la statistique, donc le code et l'identité des lots.

### 5.4 Correction de ma conduite sur `intervalle_table_exacte`
J'avais écrit « au moins un des trois tests au-dessus de 5,46 % ». Le X² dépasse maintenant ce seuil sans que la table soit estimée : il ne prouve plus rien ici. **Lire : « les signes ou les suites au-dessus de 5,46 % »** (signes attendus à 7,8 %). Le reste ne change pas.

## 6. Textes de #661 et statuts

### 6.1 Réponse (a) ou (c) : texte prêt
Ces textes disent la limite actuelle : ils peuvent être codés sans attendre la réponse, et ne seraient repris que sous (b) ou (d). Un seul change parmi les 71 mentions. Aucune expression proscrite n'est frappée [V].

**`tests_produite`**, texte entier :

> État produite. Les tests des signes, des suites et du X² portent sur la table que nomme suivi/parametres/table_testee, toutes années réunies ; leurs p viennent d'une simulation de Monte-Carlo sous l'hypothèse testée, qui tient l'exposition pour fixe. Une grande valeur de p n'établit pas cette hypothèse. Les trois tests portent sur les mêmes décès et ne sont pas indépendants. Si chacun est lu au seuil α, la probabilité qu'un au moins donne une p inférieure ou égale à α peut dépasser α, sans dépasser 3 α, sous cette hypothèse. Or un décès interrompt l'exposition : aux âges où très peu de décès sont attendus, il réduit le nombre attendu auquel il est comparé. La p du X² est alors plus souvent petite que le seuil ne l'annonce, même si la mortalité est celle de la table, et la limite de 3 α peut être dépassée. Une petite valeur de p du X² se lit donc avec la table par âge. Les trois tests réagissent aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui. L'outil ne propose aucun seuil.

**Statuts**, `GRANDEURS_TESTS_SUIVI` (`R/validation.R`), textes entiers ; aucune valeur ne change :

`khi2_pearson` / `p_monte_carlo` :

> Monte-Carlo : proportion des réplications, observation comprise, dont la statistique est au moins aussi grande que celle observée ; sous l'hypothèse testée, exposition tenue pour fixe, p est inférieure ou égale à un seuil α dans une proportion α des cas au plus. Sous le modèle de survie, cette proportion peut être nettement dépassée quand des cellules ont très peu de décès attendus : un décès y interrompt l'exposition et réduit le nombre attendu auquel il est comparé (constat de simulation). Plus petite valeur possible : 1/(B + 1), B étant le nombre de réplications. Le test réagit aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui

`khi2_pearson` / `esperance_h0` :

> exact sous l'hypothèse testée, exposition tenue pour fixe : espérance de la statistique, égale au nombre de cellules testées ; sous le modèle de survie, l'espérance peut être bien plus grande quand des cellules ont très peu de décès attendus

Les autres mentions ne changent pas, `unite_contrat`, `intervalle_table_exacte` et `ages_produite` comprises. Les statuts des signes et des suites non plus.

### 6.2 Réponse (d) seulement
- `tests_produite` :

> État produite. Les tests des signes et des suites portent sur la table que nomme suivi/parametres/table_testee, toutes années réunies ; leurs p viennent d'une simulation de Monte-Carlo sous l'hypothèse testée. Une grande valeur de p n'établit pas cette hypothèse. Les deux tests portent sur les mêmes décès et ne sont pas indépendants. Si chacun est lu au seuil α, la probabilité qu'un au moins donne une p inférieure ou égale à α peut dépasser α, sans dépasser 2 α, sous l'hypothèse testée. Ils voient mal des écarts qui se compensent d'un âge à l'autre. Tous deux réagissent aussi au niveau général : si le rapport global s'éloigne nettement de 1, une petite valeur de p ne dit rien de plus que lui. L'outil ne propose aucun seuil.

- « et le test du X² » disparaît d'`unite_contrat` et d'`unite_non_determinee` ; les quatre lignes `khi2_pearson` disparaissent de `tests`.

### 6.3 Documentation et annotations
- **Étape (6)** : la section du suivi donne la cause (§ 1) et les mesures 1 et 3. Les sections de la validation (`sec:validation-statistiques`) reçoivent une phrase de renvoi vers la nouvelle issue.
- **Annotations** : ADR 0029, (u) ; ma spécification, § 3 (« niveau garanti »), § 4.1 et § 4.2.

## 7. Limites
- Deux portefeuilles et une loi. Sur d'autres, l'excès peut être plus fort : il croît avec le nombre d'âges à une ou deux têtes.
- L'effet sur R8 à R33 n'est pas chiffré : les p de ces références n'ont pas été relues.
- Regroupement essayé sous une seule forme, sans source. La spécification d'O2 reste à faire.
- Mesures de l'audit lues dans ses journaux, non relancées.

## 8. Scripts
Scripts versés dans `2026-12-31-suivi-experience-khi2-niveau-reel-scripts-actuary.md` (sauf `textes.R`) : `surv.R` (simulation et tests), `passe.R` et `tout.sh` (mesures 1, 2, 4 et 5 ; sorties `h0.txt`, `fine.txt`, `puiss.txt`), `un.R` (mesure 3), `moteur.R` (recoupement par le moteur), `textes.R` (§ 6). Graines 71 000 001 à 71 311 000, hors de la plage du passage.
