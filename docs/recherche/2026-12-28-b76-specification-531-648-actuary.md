# Spécification de #531 (marge par quantile du bootstrap par têtes) et du constat de couverture qui l'accompagne (B76, étape (0′), consultation B)

> *Rédigé par l'agent actuary-approfondi (IA)*, 28/12/2026. Code lu et exécuté : `git archive af4faee`, R 4.3.3, hors plateforme de référence. Scripts : `2026-12-28-b76-specification-531-648-actuary-scripts.md`. Noms d'étapes, de paramètres et de colonnes nouveaux : indicatifs, forme à fixer par `architect`.
> Repères : **[V]** vérifié (mesure exécutée ou lecture du code) ; **[H]** hypothèse ; **[NV]** non vérifié.

## 1. Conclusion

1. **Définition recommandée.** La table au quantile p est la table estimée dont l'intensité est multipliée par un facteur unique k_p. Ce facteur est calé pour qu'une rente déclarée atteigne son quantile p dans les réplications.
2. **Limite principale.** Ce quantile ne mesure que l'incertitude d'estimation. Sur une table fermée, il ne protège pas contre le choix de la loi de fermeture. Mesure sur la rente viagère à 65 ans, à 2 %, risque de longévité, p = 0,95 (constat de simulation) :
   - sous Denuit-Goderniaux, la marge atteint la vraie valeur dans **61 %** des portefeuilles (97 portefeuilles, EMC 5 points) ;
   - sous Kannisto K1, dans 100 % (45 portefeuilles).
   - L'outil doit le dire dans un avertissement, pas seulement dans la documentation.
3. **La rente choisie compte autant que p.** Le facteur vaut 0,93 pour une rente viagère à 65 ans, et 0,82 pour une rente temporaire de 45 à 64 ans.
4. **Le recoupement SMR du plan est à préciser** (§ 1.79, point 6). k_p n'est exactement le quantile de θ\*/θ̂ que si le quantile tombe sur une réplication, donc sans interpolation (§ 7).

## 2. Les lectures de « la table au quantile p » (point 1)

Notations :
- q̂ : table avant marge ; m̂ = −ln(1 − q̂) ;
- q^b, b = 1…U : réplications utiles ; k refusées sur B demandées, f = k/B ;
- G : rente déclarée ; G^b = G(q^b).

| Lecture | Définition |
|---|---|
| **A**, réplication | la réplication dont G^b a le rang ⌈pU⌉ (risque de longévité) |
| **B**, facteur | q′ = 1 − (1 − q̂)^k, avec k solution de G(q′) = Q_p(G) |
| **C**, âge par âge | à chaque âge, le quantile de q_x (1 − p en longévité, p en décès) |
| **D**, moyenne conditionnelle | moyenne de ln m_x sur les 21 réplications voisines du rang de A |

**Comparaison** [V], constat de simulation :
- 100 portefeuilles de 12 000 têtes, dont 97 avec intervalle ;
- lissage quadratique 40-90 ans, fermeture de Denuit-Goderniaux, 400 réplications ;
- p = 0,95, risque de longévité, calage sur la rente viagère à 65 ans, à 2 %.

| Critère | A | **B** | C | D |
|---|---|---|---|---|
| Niveau atteint sur la rente de calage (%) | 95 | **95** | 99 | 95 |
| Niveau sur la rente viagère à 45 / 75 / 85 ans (%) | 83 / 89 / 84 | **94 / 91 / 92** | 100 / 96 / 95 | 88 / 91 / 87 |
| Niveau sur la rente temporaire de 45 à 64 ans (%) | 53 | **72** | 98 | 53 |
| Âges estimés (90 ans au plus) où la marge va à l'envers (%) | 22 | **0** | 0 | 14 |
| Écart type de ln q à 50 ans d'une graine à l'autre | 0,14 | **0,005** | 0,019 | 0,041 |

- « Niveau » : rang de la grandeur de la table obtenue parmi les réplications.
- En risque de décès, l'ordre des lectures est le même ; A va à l'envers à 28 % des âges, D à 27 %.
- Dernière ligne : un seul portefeuille, 49 blocs de 400 réplications.

