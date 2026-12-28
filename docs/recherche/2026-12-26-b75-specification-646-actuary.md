# Avis `actuary-approfondi` : #646 (spécification) et #642 (question de `coder`)

> *Rédigé par l'agent actuary-approfondi (IA)*, 26/12/2026, B75 ; versé par la session, sans son bloc « Retour ». Prototypes et scripts cités restés au bloc-notes, non versés. La décision du § 1.5 revient au mainteneur.

Marques : **[V]** vérifié (exécuté ou lu dans le code), **[R]** rapporté, **[H]** hypothèse.

**Conditions des mesures.** R 4.3.3, `C.UTF-8`, hors plateforme de référence.
- Arbre lu : `git archive` de `5271ff2`. HEAD est passé depuis à `3a0fd43`, dont le commit ne touche ni `R/` ni `tests/` [V].
- #642 : code non commité de l'arbre de travail, exécuté sur la bibliothèque `libN` de `coder`.
- Tout est sous `/tmp/claude-0/s/949036046597/scratchpad/actuary_646/` : `pt.py` (prototype), `g.R`, `k.R`, `k2.R`, `m.R`, `e.R` et `c2.R` (mesures). Rien n'a été modifié dans le dépôt ni sur GitHub.

---

# 1. #646

**Verdict.** Refus confirmé sous une fermeture, prêt à coder. Sans fermeture, je recommande aussi le refus, mais **il faut l'accord du mainteneur** (§ 1.5) : une construction admise aujourd'hui serait refusée. Le même contrôle couvre les deux cas ; seul le texte diffère.

## 1.1 Condition et ses propriétés

Dans `combiner_tables_sexe()`, grandeur `"lx"`, branche `arrondi = "aucun"`, juste après `qx <- q_sans` : `un <- which(qx[-n] == 1)`, refus si `length(un) > 0`. Tous les refus existants restent avant lui.

