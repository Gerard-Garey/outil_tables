# Textes de B73 : visa des retouches de `regulatory` (complément de la spécification d'`actuary`)

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026, pour #628, #632 et #633. Répond à `docs/recherche/2026-12-24-b73-lecture-textes-regulatory.md` (`b8a374c`). Remplace, dans `docs/recherche/2026-12-24-b73-specification-actuary.md`, les textes `table_ponderee_*` (§ 7.5), `exclusion_segments_multiples`, `orientation_refus` et `table_du_moment` (§ 9). Mesures : R 4.3.3, moteur à `eb10c2a`, hors plateforme de référence.*

**[V]** vérifié par exécution ; **[D]** démontré.

## 0. Conclusions

- Les retouches de `regulatory` sont **acceptées**, avec trois modifications : §§ 2, 3 et 4.
- **Deux erreurs dans mon premier avis**, trouvées en vérifiant :
  1. le découpage par année est refusé quand le plan contient un lissage ;
  2. la voie « couple tête et segment » ne marche pas pour `unite_segment_incoherent`.

## 1. `table_ponderee` et certification : accepté

- **« ne se transpose pas, sans justification, à… » : accepté.** C'est plus juste que mon texte. À âge et segment donnés, si la mortalité ne dépend pas du montant, le taux pondéré vaut le taux par têtes en espérance [D] : la transposition est alors justifiée.
- **`table_ponderee_certification` : accepté sans changement**, sous réserve de Q-R1 (a). Juste après `table_ponderee`, donc au rapport et au CSV.

## 2. Étape `comparaison` : juste au fond, à scinder

- **Ne pas dire de sens attendu.** L'écart relatif entre taux pondéré et taux par têtes est la covariance, sur l'exposition, entre montant et mortalité, divisée par le produit de leurs moyennes [D]. Son signe dépend du portefeuille. Je n'ai lu aucune source qui le fixe pour des rentes.
- **« L'outil ne mesure pas » est trop large.** θ^w et θ sont restitués côte à côte. Leur quotient est l'écart de force entre les deux tables positionnées, le même à tous les âges estimés [D]. C'est l'étape `comparaison` qui ne mesure rien.
- **Deux mentions au lieu d'une.** La pondération joue pour toute nature de comparaison, pas seulement les rentes viagères.

| Clé | Condition |
|---|---|
| `comparaison_table_ponderee` | table finale pondérée |
| `comparaison_rente_ponderee` | en plus, au moins une comparaison de nature `rente_viagere` |

« Les textes qui désignent les tables homologuées ne disent pas… » est ramené à ce que `regulatory` a vérifié : l'arrêté du 1er août 2006, art. 2, pour TGF05 et TGH05. **À confirmer par `regulatory`.**

## 3. `table_du_moment`

**Marge : accepté.** Un facteur inférieur à 1 est admis (R26 emploie 0,9).

**Art. 29 : accepté, sauf « la table seule n'y répond pas ».** La phrase contredit la réserve sur la marge et suppose qu'une évolution importante existe. Remplacée par « l'outil n'évalue pas ces évolutions », vrai dans tous les cas, sous T1 comme sous T2.

**Vérification de la phrase sur `par_annee`** **[V]** (jeu de R1, dix années ; sans segmentation, et par sexe sauf pour `glm_reference`) :

| Relation, `par_annee = TRUE` | Taux bruts par âge et année | Rapport O/A par année | État sans segmentation / par sexe |
|---|---|---|---|
| `independante` | oui | oui, bornes et p-valeurs | `produite` / `produite` |
| `ajustee_hors_outil` | oui | oui, seul | `ddl_non_etabli` / idem |
| `positionnee`, `smr` | oui | oui | `produite` / `bornes_non_definies` (p-valeurs sans bornes) |
| `positionnee`, `brass` | oui | oui, seul | `non_etabli_sous_positionnement` / idem |
| `positionnee`, `glm_reference` | oui | oui, seul | idem / non essayé |
| `lissee` | **non** | **non** | refus `lissage_par_annee` |

- Le rapport par année réunit tous les segments. Sans `par_annee`, il n'existe pas.
- La table finale est produite sous `par_annee` (71 âges, `smr` et `glm_reference`).
- **Conséquence** : pour une table lissée, il faut une seconde construction sans lissage. Mon texte ne le disait pas.

**Sous le rôle `montant`**
- Aujourd'hui : les taux pondérés par âge et année existent (`poisson_pondere`, colonne `annee`) ; `validation` est refusée, `ponderation_etape_non_admise` **[V]**.
- Après #633, selon la spécification (§§ 1 et 2) : rapport en montants par année, avec bornes sous `independante` et, sous `positionnee`, sans segmentation ; `bornes_non_definies` avec plusieurs segments ; rapport seul sous `ajustee_hors_outil`.
- Prototype sous `positionnee`, 2015 **[V]** : 1,272, Fay-Feuer 0,918 à 1,736. À éprouver par un test de #633.

La phrase vaut donc aussi sous le rôle, une fois #633 codée.