**Conséquences**
- **A** est une table que la méthode peut vraiment produire, fermeture comprise. Mais sa forme par âge est celle d'un tirage. Changer la graine change la table de 14 % à 50 ans, et elle est moins prudente que la table estimée à un âge sur cinq. À écarter.
- **B** est stable, monotone en p et prudente à tous les âges dès que k_p va dans le sens du risque. Limite : l'écart est le même en ln m à tous les âges. **Elle n'atteint le niveau p que pour la rente déclarée**, pas pour une autre.
- **C** est prudente à chaque âge, mais dépasse p sur toute rente. Elle combine les âges, ce que le statut des bornes interdit (`R/fermeture.R`, `STATUTS_INCERTITUDE`). Elle répond à une autre question : « chaque taux est-il prudent ? ».
- **D** garde la forme de l'incertitude, mais va à l'envers à 14 % des âges et demande une fenêtre arbitraire. Aucune référence retrouvée.
- Sous le SMR sans fermeture, A, B et C coïncident (exact, à l'interpolation du quantile près).

**Avis : B.** Le penchant d'`architect` est confirmé par la mesure, avec deux corrections :
- l'atout de B n'est pas de « garder l'allure », mais d'être stable et de ne jamais aller à l'envers selon l'âge ;
- `provenance_facteur` n'a pas à devenir conditionnel (§ 3).

**Statut de k_p.** G(q′) est la borne percentile unilatérale de niveau p pour G. Résultat asymptotique en nombre de têtes, calculé par simulation. L'erreur de niveau d'une borne unilatérale est plus lente à disparaître que celle d'un intervalle bilatéral [H, résultat classique non recherché pour cette note].
- Mesure hors moteur, SMR, 110 décès, 3 999 portefeuilles, p = 0,95 [V] : 95,7 % en longévité, 94,6 % en décès (EMC 0,3 et 0,4) ; intervalle bilatéral : 94,8 %.

## 3. Grandeur, âge, taux et sens de p (point 2)

**Grandeur unique : la rente.** `facteur_rente()` est réemployée, sans nouvelle somme de survie (M648), à l'âge x, au taux i, pour une durée n ou viagère, sous la convention `convention_paiement` déjà déclarée.
- **L'espérance de vie n'est pas un choix distinct** : au taux 0, la rente à échoir vaut 1 + e_x et donne exactement le même facteur (exact ; écart mesuré 0 [V]).
- **La durée est nécessaire.** Une garantie décès jusqu'à 65 ans ne se cale pas sur une rente viagère. Facteurs mesurés [V] :

| Calage | Longévité | Décès |
|---|---|---|
| viagère à 45, 65, 75, 85 ans | 0,931 ; 0,934 ; 0,918 ; 0,923 | 1,071 ; 1,069 ; 1,086 ; 1,080 |
| temporaire de 45 à 64 ans | **0,818** | **1,184** |

**Sens de p.** p est un niveau de prudence, 0,5 < p < 1, et le risque est déclaré :
- `longevite` : cible Q_p(G), en général k < 1 ;
- `deces` : cible Q_{1−p}(G), en général k > 1.

Sans risque déclaré, un utilisateur en décès qui écrit 0,95 obtiendrait un abattement sans le voir. Ce paramètre n'est pas le `sens` écarté par l'ADR 0024, point 2.5 (d) : là, k était déclaré et disait déjà le sens.

**Paramètres**, tous sans défaut, sous une valeur nouvelle de `echelle` (indicatif `intensite_quantile`), qui devient gouvernant :

| Paramètre | Type | Domaine |
|---|---|---|
| `quantile` | double, un par table | 0,5 < p < 1 |
| `risque` | chaîne unique | `longevite` ou `deces` |
| `age_quantile` | double entier unique | âge x de la rente, présent dans chaque table |
| `duree_quantile` | double | `numeric(0)` explicite (viagère), ou un entier n ≥ 1 |
| `taux_quantile` | double unique | fini, ≥ 0 |
| `facteur` | — | **sans objet** sous cette valeur (refus `parametre_inattendu`) |
| `provenance_facteur` | inchangé, **requis sous toutes les formes** | justifie ici p, la rente et le risque |

- `provenance_facteur` reste requis pour deux raisons : le choix de p doit avoir sa provenance, et la colonne existante de `x$table$marge` reste remplie.
- `duree_quantile` ne peut pas dépendre d'un second gouvernant, lui-même conditionnel : `controler_parametres_condition()` ne l'admet pas [V, lecture]. D'où `numeric(0)`, comme `variantes_age_fin_table`.
- L'échelle `qx` n'est pas proposée : le plafonnement à 1 y romprait le recoupement exact.

## 4. Formules et calcul

**Quantile** : type 7, celui des bornes de l'étape `incertitude`. h = (U − 1)π + 1 ; Q(π) = G_(⌊h⌋) + (h − ⌊h⌋)(G_(⌊h⌋+1) − G_(⌊h⌋)). π = p en longévité, 1 − p en décès.

**Facteur** : κ(g) est la solution en k de G(1 − (1 − q̂)^k) = g ; k_p = κ(Q(π)).
- G décroît strictement en k dès qu'un âge utile a 0 < q̂ < 1 : la solution est unique si elle existe (exact).
- Dichotomie sur ln k : intervalle [−1, 1] doublé jusqu'à [−32, 32], puis réduit à une largeur de 1e-14. Mesure [V] : 48 itérations, 3 ms, résidu relatif 9e-16.
- Pas de `uniroot()` : une dichotomie fixe sa propre précision.
- ***Note du 28/12/2026, étape (0″)*** (`actuary-approfondi`, examen des annotations d'ADR, constat C2 ; transcrite par `architect-approfondi`). La dichotomie sur ln k part d'un intervalle centré sur 0 et s'arrête dès que la rente égale la cible en double précision : si la cible est la rente de la table avant marge, k vaut exactement 1. Sans cette règle, elle rendait ln k = −3,6e-15 [V] : la table n'était pas copiée, et le critère n° 11 du § 8 échouait.
- Table marginée : `appliquer_marge(q̂, k_p, "intensite")`, sans changement de cette fonction.

**Erreurs Monte-Carlo**, δ = √(p(1 − p)/U) :
- de la rente : [Q(π + δ) − Q(π − δ)]/2 ;
- du facteur : |κ(Q(π + δ)) − κ(Q(π − δ))|/2.
- Statut : asymptotique en U. Contrôle [V], un portefeuille, 49 blocs de 400 : écart type vrai 0,0043, erreur restituée 0,0044.

**Part de la loi bootstrap couverte**, réplications refusées comprises : de p(1 − f) à p(1 − f) + f. Au seuil d'un quart et p = 0,95 : de 71 à 96 %. À restituer.

**Coût** [V] : 0,05 ms par réplication pour G ; négligeable devant le bootstrap.

## 5. Nombre de réplications (point 3)

**Règle** : B(1 − p) ≥ 10, à 1e-9 près, sur les réplications demandées. C'est la règle de l'étape `incertitude` (M1243) pour une seule borne. Les nombres indicatifs du plan sont confirmés.

| p | Minimum | Erreur sur la marge au minimum | À 1 000 |
|---|---|---|---|
| 0,75 | 200 (plancher de l'étape) | 14 % | 6 % |
| 0,90 | 200 (plancher de l'étape) | 9 % | 4 % |
| 0,95 | 200 | 9 % | 4 % |
| 0,975 | 400 | 7 % | 4 % |
| 0,99 | 1 000 | 5 % | 5 % |
| 0,995 | 2 000 | 4 % | refusé |

Erreur Monte-Carlo de ln k_p rapportée à |ln k_p|, *calculée* sous une loi normale. La documentation conseille au moins 1 000.

## 6. Plusieurs tables, cas limites, refus (point 5)

**Un quantile par table** (sexe, segment), chacun lu sur sa propre loi. Raisons :
- c'est la règle de `facteur` (M914) ;
- une grandeur commune demanderait une structure d'effectifs déclarée.

À écrire : p ne vaut que table par table. La probabilité que toutes les tables soient prudentes ensemble est plus faible. Pour un engagement qui les additionne, le niveau global n'est pas p. Sous une table unique par combinaison, le quantile porte sur la table unique.

**Refus au plan**

| Code | Condition |
|---|---|
| `marge_quantile_sans_incertitude` | pas d'étape `incertitude` au plan |
| `marge_quantile_invalide` | `quantile` hors de ]0,5 ; 1[, type ou longueur ; le message rappelle le rôle de `risque` |
| `marge_risque_invalide` | hors de `longevite`, `deces` |
| `marge_grandeur_invalide` | âge, durée ou taux hors du domaine |
| `marge_quantile_replications_insuffisantes` | B(1 − p) < 10 ; le minimum est cité |

**Refus à l'exécution**

| Code | Condition |
|---|---|
| `marge_quantile_sans_intervalle` | étape `incertitude` à l'état `non_produite` |
| `marge_quantile_grandeur_hors_table` | âge absent d'une table, ou rente temporaire tronquée par la fin d'une table non fermée |
| `marge_quantile_sans_dispersion` | étendue des G^b ≤ 1e-12 × leur maximum (exemple : durée 1 à échoir [V]) |
| `marge_quantile_facteur_introuvable` | aucune solution dans [e⁻³², e³²] (exemple : q̂ = 1 estimé avant la fin [V]) |

***Note du 29/12/2026*** (`actuary`, relance sur la saturation). `marge_quantile_facteur_introuvable` est aussi levé quand la cible est à 1e-12 près, en valeur relative, d'une limite de la rente : q = 0 partout où q̂ < 1 (k tend vers 0), ou q = 1 partout où q̂ > 0 (k tend vers l'infini). Aucun facteur fini n'atteint ces limites en arithmétique exacte ; en double précision, la dichotomie en rendait un par arrondi. Exception : cible égale à la rente avant marge, k = 1. La même règle vaut pour les deux facteurs de `emc_facteur`, alors NA.

Message de `marge_quantile_sans_intervalle` :
> « Marge par quantile : %d réplications sur %d refusées, plus d'un quart ; l'étape incertitude ne rend aucun intervalle et aucun quantile n'est défini. Retirer la marge par quantile, déclarer un facteur, ou revoir la plage d'âges, la méthode ou le paramètre de lissage. »

**Cas admis**
- *k_p = 1 exactement* : copie de la table ; la marge reste **non neutre** (E2.16). L'avertissement dépend donc de la forme, non de `facteur != 1`.
- *Table non fermée* : convention R1, comme aujourd'hui.
- *k_p à l'envers du risque* : possible pour p proche de 0,5 si les réplications sont décalées. Ni plancher, ni refus ; avertissement. Jamais observé à 0,95 sur 97 portefeuilles.

**Avertissements**

| Code | Condition | Texte |
|---|---|---|
| `marge_usage_best_estimate` | usage comprenant le best estimate, **toute** marge par quantile ; dénombre toutes les tables | texte actuel ; seule la parenthèse change : « (forme : quantile %s de l'incertitude d'estimation, risque de %s ; facteur calculé : %s) » |
| `marge_quantile_zone_fermee` | la rente de calage lit un âge remplacé ou extrapolé | « Marge par quantile calée sur une rente qui lit la zone fermée : le quantile ne tient pas compte du choix de la loi de fermeture, de ses âges ni de ses paramètres. Constat de simulation : selon la loi de fermeture, une marge déclarée à 95 % peut ne pas atteindre la vraie valeur de la rente dans une forte part des portefeuilles. » |
| `marge_quantile_sens_contraire` | k_p > 1 en longévité, k_p < 1 en décès | « Table(s) %s : le facteur obtenu va à l'encontre du risque déclaré ; les réplications sont décalées par rapport à la table estimée. » |

## 7. Restitution, statuts, recoupement (points 4 et 6)

**Élément `resultat$quantile`**, présent sous cette forme seulement, une ligne par table :
- clés, `quantile`, `risque`, `age`, `duree` (NA si viagère), `taux`, `convention_paiement`, `replications_utiles` ;
- `grandeur_avant` (G(q̂)), `ecart_type_grandeur`, `grandeur_quantile`, `emc_grandeur`, `grandeur_apres` ;
- `facteur_marge`, `emc_facteur`, `masse_min`, `masse_max`.

`x$table$marge` ne gagne aucune colonne : `facteur_marge` porte k_p, et `echelle` dit qu'il est calculé.

**Statut du facteur**
> « k, facteur calculé par l'outil : multiplie l'intensité de la table de sorte que la rente déclarée (âge %s, durée %s, taux %s) atteigne son quantile %s dans les réplications utiles du bootstrap par têtes, risque de %s. Borne percentile unilatérale. Statut asymptotique en nombre de têtes, calculée par simulation, erreur Monte-Carlo restituée à part ; niveau non garanti. Le quantile ne vaut que pour cette rente et pour cette table : ni pour une autre rente, ni âge par âge, ni pour l'ensemble des tables. Il est conditionnel à l'acceptation du plan. Il ne couvre pas : le biais de lissage ; l'écart de forme du positionnement et l'erreur de la table de référence ; le choix de la loi de fermeture, de ses âges et de ses paramètres ; l'évolution future des taux ; les fluctuations futures des décès. »

**Statut de la table après marge**
> « transformation déterministe de la table avant marge par un facteur calculé, lui-même affecté d'une erreur Monte-Carlo ; ce n'est pas une estimation de la loi de la transition. »

**À ne pas écrire** : « table prudente à 95 % », « probabilité de 95 % que la table soit suffisante ».

**Textes actuels qui seraient faux sous cette forme** [V, lecture]. Chacun demande une variante, l'actuel restant inchangé pour R25 à R27 :
- `STATUTS_MARGE` : `facteur_marge` (« convention de l'utilisateur, déclarée ») et `qx_apres` (« sans être quantifiée ») ;
- `SORTIES_TABLE_APRES_MARGE` : « k étant une convention de l'utilisateur » ;
- `REGLES_MARGE` : `copie_facteur_un` (« neutre si et seulement si tous les facteurs valent 1 ») ;
- mentions du rapport `marge_usage`, `marge_echelle_intensite`, `table_apres_marge`.

**Recoupement exact sous le SMR**, sans fermeture ni arrondi. m^b = θ\*_b m^réf, donc G^b est une fonction décroissante de θ\*_b.
- **Exact si h est entier** : k_p = θ\*_(j)/θ̂. Avec B = 401, h est entier pour p = 0,90, 0,95 et 0,975 dans les deux sens. Écart relatif mesuré : au plus 1,9e-14, à 30 comme à 65 ans [V].
- **Sinon**, k_p est entre les deux valeurs voisines θ\*/θ̂. Interpoler sur G ou sur θ ne donne pas le même nombre : écart mesuré de 4,9e-8 à B = 400, p = 0,975 [V].
- **Second recoupement** : à B = 401, p = 0,975 et niveau 0,95, la table marginée est, âge par âge, la borne de l'étape `incertitude`. Écart au plus 1,5e-14 [V].
- **Recoupement asymptotique** : ln k_p ≈ ∓z_p √Σ(d_h − θ̂a_h)²/D. À 1 587 décès et B = 2 000 : écarts de 1,5 et 5,6 %, pour une erreur Monte-Carlo de 3 % [V].

## 8. Critères d'acceptation et tests de #531

| N° | Critère | Attendu |
|---|---|---|
| 1 | Plans sans la forme par quantile | `x$table`, `etapes$marge`, R1 à R35 inchangés |
| 2 | Matrice imposée à `calculer_marge()`, deux tables | cible égale à `quantile(type = 7)` ; G(q′) = cible à 1e-12 ; k et EMC recalculés dans le test |
| 3 | SMR, B = 401, p = 0,90, 0,95 et 0,975, deux risques | k = θ\*_(j)/θ̂ à 1e-12 |
| 4 | SMR, B = 401, p = 0,975, niveau 0,95 | table = bornes à 1e-12 |
| 5 | SMR, B = 400, h non entier | k entre les deux θ\*/θ̂ voisins |
| 6 | p croissant | rente après marge croissante en longévité, décroissante en décès |
| 7 | Taux 0, à échoir contre échu | même facteur à 1e-12 |
| 8 | Deux tables, ordre des désignateurs inversé | même facteur pour chaque table |
| 9 | Avec et sans la marge | `etapes$incertitude` `identical()` ; matrice absente de l'objet et de la fiche |
| 10 | Chaque refus atteignable | par `construire_table()` et `rejouer_fiche()` |
| 11 | k_p = 1 par matrice imposée, usage best estimate | table copiée, avertissement émis |
| 12 | B et p de part et d'autre du minimum (199 et 200 ; 999 et 1 000 à 0,99) | refus, puis admis |
| 13 | k refusées = B/4, puis B/4 + 1, par substitut | marge rendue, puis refus |
| 14 | Table fermée, rente temporaire en deçà de l'âge de raccordement, puis viagère | pas d'avertissement de zone fermée, puis avertissement |

**R36** : plan de R35 (deux tables, Denuit-Goderniaux, 400 réplications, 17 refus) avec la marge à p = 0,95, risque de longévité, rente viagère à 65 ans, à 2 %, usage tarification et best estimate.

## 9. Constat de couverture (point 7)

Hors CI, par extension de `tests/mesures/constat_couverture_bootstrap.R`. B = 400, niveau 0,95, une seule table, générateur de B75 (entrée de 20 à 75 ans, rachat 5 %, observation 2015-2024).

### 9.1 Scénarios

| Scénario | Loi vraie | Méthode | Portefeuilles |
|---|---|---|---|
| **F1 à F4** | Gompertz-Makeham (GM) de B75 | lissage quadratique de C2 (40-90 ans, h = 1e4, 12 000 têtes), puis Denuit-Goderniaux, Kannisto K1, Kannisto K2, Coale-Kisker | 300, les mêmes pour les quatre |
| **F5 à F8** | GM jusqu'à 80 ans, puis Kannisto raccordée en niveau et en pente | idem | 300, idem |
| **P1** | TH 00-02, q = 1 à partir de 110 ans | `wh_poisson`, 20-90 ans, z = 3, λ = 1e6, 12 000 têtes | 300 |
| **P2** | idem | idem, λ = 1e10 | 300 |
| **P3** | GM | idem, λ = 1e6 | 300 |
| **M1** | GM | SMR de C1, 2 100 têtes, avec marge | 1 000 |

- **Réglages de fermeture** : raccordement à 86 ans, ajustement 75-90 ans, fin de table à 120 ans. Coale-Kisker : âge terminal 110 ans, force 0,9, fenêtre de −4 à +3.
- **Pourquoi deux lois vraies en F.** Sous GM seule, une fermeture qui freine la mortalité échoue par construction. Le constat jugerait la loi choisie, non l'intervalle. À noter : la force déclarée de 0,9 est proche de GM à 110 ans (0,94), loin de la seconde loi (0,54).
- **Pourquoi TH 00-02 en P.** Sous GM, le choix de λ se voit mal : la LAML va à sa borne haute 3 fois sur 8 [V]. Une bosse aux jeunes âges révèle le biais de lissage. λ = 1e6 est du même ordre que les choix de la LAML hors borne (de 1e6 à 7e6 sous TH) ; 1e10 est un lissage trop fort.
- **Marge** : mesurée dans tous les scénarios, sans construction supplémentaire. p = 0,75 et 0,95, deux risques. Trois rentes à 2 % : viagère à 65 ans, viagère à 85 ans, temporaire de 45 à 64 ans.

### 9.2 Grandeurs restituées, avec leur EMC
- Couverture des intervalles contre la loi vraie et contre la moyenne de la méthode. Tranches F : 40-85, 86-90, 91-95, 96-105, 106-119 ans ; tranches P : celles de C5. Âges `sans_dispersion` à part.
- Marge : part des portefeuilles où la rente après marge atteint celle de la loi vraie ; idem contre la moyenne des rentes de la méthode.
- Portefeuilles refusés ou sans intervalle ; facteur moyen.
- EMC à 95 % : 1,3 point pour 300 portefeuilles, 0,7 pour 1 000. À 50 % : 2,9 pour 300.

### 9.3 Règle d'arrêt, fixée avant le passage
Nombres de portefeuilles et graines fixés ; aucun arrêt anticipé, aucune relance.

- **R-a, M1 contre la loi vraie**, 4 comparaisons : arrêt si |c − c_réf| > 3√(EMC² + EMC_réf²). Références calculées hors du moteur (3 999 portefeuilles, 400 réplications) :

| p | Longévité | Décès |
|---|---|---|
| 0,75 | 77,0 (0,7) | 75,0 (0,7) |
| 0,95 | 95,7 (0,3) | 94,6 (0,4) |

  Seuils attendus : environ 4,5 points à 0,75 et 2,3 à 0,95.
- **R-b, F1 à F8 contre la moyenne de la méthode** : arrêt si c + 3 EMC < 90, pour chaque tranche au-delà de 85 ans et pour la marge à 0,95 (rente viagère à 65 ans, deux risques). Elle ne détecte qu'une couverture sous 86 % environ.
- Un arrêt renvoie le tableau entier à `actuary`. Les comparaisons à la loi vraie en F et en P sont **descriptives** : un écart y est un résultat, non un défaut du code.

### 9.4 Lecture, fixée d'avance

| Constat | Phrase admise |
|---|---|
| \|c − niveau\| ≤ 3 EMC | « compatible avec le niveau, dans ce scénario » |
| c + 3 EMC < niveau | « sous le niveau, dans ce scénario » |
| c − 3 EMC > niveau | « au-dessus du niveau, dans ce scénario » |

- Loi vraie manquée et moyenne de la méthode couverte : « l'écart vient de la méthode ou de la loi de fermeture, non du tirage ».
- Interdit : classer les fermetures entre elles ; étendre à un autre portefeuille, une autre loi, un autre λ ou un autre p.
- Alignement : `marge_quantile_zone_fermee`, documentation, limites du rapport figé.

### 9.5 Budget
Temps de calcul mesurés par portefeuille [V] : Denuit-Goderniaux 7,4 s ; K1 7,2 s ; K2 7,4 s ; Coale-Kisker 5,7 s ; `wh_poisson` 7,1 s ; SMR 2,3 s.

| Scénarios | Calcul | Total |
|---|---|---|
| F1 à F8 | 2 × 300 × 27,7 s | 4,6 h |
| P1 à P3 | 3 × 300 × 7,1 s | 1,8 h |
| M1 | 1 000 × 2,3 s | 0,6 h |
| **Ensemble** | | **7,0 h de calcul** |

Avec trois processus sur machine libre : environ 2 h 30. Sur une machine partagée, les durées ont triplé pendant une de mes mesures : prévoir jusqu'à 7 h.
**Repli** si le temps manque : retirer P3, puis F5 à F8 pour Coale-Kisker. Ne pas réduire le nombre de portefeuilles.

**Graines** : la plage de B76 est entamée par le présent travail. Proposer **22 562 000 à 22 569 999** (`grep` : aucune graine 2256xxxx dans le dépôt [V]).

### 9.6 Prototype : ordre de grandeur, à citer comme tel
Part des portefeuilles où la marge à 0,95 atteint la cible, loi vraie GM. EMC à 95 % : 2,2 points (DG, 97 portefeuilles), 3,2 (K1, 45).

| Rente | DG, longévité : vraie / moyenne | DG, décès | K1, longévité | K1, décès |
|---|---|---|---|---|
| viagère à 65 ans | **61** / 94 | 100 / 97 | 100 / 93 | 84 / 98 |
| viagère à 85 ans | **0** / 93 | 100 / 99 | 100 / 96 | 76 / 98 |
| temporaire de 45 à 64 ans | 96 / 96 | 92 / 91 | 98 / 98 | 91 / 91 |

Le tirage fait son travail, puisque la moyenne de la méthode est atteinte. Sur une table fermée, c'est la loi de fermeture qui décide du reste.

### 9.7 Règles fixées avant le passage

***Note du 29/12/2026*** (`actuary-approfondi`), **fixée avant le passage**, aucune graine du constat tirée. Elle complète les § 9.1 à 9.4 ; scénarios, nombres de portefeuilles et graines sont inchangés.

1. **R-a** porte sur la rente viagère à 65 ans. Sous le SMR, le choix de la rente est sans effet, à l'interpolation du quantile près. Les références ne comptant aucun refus, R-a arrête aussi si une part porte sur moins de 1 000 portefeuilles.
2. **Dénominateur** : portefeuilles qui rendent la mesure. Un refus n'est pas compté comme « non atteint » ; il est compté à part, par motif. Toute part se cite avec son effectif et vaut sous condition d'acceptation. Une grandeur non mesurable arrête la règle qui l'emploie.
3. **Portefeuilles** : communs à F1-F4 et à F5-F8 ; distincts pour P1, P2, P3 et M1. Aucune comparaison appariée entre P1 et P2.
4. **Moyenne de la méthode** : sur tous les portefeuilles acceptés, y compris sans intervalle, comme en B75. Pour la marge, moyenne des rentes avant marge.
5. **Fin des tables** : en F, la loi vraie porte q = 1 à 120 ans. En P et M1, les rentes s'arrêtent à 90 ans des deux côtés ; elles se citent « arrêtée à 90 ans » et ne se comparent pas à celles de F.
6. **Scénario incomplet** : seul son décompte est imprimé. Une seule agrégation, après tous les scénarios ; un repli du § 9.5 se décide avant elle.
7. **EMC.** Affichée : écart type entre portefeuilles / √n. EMC au niveau N : √(N(100 − N)/n).
   - « Sous le niveau » : c + 3 EMC affichée < N, inchangé.
   - « Au-dessus du niveau » : c − 3 × (la plus grande des deux) > N ; l'EMC affichée s'annule quand la part vaut 100 %.
   - R-b : arrêt si c + 3 × (la plus petite de l'EMC affichée et de l'EMC au niveau 95) < 90, ou si la grandeur est mesurée sur moins de 240 portefeuilles (convention). Pour une part 0/1 et 300 portefeuilles, l'arrêt tombe à 86,0 % ou moins, comme l'annonce le § 9.3 ; l'EMC affichée seule l'aurait abaissé à 83,3 %.
   - R-a : EMC affichée, inchangé.
8. **Âges sans dispersion** : ni intervalle, ni couverture, ni lecture. Sous Coale-Kisker, ce sont les âges 110 à 120 ; la dernière tranche y porte sur 106-109 ans, y compris dans R-b, et ne se compare pas à celle des autres fermetures.
9. **Phrases admises**, en complément du § 9.4.
   - Loi vraie manquée, moyenne de la méthode couverte. En F, si la grandeur lit un âge ≥ 86 : « l'écart vient de la méthode ou de la loi de fermeture, non du tirage ». En F au-dessous de 86 ans, et en P : « l'écart vient de la méthode de lissage, non du tirage ». En M1 : aucune phrase.
   - Moyenne de la méthode « sous le niveau » sans arrêt de R-b : « l'intervalle, ou la marge, n'atteint pas son niveau, même contre la moyenne de la méthode, dans ce scénario ». À rapporter, jamais à taire.
   - Marge « au-dessus du niveau » contre la loi vraie, mais non contre la moyenne de la méthode : « le biais de la méthode va ici dans le sens de la prudence ; ce n'est pas une marge acquise ».
10. **Multiplicité** : 406 lectures, dépendantes entre elles. Une lecture isolée, proche de son seuil, ne fonde aucune conclusion.

## 10. Ce que les annotations d'ADR doivent fixer

**ADR 0024 (marge)**
- 1.5 : `calculer_marge()` reçoit en plus la matrice des réplications utiles et le bilan des réplications.
- 2.1, 2.4 : valeur nouvelle de `echelle`, devenu gouvernant ; cinq paramètres nouveaux ; `facteur` seul conditionnel ; contrôle croisé avec `replications`, fait par `valider_plan()`.
- 2.5 (d) : pourquoi `risque` n'est pas le `sens` écarté.
- 3.7 : marge neutre et « tous les facteurs à 1 » ne coïncident plus ; le contrôle (m-viii) reste valable.
- 5.2 : cinquième élément de `resultat`, sous cette forme seulement.
- 6.1 : condition et dénombrement de l'avertissement ; deux avertissements nouveaux.
- 11 et 16 : refus et statuts ; variantes de textes du § 7. Options A, C et D écartées, avec leurs mesures.

**ADR 0028 (bootstrap)**
- 11.2 : ouverture de la voie. **Les rangs des réplications utiles ne sont pas nécessaires** sous la lecture B ; transmettre la matrice, le bilan et l'état.
- 11.3 : refus à l'exécution, et masse unilatérale p(1 − f) à p(1 − f) + f.
- 9.2 : l'étape `incertitude` reste limitée à q_x.

**ADR 0009 (tolérances)**
- R36, produite deux fois et comparée avant visa.
- **Point bloquant à régler** : `table/marge/facteur_marge` et `marge/resultat/tables/facteur_marge` sont en tolérance **0** (`tests/reference/outils_reference.R:661` et `:1027`), parce que le facteur était déclaré. Sous R36 il est calculé. Proposition : `optimisation` (1e-3), comme les q_x dont il dérive. Pour R25 à R27, le facteur déclaré reste tenu à 0 par `marge/facteur` et `marge/parametres/facteur`.
- Grandeurs, erreurs et facteur de `quantile` : `optimisation`. Masses : 1e-14. Échos de `quantile`, `taux`, âge et durée : exact.
- Sensibilité mesurée : une perturbation relative de 1e-11 des q_x déplace k de 3e-12 [V].

**Au besoin** : ADR 0012 (variantes de mentions, élément `quantile` affiché) ; ADR 0025 (mention de l'export quand le facteur est calculé). `VERSION_FICHE` : aucun champ nouveau attendu [H].
