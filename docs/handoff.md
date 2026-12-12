# Handoff — claude/marge (12/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `2e7d91a` (parent de ce commit), égale à `origin/claude/marge`, arbre propre ; PR brouillon #537.
>
> **Batteries** sur l'arbre de `2e7d91a`, sous `LC_ALL=C.UTF-8`, mesurées par `coder-approfondi` (avant le commit, arbre identique) ; non relancées par la session :
> - unitaires : 7221 tests, 0 échec ;
> - reproductibilité : 868 tests, 0 échec, 12 échecs attendus ;
> - concordance `--strict` : 962 tests, 0 échec, 51 échecs attendus.
>
> L'audit les a remesurées sur copie isolée avant la reprise mineure de P1 : 7220 / 868 / 962. `graphe_modules.R`, `identite_batteries.R`, `locale_c.R` et `messages_refus.R` sont OK.
>
> **CI** :
> - `7d01e23` est verte (sept contrôles `success`). Elle porte le code de #529 et de #485.
> - `73c5ba2` a été annulée, et son « Tests » a échoué, parce que la poussée suivante l'a remplacée.
> - `2e7d91a` : CI pas encore lancée à la rédaction. C'est la CI du commit de ce handoff qui fait foi.

## 1. Suite prévue

Les étapes faites de B59 :
- (1) #530 ;
- (3) #529 (`99af2da`) ;
- (4) #485 (`73c5ba2`) ;
- (A) audit structurel ;
- P0 (`7d01e23`) ;
- P1 (`2e7d91a`).

Le plan est au § 1.62 de `docs/feuille-de-route.md`, étape « (P) », et dans la décision M930.

**Prochaine action** : vérifier la CI verte sur le commit du handoff, puis lancer **P2**. P2 porte sur #530, décision D-A1 / M931 : renommer la colonne `facteur` de `x$table$marge` et de `etapes$marge$resultat$tables` en **`facteur_marge`**. Le changement se fait dans la constante `COLONNES_ELEMENT_MARGE`, `R/fermeture.R:~4033`. Lecteurs à adapter :
- `R/construire_table.R:~2210` ;
- `R/fermeture.R:~4412`, `:4450`, `:4454`, `:4632` ;
- `tests/unitaires/test_marge.R`.

Le paramètre du plan, `facteur`, reste inchangé. Aucune ligne de R1 à R24 ne change, puisque `table/marge` y vaut `NULL`.

