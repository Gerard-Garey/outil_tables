# Spécification `actuary-approfondi` : #605, #241 ; avis sur #231

> *Rédigé par l'agent actuary-approfondi (IA)*, 28/12/2026, B76, étape (0′), consultation A. Les choix des § 1.3 et 2.3 reviennent au mainteneur.

**Marques.** **[V]** vérifié (mesure exécutée ou `fichier:ligne`) ; **[R]** rapporté ; **[H]** hypothèse ; **[N]** non vérifié.

**Conditions des mesures.** R 4.3.3, `LC_ALL=C.UTF-8`, hors plateforme de référence, sur une copie `git archive af4faee`. Les numéros de ligne sont ceux de ce commit.

**Notations.**
- D : décès ; A_c : attendu de la table validée dans la cellule c.
- n : cellules retenues ; p : paramètres par segment ; S : segments.
- k₀ : nombre de cellules retenues où D = 0 et A_c vaut 0 en double.
- EMC : erreur de Monte-Carlo, sqrt(t(1 − t)/R) pour un taux t sur R jeux. Elle ne dit rien de l'erreur d'estimation de chaque jeu.

## 0. Conclusions

| Point | Recommandation | Effet sur un verdict |
|---|---|---|
| #605, ddl | garder n − pS et dire dans les statuts que ces cellules augmentent la p | aucun |
| #605, signes, suites, Wilcoxon | garder ces cellules parmi les résidus nuls et le dire | aucun |
| #241, X² et G² | ne plus produire la p quand le ddl est inférieur à 1 | un rejet artificiel disparaît, hors des références |
| #241, signes, suites, Wilcoxon | même règle | idem ; concerne aussi l'interpolation exacte, où un faux rejet est publié aujourd'hui |
| #231 | pertinent, non requis en v1 ; code après la v1 confirmé ; ne remplace pas le garde-fou de #241 | sans objet |

## 1. #605 : cellules retenues d'attendu nul en double

### 1.1 Ce que fait le moteur [V]

- **Terme de X²** posé à 0 (`R/validation.R:1307-1313` ; `R/positionnement.R:1144-1150`) et résidu de Pearson posé à 0 (`R/validation.R:1646-1649`).
- **Signes, suites, Wilcoxon** : la règle publiée |D − A| ≤ 1e-10 A, appliquée aux valeurs en double, donne 0 ≤ 0. La cellule est donc un résidu nul (`signe_residu()`). Aucune exception n'est codée.
- **ddl** : n − pS, n étant lu sur la table de référence. La cellule compte.
- **Statuts** : aucun ne le dit. La documentation le dit et renvoie le choix des signes « à une issue ultérieure » (`doc_outil_tables.tex`, paragraphe « Sous la relation `positionnee` après la méthode `brass` », point (d)).

**Quand cela arrive.** Il faut η̂ < −745,13.
- Sur TD 88-90, TV 88-90 et TH 00-02, cela demande une pente d'environ 83 à 88, à constante nulle [V]. R28 donne 1,04 et 1,06 ; R29 donne 0,36 et 0,39 [V].
- Le cas suppose donc une référence importée à taux infimes, ou un ajustement presque séparé sur quelques cellules (jeux `N4` et 1616 des tests).
- La table positionnée porte alors l'état `qx_arrondi_zero`, avec un avertissement (`R/positionnement.R:1887` et suivantes).

### 1.2 Constat de simulation

**Plan**, écrit avant le passage :
- 52 scénarios : 2 méthodes ; 10 ou 40 cellules ordinaires ; attendus « grands » (100 par cellule) ou « modestes » (5 en moyenne, minimum 0,32) ; 0, 1, 5 ou 20 cellules poussées.
- Trois types de cellules poussées : nulles en double ; infimes mais non nulles (η = −40) ; à la frontière (η = −745,13).
- **R = 10 000 jeux par scénario, nombre fixe**, sans prolongation ni ajout de scénario. EMC : 0,22 point à 5 %, 0,10 à 1 %.
- Lecture fixée d'avance : écart au nominal significatif au-delà de 3 EMC. Graines 22550101 à 22550152.
- Deux corrections du plan ont suivi un essai à 100 jeux, avant le passage : z et l'âge étaient colinéaires sous `glm_reference` ; η des cellules nulles a été porté à −3000. Un essai à 60 jeux a ensuite employé les premières valeurs des mêmes graines ; il n'a rien changé au plan.
- Aucun jeu refusé.
- Contrôle : sur 120 jeux, les cinq p du script et celles de `calculer_positionnement()` puis `calculer_validation()` diffèrent d'au plus 2,2e-13.