## 4. Mention 1 : voie nommée, **retenue**, mais selon le motif

**[V]** sur de petites bases :

| Motif | Couple tête et segment |
|---|---|
| `tete_segment_incoherent`, lignes ou stocks à deux identifiants | construction acceptée |
| `unite_segment_incoherent`, stocks, contrat qui change de segment d'un inventaire à l'autre | **refus** `sortie_non_renseignee` |

Dans le second cas, l'unité recodée disparaît d'un inventaire sans sortie. Sa voie est de renoncer à la segmentation. D'où deux textes pour l'avertissement et deux pour le refus. Si les deux motifs sont présents sans règle d'exclusion, les deux orientations se suivent.

Le moteur ne vérifie pas que le segment est bien une caractéristique du contrat : le « si » du texte est nécessaire.

## 5. Textes finals

**Vocabulaire.** **[V]** Mêmes clés sous les deux porteurs. Sous `contrat`, aucun mot « décès » ni « mortalit », selon la règle de `test_vocabulaire_rapport.R`. Aucun « exact », aucun « $ ». Pour `coder` :
- `vt()` est la fonction locale de `MENTIONS_RAPPORT_PAR_ETAT_DE` ;
- quatre entrées diffèrent entre les deux porteurs, à ajouter aux entrées visées du test T3 : `table_ponderee_1`, `table_ponderee_certification`, `comparaison_table_ponderee`, `table_du_moment` ;
- les textes « Sans objet » ne sont jamais rendus : le rôle est refusé sous une transition du contrat, et `table_du_moment` n'est appelée que pour l'arrivée `deces`.

```r
table_ponderee_1 = paste("Table pondérée par les montants (table/ponderation), et non par têtes : les taux rapportent les montants des",
  vt("pluriel"), "aux montants exposés. Montant déclaré : nature "),
table_ponderee_2 = ", date de mesure « ",
table_ponderee_3 = " », montant ",
table_ponderee_4 = paste(" de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé :",
  "elle ne se transpose pas, sans justification, à une autre définition du montant, à un portefeuille dont les",
  "montants sont répartis autrement, ni à un calcul en nombre de têtes. Le moteur ne vérifie pas la définition",
  "déclarée."),
table_ponderee_certification = if (identical(etat_de, "tete")) paste(
  "Les articles A132-18 du Code des assurances, A223-8 du code de la mutualité et A932-3-11 du code de la sécurité",
  "sociale, qui demandent qu'une table d'expérience soit établie d'après des données d'expérience et certifiée par un",
  "actuaire indépendant agréé, ne disent rien d'une pondération par les montants : l'outil ne conclut pas sur ce point.",
  "Pour une table certifiée, il revient au certificateur d'apprécier cette pondération et de définir les conditions",
  "d'application et de validité de la table. Les Lignes directrices mortalité de l'Institut des actuaires (2006,",
  "chap. 1, II.1) signalent que, pour des montants nets de réassurance, « un changement du programme de réassurance",
  "peut rendre la table de mortalité d'expérience caduque ».")
  else "Sans objet : pondération par les montants refusée sous une transition du contrat.",
comparaison_table_ponderee = paste(
  "Table d'expérience pondérée par les montants (table/ponderation) : un écart avec une table de comparaison peut tenir en",
  "partie à la pondération, si", vt("mortalite"), "dépend du montant. L'étape comparaison ne mesure pas cette part et n'en",
  "donne pas le sens. Le facteur pondéré rapporté au facteur non pondéré (colonne smr de",
  "etapes/positionnement/resultat/smr_pondere et de etapes/positionnement/resultat/smr) dit, par segment et aux âges",
  "estimés, l'écart entre les deux mesures sur ces données, hasard compris."),
comparaison_rente_ponderee = paste(
  "Règle des rentes viagères et table d'expérience pondérée par les montants : A132-18, neuvième alinéa, du Code des",
  "assurances, A223-8 du code de la mutualité et A932-3-11 du code de la sécurité sociale ne distinguent pas selon la",
  "pondération de la table certifiée ; la comparaison est restituée comme pour une table non pondérée, sans verdict.",
  "L'arrêté du 1er août 2006 (art. 2), qui désigne TGF05 et TGH05, ne dit pas si ces tables sont pondérées."),
table_du_moment = if (identical(etat_de, "tete")) paste(
  "Table du moment : elle décrit la mortalité de la période d'observation déclarée (fiche/plan/periode) et ne comporte",
  "aucune évolution future de la mortalité, hors ce qu'une marge déclarée (table/marge) représenterait. L'outil suppose la",
  "mortalité stable sur cette période et ne le teste pas ; les Lignes directrices mortalité de l'Institut des actuaires",
  "(2006, chap. 1, I) demandent de vérifier « qu'il n'y a pas d'évolution sensible de la mortalité sur la période",
  "retenue ». Dans une construction sans étape lissage, qui refuse ce découpage, le paramètre par_annee de l'étape",
  "exposition donne les taux bruts par âge et par année et, si l'étape validation est au plan, un rapport observé /",
  "attendu par année, tous segments réunis : ces éléments aident à la vérification sans la remplacer. Quand la table sert",
  "au calcul d'une meilleure estimation, ce calcul « tient compte des évolutions futures attendues susceptibles d'avoir",
  "une incidence importante sur les entrées et sorties de trésorerie nécessaires pour régler les engagements d'assurance",
  "et de réassurance sur toute leur durée de vie » (règlement délégué (UE) 2015/35, article 29) : l'outil n'évalue pas",
  "ces évolutions. Leur appréciation et leur prise en compte incombent à l'utilisateur de la table.")
  else "Sans objet : mention propre à la transition de la personne.",
```

