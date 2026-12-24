# Fin de B72 : validation de la documentation, lignes répétées sans identifiant de contrat, citations des Lignes directrices

> *Trois rapports rendus le 24 décembre 2026 à la session de B72 (`claude/ponderation-montants`, PR #629), à la tête `83b3f1d`, versés tels quels par la session, niveaux de titres exceptés : `actuary-approfondi` (IA), parties A et B ; `regulatory` (IA), partie C. Les scripts cités, sous le bloc-notes de la session, ne sont pas versés.*

## A. Validation unique de la documentation (`actuary-approfondi`)

**Verdict : validé avec réserves.** Il y a huit corrections exigées (E1 à E8) et cinq recommandées (R1 à R5). Toutes portent sur `/home/user/outil_tables/docs/latex/doc_outil_tables.tex`. Aucune ne touche un nombre du moteur, un texte restitué, ni une mention citée mot pour mot. Si elles sont reprises à la lettre, je n'ai pas à revoir. Il restera à relancer la concordance et la compilation.

Marques : **[V]** mesuré ou lu à la source, **[D]** démontré. Mesures sous R 4.3.3, hors plateforme de référence, dépôt non modifié.

### 1. Corrections exigées

**E1. l. 18438-18440 (#627, partie B) : cause fausse.** L'estimation de la variance est bien en cause. Elle est juste en moyenne, mais trop faible tant qu'aucun gros montant n'est décédé. J'ai simulé « 1 % à 100 », λ = 30, avec 20 000 réplications [V] :
- moyenne de V̂ rapportée à V : 1,012 ;
- couverture log-normale : 22,8 % en tout, et 0,6 % dans les 74 % de jeux sans décès à gros montant.

- Avant : `va de 0,971 à 1,032~: l'estimation de la variance n'est pas en cause, la dispersion des montants l'est.`
- Après : `va de 0,971 à 1,032~: en moyenne, $\hat V$ estime bien la variance. Sur un jeu donné, elle peut en être loin~: quand quelques montants dominent et qu'aucun n'est encore celui d'un événement, $\hat V$ est très inférieure à $V$, et l'intervalle log-normal est beaucoup trop étroit.`

**E2. l. 18272-18273 (#627, h) : majoration fausse telle qu'écrite.** Pour un seul décompte de Poisson de moyenne 30, le rapport de Lyapounov vaut 1,60, et non au plus 0,18 [V]. La conclusion reste vraie par la fonction caractéristique [D].
- Avant : `(i)~le rapport de Lyapounov de $D^{w}$ est au plus $w_M / \sqrt{V}$, et le théorème central limite s'applique~;`
- Après : `(i)~le logarithme de la fonction caractéristique de $(D^{w} - \mathrm{E}[D^{w}]) / \sqrt{V}$ s'écarte de $-u^2/2$ d'au plus $|u|^3\, w_M / (6 \sqrt{V})$, puisque $\sum_p w_p^3 \mu_p E_p \le w_M V$~: la loi limite est donc normale~;`

**E3. l. 18207 et l. 18267 (#627) : même ambiguïté que C1.** Avec `id_tete`, des contrats de même montant et des têtes à plusieurs contrats ne donnent pas l'égalité.
- l. 18207, avant : `À montants tous égaux, il est égal à $D/E^c$ de la section~\ref{sec:brut-poisson} (chaque unité d'observation n'ayant qu'un montant à la fois).`
- l. 18207, après : `À montants par unité d'observation tous égaux, il est égal à $D/E^c$ de la section~\ref{sec:brut-poisson}.`
- l. 18267, avant : `À montants tous égaux, c'est l'intervalle asymptotique`
- l. 18267, après : `À montants par unité d'observation tous égaux, c'est l'intervalle asymptotique`

**E4. l. 18282-18283 (#627) : trop général.**
- Avant : `Sans cette condition, la couverture ne tend pas vers le niveau, même sous le régime ci-dessus.`
- Après : `Sans cette condition, la couverture peut ne pas tendre vers le niveau, même sous le régime ci-dessus.`

**E5. l. 18306-18307 (#627) : condition nécessaire, non suffisante.** Si w_M est le montant d'un événement, V̂ ≥ w_M² et le rapport est au plus 1. La réciproque est fausse.
- Avant : `Elle dépasse 1 quand un gros montant exposé n'est pas celui d'un événement.`
- Après : `Elle ne peut dépasser 1 que si le plus grand montant exposé n'est pas celui d'un événement.`

**E6. l. 17220-17221 (#626, #627) : `valeur` mal décrite** (code lu, `controler_plage_ponderation()`) **[V]**.
- Avant : `\code{valeur} est la plus petite valeur de la colonne parmi les cellules en cause.`
- Après : `\code{valeur} est le total de la colonne quand c'est ce total qui est hors plage~; la plus grande valeur de $D^{w} + w_M$ quand son carré n'est pas fini (colonne citée~: \code{evenements\_ponderes})~; sinon la plus petite valeur de la colonne citée parmi les cellules en cause.`

**E7. l. 17154 (#626, e) : condition manquante dans un « résultat exact ».** Si une première ligne de décès est exclue sous un autre motif (limite #630), s n'est plus le premier décès de la tête. Le raisonnement ne tient que sur les lignes propres.
- Avant : `Son premier décès est antérieur ou égal à $s$, donc à $B$~;`
- Après : `Le premier décès parmi ses lignes propres (section~\ref{sec:controles-donnees}) est antérieur ou égal à $s$, donc à $B$~;`
- Dans la même phrase, avant : `Donc $s$ est ce premier décès, et la plus grande fin de la tête.`
- Après : `Donc $s$ est ce premier décès, et la plus grande fin de ses lignes conservées.`

**E8. l. 13006-13008 (#626) : une part observée ne prouve pas le sens du biais.** Le message du moteur, lui, est correct.
- Avant : `Si la part des décès est plus forte parmi les lignes exclues, les taux pondérés et non pondérés sont sous-estimés.`
- Après : `Si les montants invalides sont plus fréquents parmi les contrats dont l'assuré est décédé, ce que suggère une part de décès plus forte parmi les lignes exclues, les taux pondérés et non pondérés sont sous-estimés.`

### 2. Corrections recommandées

- **R1, l. 18207, convergence.** Remplacer `(\emph{résultat asymptotique})` par `(\emph{résultat asymptotique}, quand $V / \mathrm{E}[D^{w}]^2 \to 0$, ce qu'entraîne le régime commun aux deux intervalles, ci-dessous)`.
- **R2, « Biais à effectif fini ».** Après `il n'est pas sans biais à effectif fini`, ajouter `, par rapport à $\mu^{w}$ calculée sur les expositions observées`. C'est la cible employée par la dérivation et par la partie B.
- **R3, l. 12888.** Remplacer `dépend au contraire de la durée observée, donc de l'issue, et biaise le taux` par `dépend au contraire, dès qu'il varie au cours du contrat, de la durée observée, donc de l'issue, et biaise le taux`. Préciser aussi `$k = \ln 1{,}05$` et `$k = \ln 0{,}95$` : avec k = ±0,05, on obtiendrait 0,792 et 1,284.
- **R4, l. 18347.** Supprimer `au contraire` : le log-normal est le plus étroit dans tous les scénarios du tableau.
- **R5, l. 18355.** Remplacer `établit le contraire~:` par `(prépublication) établit que ce n'est pas vrai en général~:`. L'aide rend compte de simulations ; c'est leur généralisation qui est réfutée.

### 3. Réponses (a) à (k)

| Point | Réponse |
|---|---|
| **(a)** | **Validé.** Les deux phrases portent sur l'unité contrat, où `id_tete` déclaré donne toujours une valeur. Le seul cas « `id_tete` déclaré et `NA` » (stocks, `id_tete` seul, décès) est en unité tête, donc hors de leur portée. La section renvoyée le dit. |
| **(b)** | **Pas d'issue.** E2.1 définit cette forme par « une ligne par contrat ou par tête ». Un contrat sur deux lignes sort de la forme et n'est pas détectable sans `id_contrat`. L'erreur va vers la prudence, le relevé étant surévalué. La limite documentée suffit. |
| **(c)** | **Validé.** Formule démontrée. Valeurs 0,7964 et 1,2924 retrouvées, et 1 à k = 0 [V]. « Résultat exact, rapport d'espérances » est le bon statut pour la valeur de la limite. Voir R3. |
| **(d)** | **Validé.** E[V̂] = Σ w²μE = Var(D^w) est exact dans ce modèle, et ses conditions sont écrites. |
| **(e)** | **Validé sous E7.** Contrôle sur 4 000 têtes tirées (10 112 contrats, entrées et clôtures le jour du décès comprises), contre la règle écrite sans le moteur : 1 675 décès, D^w = 1 589 653 et V̂ = 2 179 796 953, égaux des deux côtés [V]. |
| **(f)** | **Validé.** Conforme à l'ADR 0027, point 1.3. |
| **(g)** | **Validé.** La phrase vise des tranches de montant : compté par contrat, un assuré tombe dans une tranche trop basse. La pondération n'est pas une segmentation, et la réserve sur un rôle `segment` formé en tranches est juste. |
| **(h)** | Régime : **validé sous E2** ; (ii), (iii) et (iv) sont justes [D]. Dérivation du biais juste [D] : Cov = A − 2A = −A, et la moitié de Σ(wc)²/(Σwc)² donne 0,12 % pour 500 têtes. Encadrements justes [D], sous E5 pour la phrase voisine. Limite 2Φ(z/√2) − 1 = 0,8342 [V]. |
| **(i)** | **`docwriter` a raison** : le refus demande un rapport de montants supérieur à √(1,797e308) = 1,34e154 [V]. Mon « 1e151 » était le montant w_M de l'exemple, non le rapport. À signaler par une note dans `docs/recherche/2026-12-24-taux-pondere-avis-3a.md`, § 2, comme pour Z. |
| **(j)** | **Validé.** « Hypothèse », examinée par simulation, est le bon statut. |
| **(k)** | **Validé**, avec R5. Aide d'`asht` 1.0.3 relue : la phrase est rendue fidèlement. Nonomiya v2 relu p. 1 à 3 (même SHA-256) : proposition 1 (i), preuve analytique, poids 1 à 10¹², sous 95 % ; (iii), assistée par ordinateur, 300 et 4,35, sous 99 % [V]. |

### 4. Reste du diff

- **Tableau de couverture** : conforme aux chiffres citables de l'avis d'étape 4. Les deux scénarios à w_M²/V = 0,38 et 0,82 sont bien en partie A′ [V, relevé du constat].
- **Exemple à la main** : toutes les sommes sont recalculées et justes.
- **Agrégats** : intervalles [0,01411 ; 0,01956] et [0,01658 ; 0,01675] retrouvés [V].
- **Statuts** : aucune confusion trouvée entre exact, asymptotique, approximation numérique et constat, hors E2 et E7. « Exact » n'est jamais employé pour un intervalle pondéré.
- **Étape (R), R32 et 489 clés** : conformes à mes avis des 23 et 24/12.
- **ADR 0027, point 7.2** : les deux phrases dues y sont.

### Retour

- **Statut** : `complet`.
- **Résultat** : validé avec réserves, E1 à E8 à faire avant la sortie du brouillon, R1 à R5 conseillées.
- **Preuves**
  - *Vérifiées* : tout ce qui est marqué [V]. Scripts `/tmp/claude-0/s/133691449169/scratchpad/actuary_b72_doc/m.R` (formules, E1, E2, i) et `/tmp/claude-0/s/133691449169/scratchpad/actuary_b72_doc/e.R` (montant au décès). Le code de `R/` de la copie est identique à celui du dépôt.
  - *Hypothèses* : extension du régime asymptotique au modèle de survie, dite telle dans le document.
  - *Non vérifiées* : batteries, concordance et compilation, non lancées ; décomptes de l'étape (R) et des 489 clés, non recomptés ici ; correspondance mot à mot des tableaux de statuts et des mentions du rapport avec le code, laissée au contrôle de concordance.
- **Informations manquantes** : article de Fay et Feuer (1997), toujours non lu ; le document le dit.
- **Décisions non résolues** : aucune pour le mainteneur.
- **Critères déclenchés** : aucun. Aucun résultat ne change.
- **Prochaine action recommandée** :
  1. `docwriter` reprend E1 à E8, et R1 à R5 si vous les retenez. E7, E8 et R3 relèvent de #626 ; E1 à E5, R1, R2, R4 et R5 de #627 ; E6 touche les deux.
  2. La session ajoute la note sur 1e151 à l'avis versé.
  3. Relancer `Rscript tests/concordance_doc_moteur.R --strict` et la compilation, puis revoir ce seul diff.

## B. Lignes répétées sous `montant`, `id_tete` seul (`actuary-approfondi`)

**Constat confirmé. Je tranche pour (a) + (c)** : un avertissement propre si des lignes strictement identiques existent, et une hypothèse déclarée dès que `id_contrat` manque. Je ne retiens pas le refus (b). R32 ne bouge pas. Cela ne relève pas du mainteneur : une information suffit.

E1 à E8 et R1 à R5 sont inchangées. **Je complète ma réponse (b) sur #622** : j'avais jugé la limite sans conséquence, en ne regardant que le relevé. Sous `montant`, elle fausse le taux pondéré. C'est un défaut de cette branche, à corriger ici, sans issue.

Marques : **[V]** mesuré. J'ai codé un prototype dans ma copie, sous R 4.3.3, hors plateforme de référence. Le dépôt n'est pas modifié.

### 1. Mesures [V]

Trois têtes à un contrat de 100, dont une décédée, `id_tete` seul sauf mention :

| Cas | Taux non pondéré | Taux pondéré | D^w |
|---|---|---|---|
| Base saine | 0,343 | 0,343 | 100 |
| Ligne du décédé répétée | 0,343 | **0,522** | 200 |
| Ligne d'un survivant saisie trois fois | 0,343 | **0,203** | 100 |
| Ligne du décédé répétée, montant 50 | 0,343 | 0,445 | 150 |
| Lignes identiques, `id_contrat` distincts (deux contrats légitimes) | 0,343 | 0,522 | 200 |
| `id_contrat` répété | refus `contrat_duplique` | – | – |

Le biais va dans les deux sens. Sans aucun identifiant, les deux taux passent ensemble à 0,522 : ce cas existait avant la branche et `unite_contrat` l'annonce déjà.

### 2. Pourquoi ce choix

- **Refus écarté.** Une base à une ligne par tête, avec `id_tete` seul, est une forme admise (E2.1). Exiger `id_contrat` la refuserait et contredirait l'ADR 0027, point 1, où le rôle est facultatif. Refuser seulement les lignes identiques arrêterait des contrats légitimes.
- **Avertissement permanent écarté.** Il sortirait sur toute base sans `id_contrat`, sans rien signaler de particulier.
- **Avertissement seul insuffisant.** Une répétition avec un autre montant ou une autre date n'est pas détectable : seule l'hypothèse déclarée la couvre.
- **Rien n'est corrigé en silence** : aucune ligne n'est écartée, aucun montant n'est changé.

### 3. Règle et emplacement

**Propriété de recette** (`deduire_recette()`, `R/donnees.R`), en dernier :
`montants_par_ligne = ponderation && !("id_contrat" %in% r)`

**Avertissement** `ponderation_lignes_identiques`, étape `donnees`, dans `preparer_donnees()`, juste après le bloc `ponderation_unite_contrat` :
- **Condition** : `recette$montants_par_tete && recette$montants_par_ligne`, et au moins une ligne répétée parmi les lignes **conservées**.
- **Ligne répétée** : même valeur qu'une autre ligne sur toutes les colonnes de rôle déclarées, `id_tete` compris. L'égalité est celle des valeurs, sans passage par du texte, et `NA` égale `NA`.
- **`nombre`** : nombre de répétitions, la première occurrence n'étant pas comptée. Une ligne saisie trois fois compte pour 2.

Texte exact (deux `%d` : répétitions, puis celles de cause `deces`) :

```r
paste("Rôle « montant » sans identifiant de contrat : %d ligne(s) répètent une autre ligne de la même",
      "tête, identique sur toutes les colonnes de rôle, dont %d terminée(s) par un décès. Chaque ligne",
      "est comptée comme un contrat et son montant s'ajoute. S'il s'agit d'un même contrat saisi",
      "plusieurs fois, les grandeurs et les taux pondérés sont faux ; les événements, l'exposition et",
      "les taux non pondérés n'en dépendent pas. Vérifier ces lignes, ou déclarer le rôle « id_contrat ».")
```

Fonction essayée : même résultat que `duplicated()` sur 3 000 lignes, montants distants d'un ulp compris ; 1,1 s pour 2 millions de lignes [V].

```r
lignes_repetees <- function(lignes, roles) {
  n <- .row_names_info(lignes, 2L)
  if (n < 2L) return(logical(n))
  cles <- lapply(unname(roles), function(k) {
    x <- lire_champ(lignes, k); if (is.factor(x)) x <- as.character(x)
    x <- as.vector(unclass(x)); match(x, unique(x)) })
  o <- do.call(order, c(cles, list(method = "radix")))
  x <- logical(n)
  x[o[-1L]] <- Reduce(`&`, lapply(cles, function(k) k[o[-1L]] == k[o[-n]]))
  x
}
```

**Hypothèse** (`hypotheses_ponderation()`, `R/exposition.R`) : troisième argument `par_ligne`, reçu de `recette$montants_par_ligne`. Code `montants_par_tete`, nature et statut inchangés. Si `par_ligne`, ajouter à la fin de l'énoncé, avec ou sans `id_tete` :

> ` ; sans identifiant de contrat, chaque ligne est comptée comme un contrat distinct, et un contrat saisi sur plusieurs lignes en vigueur ensemble compte plusieurs fois son montant`

### 4. Effet sur les résultats [V]

- **R32** déclare `id_contrat` et `id_tete` : étapes et avertissements `identical()` avant et après. Dans la fiche, seule l'empreinte du **code** change, comme à tout commit du moteur.
- **R1 à R31** : la règle ne s'active pas sans le rôle `montant`. Je ne les ai pas rejoués.
- **Aucun nombre ne change**, même dans les cas visés : seuls s'ajoutent un avertissement et une fin d'énoncé.
- **Tests existants** : `test_ponderation_montants.R` passe sans changement. Un seul test de `test_catalogue_recettes.R` échoue, celui qui liste les noms rendus par `deduire_recette()` : y ajouter `montants_par_ligne`, `FALSE` sans le rôle.

### 5. Tests attendus (`tests/unitaires/test_ponderation_montants.R`)

Jeu : naissances au 01/01/1970, période 2021. Trois têtes entrées le 01/01/2021 au montant 100 ; T1 décédée le 01/12/2021, T2 et T3 en cours.

1. **Ligne de T1 répétée, `id_tete` seul** : `nombre` 1, texte exact avec 1 et 1 ; D^w = 200 ; table `poisson` `identical()` à celle de la base saine.
2. **Ligne de T2 saisie trois fois** : `nombre` 2, dont 0 décès.
3. **Aucun avertissement** dans chacun de ces cas : base saine ; ligne répétée avec un montant de 50 ; mêmes lignes avec des `id_contrat` distincts ; sans `id_tete` ; sans le rôle `montant` ; répétition écartée par une règle d'exclusion.
4. **`NA`** : deux lignes en cours identiques à date de sortie `NA` sont des répétitions.
5. **Énoncé de l'hypothèse** : quatre cas (avec ou sans `id_tete`, avec ou sans `id_contrat`). Les deux textes avec `id_contrat` sont inchangés.
6. **`montants_par_ligne`** : `FALSE` sans le rôle, `FALSE` avec `id_contrat`, `TRUE` sinon.
7. **Rejeu** : objet `identical()` par `rejouer_fiche()` dans le cas 1.

### 6. Documentation (`docwriter`)

**Section `sec:ponderation-montants`**, nouveau paragraphe après « Sans identifiant de tête » :

> \subsubsection*{Sans identifiant de contrat}
>
> Sans \code{id\_contrat}, chaque ligne est comptée comme un contrat. Une ligne saisie deux fois est sans effet sur les événements et l'exposition d'une tête, dont les intervalles sont fusionnés, mais son montant s'ajoute~: les grandeurs et les taux pondérés sont faux, dans un sens qui dépend de la ligne répétée. \emph{Constat} (trois têtes à un contrat de 100, dont une décédée, R~4.3.3)~: le taux pondéré passe de 0,343 à 0,522 si la ligne du décès est répétée, à 0,203 si celle d'un survivant est saisie trois fois~; le taux non pondéré reste à 0,343. Deux contrats identiques peuvent exister~: le moteur ne refuse donc pas, n'écarte rien, et émet l'avertissement \code{ponderation\_lignes\_identiques} si des lignes conservées d'une même tête sont identiques sur toutes les colonnes de rôle. Une répétition dont une date ou le montant diffère n'est pas détectée~: l'hypothèse \code{montants\_par\_tete} de la fiche le dit. Avec \code{id\_contrat}, un contrat présent sur deux lignes est refusé (\code{contrat\_duplique}).

**À compléter aussi** :
- l. 12336-12337 : après « un contrat saisi sur deux lignes compte pour deux », ajouter `, et, sous le rôle \code{montant}, son montant aussi (section~\ref{sec:ponderation-montants})` ;
- l. 17238-17239 : l'hypothèse `montants_par_tete`, avec son complément sans `id_contrat` ;
- la liste des avertissements de l'étape `donnees` ;
- les entrées de catalogue de `deduire_recette()`, `hypotheses_ponderation()`, `preparer_donnees()` et `lignes_repetees()` ;
- les deux paragraphes de vérifications.

### 7. ADR 0027 (`architect`)

Mention au point 6.6, avec renvoi au point 9 :

> ***Mention du 24/12/2026 (avis d'`actuary`, constat de `/code-review`, #626).*** *Sans `id_contrat`, chaque ligne est comptée comme un contrat : une ligne répétée est sans effet sur les décomptes d'une tête, mais son montant s'ajoute. Avec `id_tete` et sans `id_contrat`, l'avertissement `ponderation_lignes_identiques` (étape `donnees`) compte les lignes conservées identiques à une autre sur toutes les colonnes de rôle ; l'énoncé de l'hypothèse `montants_par_tete` est complété dès que `id_contrat` manque. Propriété de recette `montants_par_ligne`. Écarté : exiger `id_contrat`, qui refuserait une base à une ligne par tête (E2.1) ; refuser les lignes identiques, deux contrats identiques pouvant exister.*

### Retour

- **Statut** : `complet`.
- **Résultat** : (a) conditionnel et (c) retenus, (b) écarté. Visa donné d'avance si la règle et les textes sont repris à la lettre.
- **Preuves**
  - *Vérifiées* : tout ce qui est marqué [V]. Dans `/tmp/claude-0/s/133691449169/scratchpad/actuary_b72_doc/` : `q.R` (cas), `d.R` (répétitions), `id.R` (R32), `t.R` (deux fichiers de tests), prototype dans `p/`.
  - *Hypothèses* : aucune.
  - *Non vérifiées* : batteries complètes, contrôles de `tests/controles/`, concordance ; rendu du nouvel avertissement au rapport figé ; R1 à R31 non rejoués.
- **Informations manquantes** : aucune.
- **Décisions non résolues** : aucune. Le mainteneur n'aurait à trancher que si l'on voulait exiger `id_contrat`, ce qui changerait la portée de l'ADR 0027.
- **Critères déclenchés** : contrat partagé touché (une propriété de recette, un code d'avertissement, un énoncé d'hypothèse). Aucun résultat numérique ne change.
- **Prochaine action recommandée** :
  1. `coder-approfondi` code la règle et ses tests, dans un commit `moteur:` rattaché à #626.
  2. `audit` relit ce seul diff.
  3. `architect` porte la mention à l'ADR 0027.
  4. `docwriter` reprend le § 6 avec E1 à E8 et R1 à R5.
  5. La concordance et les batteries passent avant le handoff.

## C. Citations de textes (`regulatory`)

**Verdict : conforme. La citation est exacte, la lecture est juste et je n'ai relevé aucun écart à un texte. Deux retouches d'honnêteté de portée sont conseillées (C1, C2), plus un complément facultatif (C3).** Rien n'a été modifié dans le dépôt et aucune batterie n'a été lancée.

### 1. Lignes directrices, chap. 1, III

**Source retrouvée** : `https://www.institutdesactuaires.com/global/gene/link.php?doc_id=173&fg=1`, retéléchargée ce jour. SHA-256 `70ba7463…d26835`, identique à celui de `docs/recherche/2026-11-05-sources-v1.md`, l. 60. Le PDF n'est pas versé sous `docs/sources/`, il y est cité par lien.

| Élément | Constat | Statut |
|---|---|---|
| Citation (`doc_outil_tables.tex`, vers l. 12222-12227) | Mot pour mot, chap. 1, III, p. 6/40 : « Elle pourrait également biaiser les estimations si le risque était segmenté en fonction du montant assuré. » Les deux phrases précédentes sont exactes aussi. | vérifié |
| L'ancienne conclusion devait partir | Oui. Le rôle `montant` entre maintenant dans l'exposition et dans le taux. | vérifié (diff et doc) |
| Nouvelle conclusion | Juste. « Elle » désigne la multi-comptabilisation d'un assuré, et la condition porte sur une segmentation, non sur une pondération. Une tête comptée par contrat serait rangée selon le montant de chaque contrat, non selon son capital total. | citation vérifiée ; mécanisme = ma lecture, le texte ne l'explique pas |
| Somme des montants par tête | Le même paragraphe la soutient : « ne comptabiliser chaque assuré qu'une seule fois et lui affecter le capital assuré total ». | vérifié |

Aucune correction n'est nécessaire sur ce passage.

### 2. Autres affirmations du diff touchant un texte

| Affirmation | Verdict | Statut |
|---|---|---|
| A335-1 | Absent des lignes ajoutées du périmètre. | vérifié (`grep`) |
| A132-x, règlement 2015/35, directive 2009/138, ANC | Aucune citation ajoutée. | vérifié (`grep`) |
| E2.12 et E2.13 : « méthode 4 de la note II1291-12 v1.7, § 3.4 », lissage de la table du moment puis dérive de la référence | Conforme : § 3.4, p. 8/13, lu dans `docs/sources/II1291-12_v1.7.pdf`. Présentée comme « écart documenté au sens de M80 », donc référence de place et non texte qui fait foi. | vérifié (titre et description) |
| E2.12 : cette méthode « produit une table par année calendaire » | Cohérent avec l'application des dérives, mais je n'ai pas cherché cette phrase dans la note. | hypothèse |
| E2.12 : Lignes directrices chap. 3 et chap. 4 | Ces passages apparaissent dans le diff parce que la ligne est réécrite, mais leur texte ne change pas. | non relu |
| Bibliographie Fay et Feuer (1997), *Statistics in Medicine*, 16, p. 791-801 | Référence exacte (PubMed 9131766). La mention « non lu » reste honnête. | vérifié par recherche web |
| « montant brut ou net de réassurance » à déclarer | Conforme à l'esprit du chap. 1, II.1, p. 5/40 : la mortalité diffère « en général » selon le montant total ou net. | vérifié |

Une copie de l'article de Fay et Feuer semble en accès libre : `https://wonder.cdc.gov/controller/pdf/FayFeuerConfidenceIntervals.pdf`. Je ne l'ai ni ouverte ni comparée. `actuary` pourrait la lire pour lever « non lu », hors de cette branche.

### 3. Traçabilité d'E2.8

**La portée dite est honnête.**
- La ligne porte « en partie » et « aucune table finale pondérée ». L'encadré de `sec:ponderation-montants` dit que « toutes les autres étapes sont refusées ».
- Les Lignes directrices décrivent les analyses en montants, « où chaque observation est pondérée par le montant assuré » (p. 5/40, note 2). Dans les passages relevés par recherche de « montant », elles n'imposent pas de table pondérée.
- Le ratio O/A en montants est facultatif : « Il peut aussi être intéressant de calculer le même ratio… » (chap. 4, III.2.b, p. 39/40). C'est le ratio O/A en nombres qui est conseillé « systématiquement ».
- Son report à B73 n'est donc pas un écart à ce texte. C'est une part d'E2.8, exigence du projet, qui reste due.

Deux formulations sont à resserrer.

#### C1 (mineur, `docwriter`) : `docs/latex/doc_outil_tables.tex`, ligne E2.8 du tableau de traçabilité
La liste actuelle est plus courte que les refus réels et ne nomme pas ce qui manque.
- Avant : `positionnement, fermeture et validation refusés sous ce rôle, donc aucune table finale pondérée)`
- Après : `toute étape autre que \code{donnees}, \code{exposition} et \code{brut} refusée sous ce rôle, dont le positionnement, la fermeture et la validation, donc ni table finale pondérée ni ratio observé~/ attendu en montants, qui restent à faire)`

#### C2 (mineur, `architect`) : `docs/exigences.md`, E2.8, annotation du 23/12/2026
« En v1, la pondération va jusqu'au ratio observé / attendu en montants », suivi d'une liste de refus sans le positionnement, la fermeture ni la validation, se lira après la fusion comme un état atteint. C'est la cible de B73.
- Avant : `En v1, la pondération va jusqu'au ratio observé / attendu en montants ; le binomial,`
- Après : `En v1, la pondération ira jusqu'au ratio observé / attendu en montants ; à la fusion de `claude/ponderation-montants`, elle s'arrête au taux brut et à ses intervalles, toute étape au-delà étant refusée jusqu'à B73 ; le binomial,`

#### C3 (facultatif, non bloquant) : `sec:ponderation-montants`, après « Définition déclarée du montant »
Deux mises en garde du texte sur les montants ne sont reprises nulle part dans la doc, les exigences, les ADR, `docs/recherche/` ni `R/` (`grep` : « inflation », « taux d'intérêt technique », « programme de réassurance »).

Texte proposé :
> `Les Lignes directrices (chap.~1, I, p.~5/40) demandent, pour une période d'observation relativement longue, de contrôler dans les analyses en montants l'évolution du taux d'intérêt technique et de l'inflation et, si nécessaire, de corriger les données. Elles notent aussi (chap.~1, II.1, p.~5/40) qu'avec des montants nets, un changement du programme de réassurance «~peut rendre la table de mortalité d'expérience caduque~». L'outil ne fait ni ce contrôle ni cette correction~: ils reviennent à l'utilisateur.`

C'est une omission et non une contradiction. Elle peut attendre B73, où la table finale pondérée la rendra plus utile. Aucune issue `bug` n'est proposée.

### Retour
- **Statut** : `complet`.
- **Résultat** : conforme, sans constat bloquant ni majeur ; deux mineurs (C1, C2) et un complément facultatif (C3).
- **Preuves** :
  - Vérifié sur la source : Lignes directrices p. 5, 6 et 39/40 ; note II1291-12, § 3.4.
  - Vérifié par `grep` sur les lignes ajoutées : absence d'A335-1 et des autres textes.
  - Lu dans la doc, non exécuté : les refus d'étapes (`ADMISSION_PONDERATION`).
  - Hypothèse : « une table par année calendaire ».
- **Informations manquantes** : article de Fay et Feuer non lu, copie probable signalée ci-dessus.
- **Décisions non résolues** : placer C3 dans B72 ou dans B73.
- **Critères déclenchés (§ 4)** : aucun ; pas de double lecture d'un texte, pas de désaccord avec un ADR.
- **Prochaine action recommandée** : appliquer C1 et C2 avant la revue finale et le handoff, puis décider de C3.