**Niveau réel de X² au seuil de 5 %**, minimum et maximum des quatre combinaisons (méthode × 10 ou 40 cellules) :

| Cellules poussées | (a) ddl = n − pS, attendus grands | (a) attendus modestes | (b) ddl = n − pS − k₀, attendus grands | (b) attendus modestes |
|---|---|---|---|---|
| aucune | 4,6 à 5,1 % | 4,6 à 5,6 % | identique | identique |
| 1, nulle en double | 3,1 à 3,8 % | 2,9 à 4,4 % | 4,7 à 5,1 % | 4,9 à 5,5 % |
| 5, nulles en double | 0,3 à 1,6 % | 0,3 à 2,2 % | 4,5 à 5,1 % | 4,4 à 5,8 % |
| 20, nulles en double | 0,00 à 0,04 % | 0,00 à 0,07 % | 4,9 à 5,0 % | 4,3 à 5,7 % |
| 5, infimes **non nulles** | 0,3 à 1,7 % | 0,4 à 2,1 % | **identique à (a)** | **identique à (a)** |
| 20, infimes **non nulles** | 0,00 à 0,04 % | 0,00 à 0,12 % | **identique à (a)** | **identique à (a)** |
| 5, à la frontière | 0,4 à 1,6 % | non simulé | 2,5 à 3,5 % ; k₀ varie de 0 à 5 d'un jeu à l'autre | non simulé |

**G².**
- Attendus grands : mêmes valeurs que X², à 0,2 point près.
- Attendus modestes : 7,0 à 7,4 % **sans aucune cellule poussée**, et 6,4 à 7,7 % sous (b). Cet excès vient des attendus faibles ordinaires, pas de #605.

**Signes, suites, Wilcoxon** : rejets à 5 % quand la table est juste.

| Test | 20 cellules nulles, classées « nul » (actuel) | 20 cellules nulles, classées « négatif » |
|---|---|---|
| signes (p exacte) | 0,0 à 4,8 % | 82 à 100 % |
| suites (p exacte) | 1,4 à 3,6 % | 31 à 46 % |
| Wilcoxon (p asymptotique) | 0,0 à 3,8 % | 0,9 à 79 % |

### 1.3 Options et recommandation

**Ddl.**

*Résultat exact* : si D ~ Poisson(A) avec A > 0, alors E[(D − A)²/A] = 1, aussi petit que soit A. Cette espérance est portée par un événement de probabilité voisine de A, qu'on n'observe jamais quand A est infime. La cellule compte donc 1 dans le ddl et presque rien dans X².

*Résultat asymptotique* (grands attendus ailleurs) : sous (a), le niveau réel vaut P(χ²_ν > quantile de χ²_(ν+k₀)), avec ν = n − pS − k₀. Pour ν = 8 et k₀ = 5, cela donne 0,43 % ; la simulation donne 0,50 %.

| Option | Pour | Contre |
|---|---|---|
| **(a) garder n − pS, le dire** | règle unique, celle de la relation `independante` ; aucun saut ; aucun rejet artificiel | la p est trop grande : le test voit moins bien un mauvais ajustement |
| (b) n − pS − k₀ | niveau proche du nominal quand la cellule est exactement nulle en double | ne corrige rien pour une cellule à 1e-15, qui a le même défaut ; le ddl saute quand un attendu passe le plus petit double positif, donc selon la plateforme ; ddl aléatoire à la frontière |
| (c) règle générale des attendus faibles | seule vraie solution | demande un seuil et vaut pour toutes les relations ; hors du périmètre de l'issue |

**Recommandation : (a).** L'option (b) a le meilleur niveau dans le seul cas exact, mais elle traite un accident du calcul en double, pas la cause.