- **Seuil.** q^U vaut 1 en double si et seulement si m_{x+1}/m_x ≤ 2^-54. À 2^-54 : 1 ; juste au-dessus et à 2^-53 : inférieur à 1 [V]. C'est un critère de calcul, sans portée actuarielle : 1 − 1,1e-16 reste admis.
- **Ce n'est jamais un pur arrondi des deux sexes.** Si les deux taux sont inférieurs à 1, ils valent au plus 1 − 2^-53, et le rapport reste au-dessus du seuil (raisonnement, hors sous-dépassement). Mesure : 0 cas sur 20 000 couples tirés [V]. Il faut qu'un sexe vaille exactement q = 1 à cet âge, et que la survie de l'autre soit négligeable.
- **Un seul âge, un seul sexe.** Si l'autre sexe s'éteint aussi avant la fin, `lx_unique_nul_avant_fin` refuse déjà.
- **Sous une fermeture**, cet âge est le plus petit des deux âges de fin (20 000 couples, `architect` [R] ; cohérent avec l'invariant (vi) du premier passage). Avec le même âge de fin : 0 cas sur 20 000 [V].
- **Aucune construction fermée admise ne change.** La condition est celle que l'invariant (vi) rejette déjà, puisque l'intensité est infinie si et seulement si q = 1.

## 1.2 Code et textes

Prototype exécuté ; mettre les lignes à la largeur du fichier. Le cas est reconnu par l'état `fin_de_table` des tables reçues, sans argument nouveau.

```r
      qx <- q_sans
      un <- which(qx[-n] == 1)
      if (length(un)) {
        finis <- c(H = any(qx_h[match(age[un], age_h)] == 1, na.rm = TRUE),
                   F = any(qx_f[match(age[un], age_f)] == 1, na.rm = TRUE))
        finis <- names(finis)[finis]
        refuser("fermeture", "qx_unique_un_avant_fin", <texte>,
                list(ages = age[un], age_fin = age[n], sexe = finis))
      }
      lx <- effectif_depart * m[seq_len(n)]
```

**Début commun**
> Table unique, table %s : q^U vaut 1 en double précision à l'âge %s, avant le dernier âge de la table (%d).

**Suite sous une fermeture** (`"fin_de_table" %in% c(etat_h, etat_f)`)
> La table du sexe %s y finit, et l'effectif survivant de l'autre sexe est négligeable devant celui de cet âge. Déclarer le même âge de fin de table pour les deux sexes (age_fin_table), ou revoir la fermeture.

**Suite sans fermeture**
> La table du sexe %s y vaut q = 1, et l'effectif survivant de l'autre sexe est négligeable devant celui de cet âge : les taux des âges suivants porteraient sur un effectif nul à la précision du calcul. Arrêter la plage d'âges au plus tard à cet âge, ou déclarer une fermeture dont l'âge de raccordement ne dépasse pas cet âge, avec le même âge de fin pour les deux sexes.

- Arguments : `libelle_segment_fermeture(segment)`, `ages_cites_table_unique(age[un])`, `age[n]`, `liste_guillemets(finis)`.
- `details` : `ages` (integer), `age_fin` (integer), `sexe` ("H" ou "F").
- `tests/controles/messages_refus.R` et `graphe_modules.R` : code 0 sur le prototype [V].
- Les remèdes marchent [V] : même âge de fin (130/130) ; plage arrêtée à l'âge 110 ; fermeture à x_r = 90 et ω = 120 pour les deux sexes.

## 1.3 Sans fermeture : état actuel et réalisme

**Ce que devient aujourd'hui la construction admise** (référence artificielle, q^U = 1 à 80 ans, dernier âge 90) [V] :
- l'intensité vaut `Inf` à 80 ans, à l'état `estimee`, sans aucun avertissement propre ;
- l'effectif restitué passe de 36 072 à 9,6e-17, puis la table donne des taux ordinaires (0,033 à 81 ans) ;
- le rapport figé écrit la ligne `80 | 1 | Inf | estimee` ;
- l'export écrit `"vivant_decede",80,1,Inf,"estimee",` ;
- la même sortie dit « q^U = 1 avant le dernier âge est refusé » : **ce statut est faux**.

**Table embarquée.** Aucune n'a q = 1 avant son dernier âge, ni par génération, ni lue par année en 2000, 2010, 2020 et 2030 [V]. TF 00-02 est refusée à la lecture (l_x non décroissants) [V]. La valeur exacte q = 1 ne peut donc pas y déclencher le cas. Reste un arrondi du producteur (θ·m ≥ 37,4), soit θ d'environ 27 à 54 aux derniers âges : irréaliste.

**Table reçue.** C'est possible, mais il faut un portefeuille extrême. Essai : hommes sur TH 00-02 complétée par q = 1 dès 110 ans, femmes sur TV 88-90 prolongée jusqu'à 115 ans, plage 40 à 115, SMR des hommes de 1 [V].

| SMR des femmes | q^U à 110 ans | Aujourd'hui |
|---|---|---|
| 1 | 0,812 | admis |
| 4 | 1 − 1,1e-16 | admis |
| 5 | 1, intensité `Inf` | **admis** |
| 8 | 1, intensité `Inf` | **admis** |

Il faut donc une table reçue complétée par des 1, une plage prolongée au-delà et une surmortalité féminine relative de 4 à 5. Seul `smr` admet q = 1 dans la référence, et sur des cellules sans exposition ; `brass` et `glm_reference` la refusent [V, lu].

**Deux situations à ne pas confondre**
- q = 1 dans la table **d'un sexe** (référence égale à 1, état `taux_table_egal_un`, ou `qx_arrondi_un`) : reste admis, table par sexe inchangée. Si l'autre sexe survit de façon appréciable, q^U < 1 et rien ne change [V].
- q^U = 1 **au dernier âge** : reste admis [V].

## 1.4 Autres voies

| Voie | Même défaut ? | Preuve |
|---|---|---|
| `combinaison_qx`, fermée | Non. Âges de fin distincts déjà refusés ; à ω commun, 0 cas sur 40 000, taux à quelques unités de 2^-53 de 1 compris | [V] |
| `combinaison_qx`, non fermée | Non. q^U = 1 quand les deux sexes valent 1, déjà dit par le statut ; même jeu avec SMR 5 : aucun q^U = 1 | [V] |
| `population_regroupee` | Non : aucune combinaison, `x$table` inchangée | [V, lu] |
| `arrondi = "unite"` | Non : `arrondi_lx_nul_avant_fin` précède toujours. L0·m < 2^52, donc L0·m_{x+1} < 1/4, arrondi à 0. 20 000 tirages : aucun q = 1 avant la fin | [V] et raisonnement |

**Limite mineure sous `unite`**, à ne pas corriger (critère 3) : dans ce cas précis, le message conseille `arrondi = « aucun »`, qui mène alors au nouveau refus. Celui-ci nomme la vraie cause.

## 1.5 Décision du mainteneur (à poser avant le code)

> **Table unique hommes-femmes sans fermeture : que faire quand la table d'un sexe s'arrête (taux de 100 %) et qu'il ne reste pratiquement personne de l'autre sexe ?**
> Aujourd'hui l'outil rend la table : 100 % de décès à 110 ans, puis des taux ordinaires à 111, 112 ans… pour un effectif nul. Rien ne le signale, et le rapport affirme que ce cas est refusé. Il n'arrive avec aucune table livrée avec l'outil ; il faut une table reçue complétée par des 100 % et une mortalité féminine 4 à 5 fois plus forte, relativement, que celle des hommes.
> - **(a) Refuser, avec un message qui dit quoi faire (recommandé).** Le rapport devient exact, et le cas est traité comme avec une fermeture. Une construction admise aujourd'hui serait refusée ; aucune des 33 références n'est concernée.
> - **(b) L'admettre et corriger le texte du rapport.** Rien n'est refusé, mais la table garde des taux sans signification au-delà de cet âge. Le texte corrigé figure dans les références R21 et R26, à régénérer.
> - (c) L'admettre avec un avertissement et le texte corrigé : mêmes inconvénients que (b).

- Pourquoi (a) : l'outil refuse déjà le cas voisin où les deux sexes sont éteints (`lx_unique_nul_avant_fin`) et celui de l'arrondi à l'unité.
- Si (b) ou (c) est retenue, restreindre le contrôle à `"fin_de_table" %in% c(etat_h, etat_f)`.

**Texte de statut sous (a) : ne pas le modifier.** Il devient vrai avant le dernier âge, et R21 et R26 le contiennent [V]. Une nuance reste au dernier âge : « quand aucun des deux sexes ne survit au-delà » néglige une survie inférieure au seuil. Sans conséquence ; à dire dans la documentation seulement. Compléter en revanche les commentaires : celui qui précède `statut_intensite`, et l'en-tête de `combiner_tables_sexe()`.

## 1.6 Tests

`cb` = `combiner_tables_sexe()` ; e3 et e5 sont les états d'une table fermée (`extrapolee`, puis `fin_de_table` au dernier âge). qF = (1−1e-9 ; 1−1e-9 ; 0,5 ; 0,5 ; 1). Attendus mesurés sur le prototype [V].

| Cas | Entrée | Avant | Attendu |
|---|---|---|---|
| T1 | `cb`, H 40:42 (0,1 ; 0,2 ; 1), F 40:44 qF, « lx », w 0,5, x0 40, L0 1, `aucun` | rendu, q^U = 1 à 42 | refus ; ages 42, age_fin 44, sexe « H » ; « y finit » |
| T2 | T1 sexes échangés | non mesuré | refus, sexe « F » [H, par symétrie] |
| T3 | T1, `unite`, L0 1e5 | `arrondi_lx_nul_avant_fin`, 42 et 43 | inchangé |
| T4 | H 40:44 (0,1 ; 0,2 ; 0,3 ; 0,4 ; 1), F qF | admis | admis, q = 1 à 44 seulement |
| T5 | Non fermé, H 40:43 (0,1 ; 0,2 ; 1 ; 0,5), F (1−1e-9 ; 1−1e-9 ; 0,5 ; 0,5) | admis | refus ; ages 42, age_fin 43 ; « y vaut q = 1 » |
| T6 | T5 avec F (0,1 ; 0,1 ; 0,5 ; 0,5) | admis | admis, aucun q^U = 1 |
| T7 | Non fermé, H 40:42 (0,1 ; 0,2 ; 1), F (1−1e-9 ; 1−1e-9 ; 0,5) | admis | admis, q^U = 1 au dernier âge |
| T8 | Non fermé, H (1 ; 0,5), F (1−2^-53 ; 0,5), rapport 2^-54 | admis | refus, âge 40 |
| T9 | Non fermé, H et F (1−2^-52 ; 0,5) | admis | admis |
| T10 | `construire_table()` : `JEU` de `test_table_unique.R`, décès F × 60 (exposition initiale recalculée), `fe(age_fin_table = c(110, 130))` | erreur, invariant (vi) | refus ; 110, 130, « H » |
| T11 | T10 avec `c(130, 130)` | admis | admis, q = 1 à 130 seulement |
| T12 | `rejouer_fiche()`, fiche de T11, `age_fin_table` remplacé par `c(110, 130)` | erreur, invariant (vi) | refus |
| T13 | `construire_table()` sans fermeture : `ref(1, 1 - 1e-6)` et jeu sans âges 77 à 80 de `architect_0028b/un.R` | admis, `Inf` à 80 | refus, âge 80 [H : fonction seule mesurée] |
| T14 | T13 avec q_F(80) = 0,05 | admis | admis |
| T15 | Message entier, une fois par texte | — | égalité exacte |

Pour T12, une construction refusée ne produit pas de fiche : il faut modifier le plan d'une fiche admise.

| Condition retirée | Tests attendus en échec [H, à confirmer par mutation] |
|---|---|
| Le contrôle | T1, T2, T5, T8, T10, T12, T13 |
| `qx[-n]` (dernier âge exclu) | T4, T7, T11 |
| Portée sans fermeture | T5, T8, T13 |
| Choix du texte | T1, T5, T15 |
| `== 1` remplacé par un seuil plus large, tel que `>= 1 - 1e-15` | T9 |
| Contrôle placé avant la branche `unite` | T3 |
| Sexe nommé | T1, T2 |

`test_table_unique.R` et `test_marge.R`, sous un harnais réduit de ma part : sorties identiques avec et sans prototype [V]. Ce harnais laisse 10 échecs, les mêmes des deux côtés. **Ce n'est pas une batterie : les trois restent à lancer.**

**R1 à R33.** Aucun effet attendu. Seules R21 et R26 emploient `combinaison_lx`, toutes deux fermées (ω 130 et 120) et donc déjà conformes à l'invariant (vi) ; R22 est en voie B [V]. L'identité est à mesurer au commit, hors empreinte du code. L'invariant (vi) reste inchangé.

## 1.7 ADR 0022 et documentation

**Annotation de l'ADR 0022, points 1.5 et 13** (rédigée par `architect`) :
> **Points 1.5 et 13 : refus `qx_unique_un_avant_fin` (#646).** Sous `combinaison_lx` et `arrondi = "aucun"`, `combiner_tables_sexe()` refuse une table unique dont q^U vaut 1 en double précision avant son dernier âge. Condition exacte : un sexe vaut q = 1 à cet âge, et l'effectif normalisé de l'âge suivant est au plus 2^-54 fois celui de cet âge. Sous une fermeture, c'est le plus petit des deux âges de fin de table ; la construction s'arrêtait sur l'invariant (vi), inchangé. Sans fermeture, la construction était admise, contre le statut restitué ; elle est refusée [décision du mainteneur, numéro à porter]. Jamais levé quand les âges de fin sont égaux, ni sous `combinaison_qx`, `population_regroupee` ou `unite`. Aucun effet sur R1 à R33.

Point 3.6 de l'ADR 0028 : remplacer « à confirmer par `actuary` » par le renvoi à cette annotation.

**Surface documentaire** (`doc_outil_tables.tex`, lignes à `5271ff2`) :
- liste des refus d'exécution de la combinaison (28349 à 28352) ;
- fiche de méthode, « Combinaison en l_x » (28404 à 28412) : seuil 2^-54, nature numérique et non actuarielle, dernier âge admis ;
- « Âges de fin de table distincts » ;
- limite : SMR relatif de 4 à 5 sur table reçue complétée par des 1 (constat de mesure) ;
- catalogue de `combiner_tables_sexe()` (31348), description des tests et décomptes.

Ni `CONTEXT.md` ni E2.10 ne changent.

---

# 2. #642

## 2.1 Les deux motifs exclus font disparaître un décès

**Verdict : limite à documenter. Ni défaut, ni avertissement nouveau.**

Mesures [V] sur les stocks d'un contrat dont la ligne de décès n'a pas d'identifiant :

| Exclusions déclarées | Résultat |
|---|---|
| aucune | refus `ligne_invalide` |
| `id_contrat_manquant` | refus `ligne_invalide` |
| `id_contrat_manquant` et `sortie_non_renseignee` | 0 événement, 1 096 jours ; un avertissement `exclusion` par motif (1 et 2 lignes) |

- **Rien n'est silencieux.** Il faut deux exclusions déclarées, et le refus de l'étape intermédiaire signale le problème. L'exposition du contrat part avec le décès.
- **Ce n'est pas propre à #642.** Une chaîne vide donnait déjà ce résultat [R, `coder`]. Une base en lignes perd de même le décès avec une seule exclusion (0 événement, 2 192 jours) [V].
- **Ce qui manque.** L'avertissement `exclusion` compte les lignes, sans dire que l'une portait un décès. La limite « sélection sur l'issue » (11481 et suivantes) ne cite que les motifs propres aux lignes d'événement, donc pas ce cas.

**Texte pour `docwriter`**, à ajouter à l'item « sélection sur l'issue » :
> Un motif de ligne général a le même effet quand il frappe la ligne d'événement. Si l'identifiant de contrat manque sur la ligne d'un décès, l'exclusion de `id_contrat_manquant` seule conduit au refus `sortie_non_renseignee` ; exclure aussi ce second motif écarte le contrat entier, décès compris, et les taux peuvent être sous-estimés. Les avertissements `exclusion` donnent le nombre de lignes écartées, non le nombre de décès. La correction de l'identifiant à la source est la seule voie sans perte (constat sur un exemple construit).

Hors périmètre, sans issue proposée : faire dire à l'avertissement `exclusion` combien de lignes écartées portent un décès, comme `exclusion_montant`. Cela changerait un texte restitué sur de nombreuses constructions.

## 2.2 « et suivants » au-delà de dix écritures

**Verdict : conforme à la spécification (§ 4), rien à changer.**
- Le message donne le nombre d'identifiants en cause et de lignes, et `details$identifiants` porte toutes les écritures [V, lu].
- Seule gêne, de forme : avec un seul identifiant sous plus de dix écritures, « et suivants » peut se lire comme d'autres identifiants ; le nombre annoncé lève le doute. Plus de dix écritures d'un même identifiant, différant par les seuls espaces de bord, est un cas d'école.

**Commit de #642 : aucune objection de fond sur ces deux points.** Ajouter la limite du § 2.1 à sa surface documentaire. L'audit léger reste à faire.