**Avertissement `exclusion_segments_multiples`** (étape `donnees`, transition de la personne seulement, hors du jeu des mentions) :
```r
# motif tete_segment_incoherent
paste("Exclusion de têtes à segments différents : %d ligne(s) sur %d, dont %d porte(nt) un décès sur %d. Si le segment",
  "est une caractéristique du contrat (produit, réseau) et non de la personne, cette exclusion biaise les taux : elle",
  "écarte de préférence des personnes observées assez longtemps pour avoir plusieurs segments, effet qui surestime la",
  "mortalité ; un effet de composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape",
  "ni par l'étape importance_exclusions. Voie sans cette exclusion : former avant l'outil un identifiant de tête par",
  "couple tête et segment (documentation, section de l'unité d'observation).")
# motif unite_segment_incoherent ; premier %s : « têtes » (id_tete seul) ou « contrats » (id_contrat déclaré)
paste("Exclusion de %s à segments différents d'un inventaire à l'autre : %d ligne(s) sur %d, dont %d porte(nt) un décès",
  "sur %d. Si le segment a changé pendant l'observation, cette exclusion biaise les taux : elle écarte de préférence des",
  "personnes observées assez longtemps pour changer de segment, effet qui surestime la mortalité ; un effet de",
  "composition, de sens inconnu, peut s'y ajouter. Ce biais n'est pas mesuré, ni par cette étape ni par l'étape",
  "importance_exclusions. Voie sans cette exclusion : renoncer à cette segmentation (documentation, section de l'unité",
  "d'observation).")
```

**Complément du refus `ligne_invalide`** (`orientation_refus`, transition de la personne) :
```r
# motif tete_segment_incoherent : texte du premier avis, inchangé
paste(" Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes",
  "biaise la table, en général vers une mortalité surestimée : former avant l'outil un identifiant de tête par couple tête et segment, le",
  "déclarer dans la provenance, ou renoncer à cette segmentation (documentation, section de l'unité d'observation).")
# motif unite_segment_incoherent
paste(" Si le segment a changé pendant l'observation, exclure ces lignes biaise la table, en général vers une mortalité",
  "surestimée : renoncer à cette segmentation (documentation, section de l'unité d'observation).")
```

**Ordre dans `mentions_table_finale()`** : mentions existantes, puis `table_ponderee`, `table_ponderee_certification`, enfin `table_du_moment`.

**Tests à ajouter**
- `unite_segment_incoherent` sous rachat : aucun avertissement `exclusion_segments_multiples`, aucune orientation nouvelle.
- Les deux motifs, avec leur voie, éprouvés de bout en bout.
- Les deux conditions des mentions de comparaison.

## Retour

- **Statut** : `complet`.
- **Résultat** : retouches visées. Trois textes modifiés par rapport à `regulatory` : comparaison scindée, fin de `table_du_moment`, avertissement par motif. Mon premier avis est corrigé sur le lissage et sur la voie du couple.
- **Preuves**
  - *Vérifiées* : tableau du § 3 ; refus `lissage_par_annee` ; voies du § 4 ; vocabulaire et évaluation des mentions.
  - *Démontrées* : sens de l'écart de pondération ; quotient θ^w/θ constant aux âges estimés.
  - *Hypothèses* : comportement de la validation pondérée par année, d'après la spécification et un prototype.
  - *Non vérifiées* : rendu par `ecrire_rapport()` et dans le CSV ; citations juridiques, reprises de `regulatory` et non relues.
- **Informations manquantes** : aucune.
- **Décisions non résolues** : Q-R1 (mainteneur), dont dépend `table_ponderee_certification` ; Q-M1, inchangée. Aucune question nouvelle pour le mainteneur.
- **Critères déclenchés** : aucun désaccord de fond avec `regulatory`. Aucun taux, verdict ni table finale ne change.
- **Prochaine action recommandée** : `regulatory` confirme la phrase sur l'arrêté de 2006 et la fin de `table_du_moment` ; `architect` place la clé nouvelle `comparaison_rente_ponderee` à (0″).

**Scripts**, dans `/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/` : `annee.R`, `annee2.R`, `stocks.R`, `couple.R`, `textes2.R`, `ctrl2.R`. Graine 22 529 904 employée, à ajouter aux graines déjà prises. Aucune écriture dans le dépôt ni sur GitHub.