**Signes, suites, Wilcoxon : garder « résidu nul ».**
- Une cellule où P(D = 0) vaut presque 1 n'apprend rien. La classer négative ajoute un signe certain et crée des faux rejets.
- Les deux recommandations suivent le même principe : **aucune règle ne dépend du test « A_c vaut 0 en double »** ; les règles publiées s'appliquent aux valeurs calculées, et les statuts le disent.
- *Limite* : une cellule infime mais non nulle est, elle, classée négative. Avec 20 cellules de ce type, le test des signes rejette dans 82 à 100 % des jeux. C'est la faiblesse connue de ce test (« P(r_c > 0) = 1/2 par cellule, ce qui n'est pas H0 (i) »), hors périmètre ici (§ 5).

### 1.4 Textes de statut

Prototypés pour la validation [V] ; non prototypés pour le positionnement. À poser une seule fois et à partager entre `brass` et `glm_reference`.

`R/validation.R`, `statuts_validation_positionnee_ajustee_depuis()`, **7 lignes par méthode** :

| Lignes | Ajout |
|---|---|
| `khi2_pearson/statistique` | « ; terme posé à 0 où D = 0 et A_c est nul en double (sous-dépassement), approximation numérique de sa valeur exacte A_c » |
| `khi2_pearson/ddl`, `deviance/ddl` | après « S segments ; » : « une cellule retenue compte dans n même si son attendu positionné est nul en double ; » |
| `khi2_pearson/p_asymptotique`, `deviance/p_asymptotique` | après la phrase sur les attendus petits : « ; une cellule d'attendu voisin de 0, nul en double compris, compte pour un degré de liberté sans presque rien ajouter à la statistique, ce qui augmente la p » |
| `signes/nuls`, `wilcoxon/nuls` | « ; y compris une cellule à D = 0 dont A_c est nul en double (sous-dépassement), de résidu exact négatif, -A_c » |

> **Note du 28/12/2026** (consignée par `architect`). Trois textes du tableau ci-dessus ont été corrigés par `actuary` pendant le codage de #605 (*rapporté*). Font foi les textes du code, lus dans `R/validation.R`, `statuts_validation_positionnee_ajustee_depuis()`, à `3d24d57` :
> - `khi2_pearson/statistique` : « ; terme posé à 0 où D = 0 et A_c est nul en double (sous-dépassement), approximation numérique de la valeur exacte du terme, égale à l'attendu exact, strictement positif » ;
> - `khi2_pearson/p_asymptotique`, `deviance/p_asymptotique` : « ; une cellule retenue à D = 0, d'attendu voisin de 0, nul en double compris, compte pour un degré de liberté sans presque rien ajouter à la statistique, ce qui augmente la p » ;
> - `signes/nuls`, `wilcoxon/nuls` : « ; y compris une cellule à D = 0 dont A_c est nul en double (sous-dépassement) : son résidu exact, opposé de l'attendu exact, est négatif ».
>
> Motif : A_c désigne la valeur en double, nulle ici ; la valeur exacte est l'attendu exact, positif. La phrase sur la p ne vaut qu'à D = 0. Aucun nombre n'en dépend.

`R/positionnement.R`, sous les deux méthodes (l. 672 et 777, l. 701 et 832) :

| Ligne | Ajout |
|---|---|
| `ajustement/khi2_pearson` | « ; terme posé à 0 où D = 0 et m^ est nul en double (sous-dépassement) » |
| `cellules/attendus_positionnes` | « ; peut être nul en double à E^c > 0 et D = 0 (sous-dépassement), la cellule restant retenue » |

### 1.5 Critères d'acceptation et tests

1. `N4` à l'étape (`brass`, k₀ = 2) : ddl `identical()` à 3 ; p de X² `identical()` à `pchisq(X², 3, lower.tail = FALSE)` ; `signes/nuls` = 2, `signes/effectif` = 3, `wilcoxon/nuls` = 2. Idem sous `glm_reference` (q̃(50) = 1e-97) : ddl 7, un résidu nul.
2. **Absence de saut** : même jeu, cellules poussées ramenées à un attendu infime mais positif → même ddl.
3. Chaque ligne du § 1.4 contrôlée par texte exact, sous les deux méthodes et les deux porteurs de l'état de départ.
4. Mutants à tuer : ddl diminué de k₀ ; cellule classée négative ; cellule retirée de n.
5. Aucun nombre de R1 à R35 ne change.

