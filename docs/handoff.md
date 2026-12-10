# Handoff — claude/comparaison-tables (10/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `2f619d8` (parent de ce commit), égale à `origin/claude/comparaison-tables` ; PR brouillon #528.
>
> **Batteries** sur `2f619d8`, lancées par la session depuis la racine, par chemin absolu, sous `LC_ALL=C.UTF-8`, code de sortie 0 pour les trois :
> - unitaire : 6742 tests, 0 échec ;
> - reproductibilité : 860 tests, 0 échec, 22 échecs attendus (transition #523 de R1 à R22) ;
> - concordance `--strict` : 769 tests, 0 échec, 10 échecs attendus (#523, lignes de `tests/concordance_attente.csv`).
>
> **CI** de `2f619d8` à la rédaction : 5 contrôles `success`, « Batteries (R 4.3.3, C.UTF-8) » en cours ; la poussée de ce handoff l'annule (`cancel-in-progress`). Celle du commit du handoff fait foi.

## 1. Suite prévue

Branche **B58** (plan au § 1.61 de `docs/feuille-de-route.md`, bloc « Plan réordonné » de l'avancement ; ADR 0023 accepté). Faites : (0), (0′), (1) document de #434, (2) #514, (3) #523. Restent, dans l'ordre :

1. **(4) #524**, étape `comparaison` : `coder-approfondi` d'office (circuit 1 avec `regulatory`), selon l'ADR 0023 (points 1 à 15 et annotation du 10/12/2026 des points 5.5 à 5.7) ; R1 et règle R-a dès ce commit, **aucun refus d'une table non fermée** (M887) ; décalages par une fonction de `donnees`, TH 00-02 seule, nature `autre_cas_de_vie` seule (M874, M889) ; `facteur_rente(duree =)` à bits inchangés ; `fiche$decalages_age` (transition déclarée, pas de régénération) ; témoins T1 à T12 ; contre-vérification hors CI (`lifecontingencies`) et recoupement direct. Puis `audit`, visa d'`actuary-approfondi`, conformité de `regulatory-approfondi`.
2. **(5) #434 code réduit** (zone fermée en regard, marque « q = 1 implicite (R1) », mentions), dans le commit de (4) ou à part sans refus.
3. **(R)** étape de références unique, sur la CI, par la session : R1 à R22 (fiche seule, visa d'`actuary-approfondi`), transitions retirées (dont `transition_523()` et sa garde `controle_vide_523()`), **R23 créée** (visa du mainteneur).
4. **(6)** passage unique de `docwriter` (#514, #523, #524, #434), validation d'`actuary-approfondi`, contrôle de `regulatory-approfondi` ; (7) revue finale complète ; (8) consignation de fin, handoff, sortie du brouillon.

**Première action** : brief de `coder-approfondi` pour #524, avec les points ouverts de la rubrique 2 qui le concernent.

## 2. En cours, et pourquoi

Rien de non commité. Points ouverts, écrits nulle part ailleurs ou dispersés :

- **Pour #524** : (a) agrégation de `ordre_fenetre` quand la fenêtre [x, min(…, L)] est vide (x > L) et absence de marque R1 en ω pour une table fermée — déductions d'`architect`, à confirmer par `actuary` ; (b) mention « table de comparaison d'un autre sexe que le segment […] (arrêté du 1er août 2006, art. 2) » à viser par `regulatory` ; (c) `regulatory` dit si E2.17 doit citer la mention « décalages d'âge de A132-18, huitième alinéa, non appliqués ; comparaison informative » (elle est dans l'ADR 0023, point 8.4) ; (d) la citation « A132-18, neuvième alinéa » n'entre dans `docs/latex/` qu'après consignation de la lecture dans un fichier de provenance (E2.25 ; par exemple `Porteurs-usages` de `tgh05` et `tgf05`, commit `donnees:`) ; (e) texte de `MENTIONS_RAPPORT$integrite_hors_2` à relire par `actuary` (`qx` en structure seule) ; (f) étape (5) dans le commit de (4) ou à part : choix de la session au vu du diff.
- **#523, laissés ouverts** : constat mineur A de l'audit final (`date_iso()` de `R/donnees.R` duplique `texte_date()` de `R/rapport.R`, alors que `rapport` peut appeler `donnees` : unifier, ou tester `identical()`) ; question d'`audit` à `actuary` : le drapeau `mention_l111_7` ne lit que la clé `sexe` (un segment H/F sous un autre rôle n'aura pas la mention) — à documenter à (6) au moins.
- **Documentation (6)** : exemple de plan `docs/latex/doc_outil_tables.tex:5918` sans `validite_usage` (serait refusé) ; « ne suppose $q_L = 1$ » encore présent dans la partie `donnees` (table unique 2024) ; retirer les 10 lignes #523 de `tests/concordance_attente.csv` ; surfaces d'impact aux messages de `d0db47a` et `2f619d8`.
- **Mineurs hors code** : corps de #529 emploie « ω » pour une table de comparaison (contre M873) ; corps de #434 dit que les 41 générations de la table unique impriment leur l nul « à 117 ans » (faux pour 21 : 117 à 120).
- **Outillage du conteneur** : TeX Live (dont `texlive-fonts-extra`) installé par apt pour recompiler le PDF ; disparaît avec le conteneur. Archive DILA LEGI (1,26 Go) et extraits seulement dans le scratchpad de la session.

## 3. En attente du mainteneur

- Visa de **R23** à l'étape (R).
- Issues proposées non créées : **L1** (tables INSEE d'E2.26 non embarquées) et **L2** (mesure de bout en bout à la volumétrie cible, E4.8) : corps au § 3 de la feuille de route, bloc « Corps des issues à créer » ; accord distinct requis (M868).
- Pour information : #514 fermera aussi son point 2, inclus hors du rattachement de M850 (message de `d0db47a`) ; nom du refus `echeance_anterieure_certification` retenu contre le nom indicatif de l'ADR 0023, point 3.3 (accord d'`actuary-approfondi` ; à consigner dans une annotation de l'ADR par `architect`).

## 4. Renvois

- **PR #528** : corps (avancement, résultats modifiés, escalades) ; commentaire 7584714253 (bilan du journal, `--depuis 2026-12-10T08:00:00Z` ; `controle_bilan_journal.sh 528` au statut 0).
- **Commits de la branche** : `f056b5a` point d'étape ; `97e5b08`, `81c4f47` ADR 0023 et amendements ; `d0db47a` #514 ; `5fad512` extraits DILA ; `c6d3a23` annotations ADR 0023/0019 ; `90b7b98` document de #434 ; `2f619d8` #523.
- **Issues** : périmètre #434, #514, #523, #524 (`Closes`) ; #529 créée (hors B58) ; #525 à #527 créées ; commentaires 7582097372 (#524), 7582097676 (#523), 7582097963 (#276, portée partielle), 7579760193 (#520).
- **Feuille de route** : § 1.61 (avancement, plan réordonné) ; § 3 (62 issues ouvertes, *vérifié* à la rédaction) ; § 4 : M861 à M889, prochain numéro libre **M890**.
- **ADR 0023** (accepté le 10/12/2026) ; annotations du 10/12/2026 des ADR 0007, 0011, 0012, 0015, 0018, 0019, 0020.
- **Handoff précédent** : `a4013ed` (fin de B57).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (d'office, circuit 1) pour #524 puis #434 code ; `audit` léger à chaque étape ; `actuary-approfondi` (visa, points ouverts a et e) ; `regulatory-approfondi` (points b, c, d ; conformité de #524).
- Fable : 1/3 consommé pour B58 ; ne pas l'employer sans un cas du § 4.1 de `docs/agents/routage.md`.
- (R) : workflow de régénération sur la CI, par la session seule, après visas.
- En fin de branche : `docwriter` (règle 9), `audit` effort `high`, `regulatory-approfondi`, `/code-review`, puis `architect-approfondi` pour la consignation de fin.