Circuit de P2 : `coder-approfondi` (d'office, reprise du circuit 1), puis `audit` léger, puis visa d'`actuary`, puis commit `moteur: … (#530)`.

Ensuite :
- **P3** (#485, D-A4 / M932) : renommer `provenance_structure` en `structure_provenance` dans `effet_structure_valeur`, à `R/fermeture.R:~3738`. La mention `R/rapport.R:~2847` cite ce nom : visa d'`actuary` sur la mention.
- **P4**, commit `tests:` : classes de tolérance des 65 doubles nouveaux de R25 à R27 et confirmation des six clés provisoires de R21. La méthode d'`actuary` est rapportée ci-dessous (§ 2).
- **P5** : rejouer les scripts de l'audit (A) sur la nouvelle tête.
- Puis **(R)**, avec **arrêt au visa du mainteneur** (M929).

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne figurent nulle part ailleurs :

- **Reprise mineure de P1** (préfixe du statut `lecture_fermee`, deux commentaires, un test de jointure) :
  - relue sur son diff par la session seule, pas par `audit` ;
  - le préfixe est le texte visé par `actuary`, au caractère près, assemblé par `paste()` (`R/validation.R:4470-4474`) ;
  - à couvrir par la revue finale (étape (6)).
- **Méthode des tolérances pour P4** (avis d'`actuary` sur les constats de (A), non consigné ailleurs en détail) :
  - la classe est fixée a priori par famille d'opérations, puis confirmée par la règle des dix fois ;
  - pas de 1e-10 par défaut ;
  - classes par famille :

    | Famille | Classe |
    |---|---|
    | Déclarés et leurs échos | exacte |
    | `qx_avant` et `qx_apres` | `optimisation` |
    | `part_hommes_implicite` | `optimisation` |
    | `part_hommes_declaree` | 1e-14 |
    | Facteurs, espérances, rapports (`facteur_rente()`) | 1e-12 (M899) |
    | Survies en zone fermée de la marge | `optimisation`, à trancher par la mesure contre M899 |
    | Écarts | règle absolue `abs_1e-12` avec échelle, ligne dans `ECHELLES_ABSOLUES` (exactement 0 sous une marge neutre) |
    | `qx_comparaison` (Q-A1) | 1e-12 pour toute la colonne, avec une garde exacte des lignes `imprimee` par test de structure |
    | `fermetures` (paramètres ajustés) | 1e-12 |
    | `q_avant_raccordement`, `force_terminale` | exacte |
    | `pente_pivot`, `courbure` | 1e-12, déclarées « aucun élément fini » |

  - protocole de mesure :
    - (i) les 23 permutations de B58 ;
    - (ii) une perturbation de ± 1 ulp sur k, sur les effectifs déclarés et sur les q imprimés de la comparaison, que la permutation ne touche pas ;
    - script hors CI, retour à `actuary` avec le tableau des marges avant toute création de référence.
  - Précision d'`actuary` : K1 n'appelle pas `lm.fit` (forme close, `R/fermeture.R:1326`).
  - Les six clés provisoires de R21 (classe `optimisation`) suivent ce critère : si l'écart reste sous 1e-10 avec marge, passer en 1e-10 ; sinon motiver 1e-3.
- **Hypothèse de l'audit (A)** : R26 a été reconstruite avec des taux de marge de 0 et 2 %, que l'ADR ne fixe pas (point 13.3). À fixer par `actuary-approfondi` au plan des références.
- **Observation d'`actuary` hors périmètre**, non instruite : sous la lecture `imprimee`, `dernier_age_valeur` de `facteurs` reçoit `L`, que le commentaire de `facteurs_ligne()` décrit comme le « premier âge sans q_x ». Le nom et le commentaire semblent se contredire (contrat de B58). À examiner à (R), ou par une issue.
- **Mineurs reportés de #530** (handoff précédent, toujours ouverts) :
  - (m1) aller-retour sous `LC_ALL=C` d'un plan à marge : R25 et R26 le couvriront ;
  - (m2) témoin de la branche « marge neutre » de l'invariant (m-viii) (`tests/unitaires/test_marge.R:321`) : à ajouter au passage de P2.
- **TeX Live** n'est pas installé dans ce conteneur. À installer avant tout commit qui touche le `.tex` (paquets : `docs/latex/CONVENTIONS.md`, § 6).
- **Fichiers hors dépôt** sous `/tmp/claude-0/s/350259135538/scratchpad/` (patchs `p1_529*.patch`, scripts et journaux d'audit). L'ancien répertoire `/tmp/claude-0/s/250449320234/scratchpad/` contient les scripts de (A) (`audA/`, `t1.R` à `t19.R`), utiles pour P5. Les deux disparaissent avec le conteneur.

## 3. En attente du mainteneur

- **Visa des références à (R)** (M929) :
  - plan de R25 à R27 par `actuary-approfondi` ;
  - régénération de R1 à R24 sur la CI ;
  - annotation de l'ADR 0009 par `architect` (règle d'homonymie colonne / paramètre, Q-A1, classes).
- **Issue proposée par `actuary`, non créée** : avertissement de pente négative Coale-Kisker dans une fermeture déclarée de comparaison. Corps au § 3 de la feuille de route, bloc « B59, #529 ». Accord demandé le 12/12/2026, sans réponse.
- **Issue à rédiger** (handoff précédent) : relevé figé de la couche texte des extraits du JOUE pour le test de citation de l'avertissement de la marge.
- **Questions ouvertes de l'ADR 0024** :
  - (Q2) asymétrie de `AGE_ABERRANT` : refus à l'entrée en comparaison, au plan dans l'étape `fermeture` ;
  - hétérogénéité du lieu des statuts entre étapes (`parametres` ou `resultat`), hors B59 : une issue seulement si le mainteneur la veut.
- **Questions sur les textes de #530** (handoff précédent), à porter à `actuary` puis `regulatory` avant (5) :
  - visa des textes rédigés sans source ;
  - lignes de `STATUTS_MARGE` reprises de la comparaison ;
  - description de la combinaison perdue sous une marge non neutre ;
  - rendu `%.15g` des facteurs.

## 4. Renvois

- **PR #537** (corps, escalades).
- **Commits de cette session** :

  | Commit | Contenu |
  |---|---|
  | `7aa3ef2` | M928, M929 |
  | `99af2da` | #529 |
  | `73c5ba2` | #485 |
  | `586e0ed` | annotation de l'ADR 0024 |
  | `7d01e23` | P0 : M930 à M936, annotations des ADR 0024 et 0023, `CONTEXT.md` |
  | `2e7d91a` | P1 |

- **Feuille de route** :
  - § 1.62 (étape « (P) », notes pour (R)) ;
  - § 3 (issue proposée) ;
  - § 4, M928 à M936 ; prochain numéro libre **M937**.
- **ADR** :
  - 0024 : annotations du 12/12/2026, trois, la dernière « seconde » ;
  - 0023 : annotation du 12/12/2026 ;
  - 0022 : mention M928.
- **Messages des commits `99af2da`, `73c5ba2` et `2e7d91a`** : tableaux avant / après et surfaces d'impact documentaire pour `docwriter` (étape (5)). Le statut « facteurs de rente viagère » de `effet_structure_valeur` est à resserrer en « viagère sur une table fermée ».
- **Spécifications et lectures amont** (commentaires d'issues) :
  - #529 : 7625843146 et 7625843526 ;
  - #485 : 7625843914 et 7625844362.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` pour P2, P3 et P4, d'office (reprise du circuit 1) ; `audit` léger après chacune ; `actuary` pour les visas et pour le tableau des marges de tolérance de P4.
- `audit` pour P5 : rejouer les scripts de (A).
- `actuary-approfondi` pour le plan des références R25 à R27 à (R).
- `architect` pour l'annotation de l'ADR 0009 à (R) et la consignation de P2 à P5.
- Fable : 2 consultations sur 3 consommées pour B59.