**Documentation.** Au point (d), remplacer le renvoi « à une issue ultérieure » par la décision et sa raison ; dire l'effet sur la p à S2 et S3 ; citer le constat avec R et EMC.

## 2. #241 : ddl voisin de 0 sous `lissee`

### 2.1 Le défaut

Cas de l'issue reproduit (âges 40, 45, 52, 60 ; z = 3 ; h = 1e-8) : ddl = 5,75e-11, X² = 5,90e-10, p = 6,14e-10, état `produite` [V]. D'autres jeux de quatre âges donnent le même ordre de grandeur.

**Ce n'est pas une approximation médiocre : la p est fausse par construction.**
- *Résultat exact, modèle gaussien linéaire* : soit ε_j les valeurs propres de I − H, H étant la matrice de lissage. Le ddl vaut ν = Σ ε_j, et X² = Σ ε_j² Z_j² : X² décroît comme le carré de ν.
- Or P(χ²_ν > x) ≈ (ν/2) E₁(x/2) quand ν → 0. La p tend donc vers 0 **avec probabilité 1, même quand la table est juste**.
- *Calcul numérique*, une seule valeur propre : le niveau réel dépasse le nominal sous ν = 0,108 (seuil de 20 %), 0,037 (10 %), 0,014 (5 %), 0,0019 (1 %).
- Le statut actuel (« approximation non établie ») ne dit pas que le rejet est certain : il ne suffit pas.

**Constat de simulation.** Constructions entières par `construire_table()`, 19 points, **R = 500 jeux par point, fixe**, EMC 1,0 point à 5 %. Graines 22551001 à 22551019. Le plan prévoyait 1 000 jeux ; ramené à 500 avant le passage pour le coût.

| Lissage | ddl moyen | Rejets X² à 5 % | Rejets X² à 1 % | Rejets signes à 5 % |
|---|---|---|---|---|
| quadratique, 4 âges, h = 1e-8 | 5,7e-11 | **100 %** | **100 %** | **100 %** |
| quadratique, 4 âges, h = 1e-2 | 5,7e-5 | **100 %** | **100 %** | 0,8 % |
| quadratique, 4 âges, h = 1 | 0,0057 | **100 %** | 0 | 0 |
| quadratique, 4 âges, h = 10 ; 100 | 0,056 ; 0,45 | 0 ; 0 | 0 ; 0 | 0 ; 0 |
| quadratique, 4 âges, h = 1e3 ; 1e5 | 1,48 ; 1,99 | 2,4 % ; 9,0 % | 0 ; 2,0 % | 0 ; 0 |
| quadratique, 21 âges, h = 1e-8 | 2,3e-6 | **100 %** | **100 %** | **100 %** |
| quadratique, 21 âges, h = 1e-4 ; 1e-2 | 0,023 ; 2,06 | 0 ; 0 | 0 ; 0 | 0 ; 0 |
| quadratique, 21 âges, h = 1 ; 100 | 24,0 ; 35,3 | 1,0 % ; 3,6 % | 0 ; 0,8 % | 0 ; 0,2 % |
| quadratique, 21 âges, h = 1e4 ; 1e6 | 37,9 ; 38,0 | 67 % ; 72 % | 46 % ; 52 % | 0 ; 0 |
| Poisson, 21 âges, λ = 1e-6 | 8,1e-6 | **100 %** | **100 %** | 0 |
| Poisson, 21 âges, λ = 1e-2 ; 1 | 0,079 ; 5,5 | 0 ; 0 | 0 ; 0 | 0 ; 0 |
| Poisson, 21 âges, λ = 100 ; 1e4 | 28,1 ; 36,4 | 1,6 % ; 2,6 % | 0 ; 0 | 0,2 % ; 0 |

- G² donne les mêmes chiffres, sauf à fort lissage : à h = 1e4, 1e6 et λ = 1e4, il rejette 61, 68 et 3,6 % à 5 %.
- Les 67 et 72 % sont des rejets justifiés : un lissage trop fort éloigne la table de la loi vraie (X² moyen de 61 pour un ddl de 38).
- Les 9 % à ddl 1,99 viennent probablement du même biais [H].

### 2.2 Second défaut, trouvé en instruisant l'issue : signes et Wilcoxon

