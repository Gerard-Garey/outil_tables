# Valeurs retirées de la documentation (lot 1 de #653, B77)

> *Rédigé par l'agent docwriter (IA), le 30 décembre 2026.* Chiffres retirés de `docs/latex/doc_outil_tables.tex` (E3.4 ; M1286, M1288) et qui, sauf mention, ne se lisaient dans aucun fichier du dépôt. Ils sont recopiés de leur source, relue le 30/12/2026, et non remesurés, sauf mention. Lignes du document à `4fdd41d`.

## 1. Niveau réel du test d'homogénéité, constat m8 (l. 36437)

Source : https://github.com/Gerard-Garey/outil_tables/issues/185#issuecomment-6747045250, § 2. *Constat de simulation*, hors batterie : 10⁴ réplications par cas, erreur Monte-Carlo 0,0022 sur un taux de 5 %.

| Cas | Niveau réel au seuil de 5 % |
|---|---|
| 71 strates, 2 groupes, 0,3 décès attendu par strate | 0,0490 |
| idem, 0,1 décès attendu par strate | 0,0468 |
| 3 groupes | 0,0463 |
| 10 strates, 5 décès en tout | 0,0415 |

## 2. Points dégénérés de la recherche de λ sous `laml` (l. 21991)

Source : https://github.com/Gerard-Garey/outil_tables/issues/410#issuecomment-7304047460, § 3. *Constat de simulation* selon l'avis ; *constat de mesure* selon la documentation (décompte sur des jeux fixés, qui ne borne aucune fréquence). 6 000 recherches non indépendantes (cinq scénarios de 200 répliques, soit 1 000 jeux, z = 2 à 4, intervalles [10⁻², 10⁸] et [10⁻⁶, 10⁸]).

- Points de grille dégénérés : tous à λ ≤ 46 ; jusqu'à 11,4 par recherche en moyenne.
- Aucun k* dégénéré, ni voisin de k* dégénéré, ni évaluation de Brent dégénérée, ni ajustement retenu dégénéré.
- Borne supérieure de Clopper-Pearson pour 0 sur 6 000 (95 %, bilatérale) : 0,06 %, indicative.

## 3. Cellules très inférieures au taux vrai (l. 22372)

Source du décompte : https://github.com/Gerard-Garey/outil_tables/issues/408#issuecomment-7304047114, § 2. Sur 3 000 ajustements sous `laml`, toutes les cellules à q̂ < q vrai / 100 appartiennent à une suite de bord sans décès. Borne supérieure de Clopper-Pearson pour 0 sur 3 000 (95 %, bilatérale) : 0,12 %, indicative ; elle n'est pas dans le commentaire, elle venait de la documentation (commit `17cf9a5`).

## 4. Valeurs qui se lisent dans un message de commit

Protocole de la première ligne (20 000 têtes, base connue jusqu'au 31/12/2024) : https://github.com/Gerard-Garey/outil_tables/pull/624#issuecomment-7967853235, § 1.1 ; le message de commit ne le donne pas. Les valeurs de TU14 se lisent aussi dans le libellé du test (`tests/unitaires/test_table_unique.R`), qui ne contrôle que des minimums (au moins 40 cellules, au moins 40 âges).

| Passage | Valeur | Commit |
|---|---|---|
| l. 13399, période déclarée au-delà des données | 20 000 têtes, graine 700001, base connue jusqu'au 31/12/2024, délai de déclaration nul, unité tête : fin déclarée au 31/12/2025, 1 175 décès inchangés, exposition de 43 014 778 à 47 803 943 jours (+11,1 %) | `86bedc2` |
| l. 30351, TU14 | 44 cellules à taux non nul sur 72 âges ; groupe non renseigné sans exposition à 46 âges | `265e255`, `c83e17f` |
| l. 37069, résolution de θ₈₀ sur R11 et R12 | 16 itérations au plus (huit résolutions, 21/11/2026 ; plateforme non consignée) | `e62d17c` |
| l. 43612, mentions du rapport sous `tete` | 93 mentions identiques depuis #479, sur 99 | `a396d32` pour 93 ; 99 : 93 et les six mentions que la documentation nomme encore |

## 5. Nombres de tests (F10)

Bilans datés, reproductibles par le script cité dans la documentation, sans autre usage : 51 fichiers unitaires (07/12/2026, `ffdbf3e`) ; `regle_absolue_permutation.R`, 10 tests (13/12/2026, `f72f53b`), 9 tests (mode `b65`, `505f56a`), 10 tests (mode `b59`, `1f70c0d`) ; `robustesse_recoupement_positionnement.R`, 5 tests (`039a89d`) ; aucun échec. Les bilans sous Windows sont à l'ADR 0011.