Sous `wh_quadratique`, une table qui colle aux données laisse un résidu minuscule et **toujours de même signe** : le lissage lit q̂ = D/E^i, alors que l'attendu est E^c(−ln(1 − g)). Mesures sur le jeu de tests [V] :

| Cas | Signes observés | p des signes | p de Wilcoxon | État |
|---|---|---|---|---|
| **interpolation exacte**, 3 âges × 2 segments (ddl = 0) | 0 + / 6 − | **0,031** | 0,036 | `produite` |
| interpolation exacte, 4 âges × 2 segments (z = 4) | 0 + / 8 − | **0,0078** | 0,014 | `produite` |
| cas de l'issue | 0 + / 8 − | **0,0078** | 0,014 | `produite` |
| 42 cellules, h = 1e-8 | 0 + / 42 − | **4,5e-13** | 1,7e-8 | `produite` |

#239 a donc retiré les p de X² et de G² à ddl nul, mais a laissé celles-ci. Sous `positionnee` à ddl nul, les cinq tests sont déjà retirés (`R/validation.R`, bloc `degenere`).

### 2.3 Options et recommandation

| Option | Effet | Textes changés |
|---|---|---|
| **(a) garde-fou ddl < 1 sur les cinq tests** | supprime tous les faux rejets du § 2.2 et ceux du § 2.1 à ddl < 1 | oui, dix références |
| (b) garde-fou ddl < 1 sur X² et G² seuls | laisse les faux rejets des signes et de Wilcoxon | oui, dix références |
| (c) phrase d'avertissement seule | la p fausse reste publiée | oui, dix références |
| (d) statu quo | idem, sans avertissement | non |

**Recommandation : (a).** Comme (a), (b) et (c) demandent toutes la même régénération, le coût ne départage que (d).

**Pourquoi le seuil 1.** C'est une convention de méthode, pas une tolérance de calcul.
- Sous 1, la table laisse aux données moins d'un contraste libre.
- Tous les faux rejets démontrés ou mesurés sont bien plus bas (ν ≤ 0,11).
- Entre 0,11 et 1, le test est prudent : au seuil de 5 %, le niveau réel est de 0,2 % à ν = 0,5, 2,3 % à 0,8 et 4,2 % à 0,95 (une seule valeur propre). Près de 1, on renonce donc à un test encore utilisable : c'est le prix d'un seuil simple. (*Phrase corrigée par `actuary-approfondi` à l'étape (0″), 28/12/2026 ; la première version disait qu'on ne perdait rien d'utile.*)
- À partir de 1, le test ne crée plus de faux rejet de cette nature. *Résultat exact, modèle gaussien* : comme ε_j ≤ 1, X² ≤ Σ ε_j Z_j², et cette somme est plus petite que χ²_ν au sens de l'ordre convexe (gammas de même moyenne, forme plus grande). *Constat de simulation* : sur 60 configurations de valeurs propres pour chacune des sept valeurs de ν testées de 1 à 5, le niveau maximal est de 10,0, 5,0 et 1,0 % aux seuils de 10, 5 et 1 %.
  > **Note du 30/12/2026** (consignée par `architect` ; erreur de justification reconnue par `actuary-approfondi` à la validation de la documentation, *rapporté*). L'ordre convexe ci-dessus est exact, mais il vaut pour **tout ν > 0**, y compris là où le test rejette à tort : à ν = 0,01, avec une seule valeur propre, le niveau réel est de 53 % au seuil de 5 % (*calcul numérique*, refait). Il ne borne donc pas le niveau et **ne justifie pas le seuil 1**. Seul le constat de simulation le porte, dans le modèle gaussien linéaire et sans biais de lissage. La règle est inchangée (M1259). Documentation corrigée par `a7c9c08`.
- Un seuil calé à 0,11 serait défendable, mais plus difficile à expliquer à un certificateur.

**Règle exacte.**
- `lissee` et ddl < 1, inégalité stricte, sur le **ddl total** : c'est lui que lit la loi de référence. Un segment qui interpole à côté d'un segment normal ne déclenche rien.
- Grandeurs mises à `NA`, état `contraint_par_lissage` : p asymptotiques de X² et G² ; signes (`statistique`, `p_asymptotique`, `p_exacte`) ; suites (`esperance`, `variance`, `statistique`, `p_asymptotique`, `p_exacte`) ; Wilcoxon (`variance`, `statistique`, `p_asymptotique`, `p_exacte`).
- Restent produits : statistiques X² et G², ddl, décomptes de signes et de suites, w⁺.
- Constante du module `validation`, par exemple `DDL_MIN_TESTS_LISSAGE <- 1`, citée dans le statut. Ne pas l'ajouter à `parametres` : la structure du résultat changerait.
- Un ddl égal à 1 exactement garde ses p, comme dans le test existant. *Limite* : dans ce cas, une cellule de poids nul est prédite par les autres et son résidu varie plus qu'un Poisson ; l'argument ci-dessus ne la couvre pas [H].

### 2.4 Textes de statut

**Oui, des textes changent : dix références sont à régénérer** (R15 à R21, R25, R26, R35). R21 et R26 en font partie : l'instruction M1250 s'applique.

- `p_asymptotique` de X² et G² :
  - « si ce ddl <= 0 » devient « si ce ddl < 1 » ;
  - ajouter en fin : « ; sous ce seuil, la table laisse aux données moins d'un degré de liberté, et cette p tend vers 0 avec le ddl, même quand la table est juste » (*texte corrigé par `actuary-approfondi` à l'étape (0″), 28/12/2026 : « reproduit presque les données » serait faux à fort lissage quand un seul segment compte d_s + 1 cellules pondérées*).
- Complément commun aux signes, suites et Wilcoxon, ajouter : « ; si n - somme des leviers retenus < 1 : non produit (état contraint_par_lissage) ».
- **« (aucun constat de simulation versé) » devient faux** dès que la présente note est versée. Écrire « n'est pas établi en général ». Sont touchés le statut de p et la fin du paragraphe « Sous la relation `lissee` » de la documentation (issue #245).
- Rapport figé (`R/rapport.R:2696`) : « Si le ddl vaut 0, les p ne sont pas produites » devient « Si le ddl est inférieur à 1, aucune p n'est produite ».
- Commentaires d'états (`R/validation.R`, `ETATS_GRANDEUR_VALIDATION`) : « <= 0 » devient « < 1 ».

Bilan : **14 lignes de statut** changent sous `lissee` [V, prototype].

> **Note du 28/12/2026** (consignée par `architect`, *rapporté*). Le code (`b247c0a`) change **quinze** textes par référence sous `lissee`, et non quatorze : les quatorze statuts, plus `etapes/validation/parametres/hypothese_nulle`, complétée sur avis d'`actuary` : « aucune de ces p n'est produite si n - somme des leviers des cellules retenues < 1 (état contraint_par_lissage) ». Le tableau du § 4 se lit avec cette ligne en plus. Ni la règle ni aucune valeur ne change.

### 2.5 Critères d'acceptation et tests

1. Cas de l'issue : ddl dans (0, 1) ; statistiques et ddl `produite` ; les 14 grandeurs du § 2.3 `NA`, état `contraint_par_lissage`.
2. 42 cellules, z = 3 : h = 1e-8 et h = 1e-3 (ddl 0,69) → non produites ; h = 1e-2 (ddl 5,07) → produites, valeurs inchangées.
3. **Borne**, par appel direct de `statistiques_validation()` : `somme_ddl = n − 1` → produites ; juste au-dessus → non produites.
4. Interpolation exacte (#239) : les 25 configurations gagnent le contrôle des signes, suites et Wilcoxon ; les tests « mélange » et « contribution 1 » passent sans changement.
5. Relations autres que `lissee` : résultats `identical()`.
6. Mutants à tuer : `<= 1` au lieu de `< 1` ; garde-fou étendu à une autre relation ; garde-fou limité à X² et G² ; ddl lu par segment.
7. Rejeu d'une fiche du cas de l'issue identique à la construction.

**Prototype.** Patch commun aux § 1.4 (validation seule) et 2, exécuté sur dix fichiers de tests (623 assertions) : **4 échecs, tous des contrôles de textes**, à mettre à jour :
- `test_validation_lissee.R` : statuts (A) et phrase du rapport (D) ;
- `test_vocabulaire_rapport.R` : empreinte #479 ;
- `test_vocabulaire_transition.R` : empreinte #460.

Les batteries complètes n'ont pas été lancées.

**Contrat.** L'ADR 0017, point 5.6, décrit la règle à ddl nul : une annotation d'`architect` est à prévoir. `VERSION_FICHE`, format du plan et structure du résultat inchangés.

## 3. Avis sur #231 : p de Monte-Carlo sous `lissee`

**Verdict : pertinent, à compléter avant tout code ; son absence en v1 est acceptable.**

### 3.1 Ce que cela apporterait

Prototype hors package, un segment de 21 âges, `wh_quadratique`, h déclaré, relissage à chaque tirage. R = 1 000 jeux et B = 199 tirages, fixes ; EMC 0,7 point. Graines 22552001 à 22552006 et 22552011 à 22552016. Les six lignes à partir de h = 1e5 et « q linéaire » viennent d'un passage complémentaire, décidé après lecture du premier.

| Loi vraie, h | ddl | Rejets khi-deux à 5 % | Rejets bootstrap à 5 % |
|---|---|---|---|
| Gompertz, 1e-8 à 1e-2 | ≤ 1,3e-4 | 100 % | 0 |
| Gompertz, 1 | 0,013 | 0 | 0 |
| Gompertz, 100 | 1,12 | 0 | 0 |
| Gompertz, 1e4 | 12,2 | 1,4 % | 4,8 % |
| Gompertz, 1e5 | 15,8 | 3,1 % | 4,9 % |
| Gompertz, 1e6 | 17,7 | 5,3 % | 6,1 % |
| Gompertz, 1e8 (lissage trop fort) | 19,0 | 53 % | 50 % |
| q linéaire, 1e4 | 12,2 | 1,5 % | 4,3 % |
| q linéaire, 1e6 | 17,7 | 3,2 % | 3,5 % |
| q linéaire, 1e8 | 19,0 | 6,5 % | 5,8 % |

- **Gain** : un niveau plus proche du nominal pour un lissage intermédiaire, là où le khi-deux rejette trop peu.
- **Pas de gain visible** pour détecter un lissage trop fort : les deux le voient.
- **Ne règle pas #241** : à petit ddl, le bootstrap ne rejette jamais. Il tire dans une table qui contient déjà le bruit des données. Le garde-fou resterait nécessaire.

### 3.2 Conditions pour une implémentation

1. **Hypothèse nulle nommée** : « la force vraie est celle de la table lissée ». Un rejet peut venir d'un lissage trop fort, non d'une erreur de données.
2. **Statut** : constat de simulation. **Ne pas reprendre** « niveau exact sous H0 (i) » de la relation `independante` : cette garantie tombe quand la loi des tirages est elle-même estimée.
3. **Rejouer tout le lissage** à chaque tirage : même méthode ; h déclaré gardé ; h **rechoisi** s'il vient de la LAML, dans le même intervalle. Le garder fixe négligerait la variabilité de son choix [H, non mesuré].
4. **Exposition** : E^c fixe ; règle à écrire pour E^i, qui dépend des décès sous `wh_quadratique` (prototype : E^i* = E^c + D*/2).
5. **Tirages refusés** (non-convergence, segment sans décès) : comptés et restitués, jamais remplacés en silence.
6. **Mêmes fonctions** pour l'observé et les tirages (`statistiques_test()`, `pvaleur_monte_carlo()`), EMC restituée, graine distincte de celle du bootstrap par têtes.
7. **Ne pas réemployer les réplications de l'étape `incertitude`** : elles rééchantillonnent les têtes observées, donc pas sous l'hypothèse nulle. Elles donnent un intervalle, jamais une p.
8. **Unité contrat** : un tirage de Poisson ignore la dépendance entre contrats d'une même tête ; le statut doit le dire.
9. **Domaine de validité** fixé par un constat avant livraison : petits ddl, LAML, `wh_poisson`, segments multiples, puissance.
10. **Architecture** : le module `validation` n'appelle pas `lissage` ; la boucle revient à l'orchestration, sur le modèle de l'ADR 0028. ADR ou annotation requis.
11. **Coût** : 250 à 300 s pour 999 relissages sous la LAML [R, § 1.79].

**Ordre conseillé.** Traiter d'abord `positionnee` après `brass` ou `glm_reference` (M1053). Le modèle y est à nombre fini de paramètres estimés par maximum de vraisemblance, cadre voisin de celui de Genest et Rémillard (2008) : bootstrap paramétrique valide pour des estimateurs « réguliers ». Le constat du § 1.2 en montre l'utilité : G² y rejette 7 % au lieu de 5 % quand les attendus sont modestes. Rien ne dit que ce résultat s'étend à un lissage pénalisé [N].

### 3.3 L'absence en v1 est-elle acceptable et bien dite ?

**Acceptable.**
- Aucune exigence ne la demande : E2.12, E2.14 et E2.20 lues, ainsi que les occurrences de « Monte-Carlo » dans `docs/exigences.md` [V].
- Le garde-fou de #241 retire le seul cas trompeur démontré.
- Au-delà, le khi-deux est le plus souvent prudent et détecte un lissage trop fort.

**Bien dite, à deux corrections près**, toutes deux faites par #241 : la mention « aucun constat versé » et la phrase sur le ddl nul. L'état `non_etabli_sous_lissage` et son texte (« la table devrait être réajustée sur chaque réplique ») sont exacts.

## 4. Références et avant / après prévisible

| Références | Grandeur | Avant | Après | Cause |
|---|---|---|---|---|
| R28, R29 | nombres, ddl (138 et 136), p, états | — | **identiques** | plus petit attendu : 0,096 et 0,045, aucune cellule nulle [V] |
| R28, R29 | statuts de validation | 7 lignes | complétées | #605 |
| R28, R29 | statuts de positionnement | 2 lignes | complétées | #605 |
| R15 à R21, R25, R26, R35 | nombres, ddl (129,5 à 135,1), p, états | — | **identiques** | ddl très supérieurs à 1 [V] |
| les mêmes | statuts de validation | 14 lignes | modifiées | #241 |
| R21, R22, R26 | textes « aucun intervalle » | — | modifiés | M1250 |

**Hors des références**, un verdict change seulement sous `lissee` à ddl < 1 : les p deviennent `NA`. Exemple : cas de l'issue, p de X² 6,1e-10 → `NA` ; p des signes 0,0078 → `NA`.

Une seule régénération, en (R1), après #605 et #241.

## 5. Hors périmètre, à examiner

Sous `brass` et `glm_reference`, de nombreuses cellules à attendu très inférieur à 1 font rejeter à tort le test des signes (jusqu'à 100 % des jeux avec 20 cellules infimes sur 30). Le diagnostic qui l'expliquerait, `signes/esperance_positifs_h0`, n'y est pas produit. Aucune référence n'est touchée. Le sujet relève de la règle générale des attendus faibles et intéresse `claude/suivi-experience`, qui réemploiera ces tests.

## 6. Sources, scripts, reproductibilité

**Publications.** Vues par un moteur de recherche ; **texte intégral non ouvert**, éditeurs inaccessibles depuis la session. À relire avant toute citation dans la documentation. Aucune conclusion ci-dessus ne repose sur elles seules.
- C. Genest, B. Rémillard, « Validity of the parametric bootstrap for goodness-of-fit testing in semiparametric models », *Annales de l'I.H.P., Probabilités et statistiques*, 44(6), 2008, p. 1096-1127, doi:10.1214/07-AIHP148.
- W. Härdle, E. Mammen, « Comparing nonparametric versus parametric regression fits », *Annals of Statistics*, 21(4), 1993, p. 1926-1947, doi:10.1214/aos/1176349403. Le résumé rapporté dit que le bootstrap ordinaire échoue pour leur statistique : une raison de plus de ne rien livrer sans constat.

**Scripts** (`2026-12-28-b76-specification-605-241-avis-231-actuary-scripts.md`) : plans `plan_605.md`, `plan_241.md`, `plan_231.md` ; `sim605.R`, `controle605.R`, `sim241.R`, `base241.R`, `signes241.R`, `exact241.R`, `conf241.R`, `sim231.R`, `sim231b.R`.

**Graines employées** : 22550001 à 22550052 (essai) ; 22550101 à 22550152 ; 22551001 à 22551019 ; 22552001 à 22552016 ; 22553001 à 22553049 ; 22554000 et 22554001.
