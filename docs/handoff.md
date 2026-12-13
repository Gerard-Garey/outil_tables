# Handoff — claude/marge (13/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1e09f6d` (parent de ce commit), égale à `origin/claude/marge` ; PR brouillon #537.
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`) :
> - unitaires : 7230 / 0 / 0, session, sur `1e09f6d` ;
> - reproductibilité : 916 / 0 / 0, session, sur `1e09f6d` ;
> - concordance `--strict` : 794 / 0 / 0, mesurée par `audit` sur `f15f1d7` + le diff de `1e09f6d`.
>
> **CI de `1e09f6d`** : en cours à la rédaction. Documentation, Absence de Java et Contrôles du dépôt sont en `success` ; les deux jobs de batteries et Locales et écritures tournent encore. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B59 est terminée. Revue finale complète faite (règle 10), corrections revues sur leur diff, consignation de fin faite par `architect` (`fb81e03`). Reste à faire :
1. le contrôle `controle_handoff.sh` ;
2. la CI verte sur ce commit ;
3. la sortie du brouillon par la session.

La session de ce handoff s'en charge. Si elle est interrompue avant, la prochaine session :
- vérifie la CI de ce commit (`gh api repos/Gerard-Garey/outil_tables/commits/<SHA>/check-runs`, quatre jobs de `.github/workflows/ci.yml`) ;
- puis sort la PR du brouillon : `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/537/ccr/ready_for_review`.

Après la fusion par le mainteneur, il faudra vérifier que #530, #529 et #485 sont fermées, puis faire le point d'étape d'`architect`.

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne figurent dans aucun autre document :

- **Commits postérieurs à la consignation de fin `fb81e03`**, absents du § 1.62, qui les annonce comme « à suivre » :
  - `f15f1d7` : constat C1 de l'audit `high`. Le facteur de `marge_usage_best_estimate` est rendu sans perte. Témoins M16b et M13b (Q1, risque (i) de l'ADR 0024).
  - `1e09f6d` : correctif `/code-review`. L'état de l'effet de structure était faux âge par âge (`ifelse()` sur un scalaire, `effet_structure_attendus_table()`). Les références R21 et R26 sont inchangées, leurs 75 âges étant réellement `produite` (mesuré). S'y ajoute `dt[["age"]]` dans `controler_fermetures_comparaison()`.
  - Le point d'étape suivant les consignera.
- **Constat mineur M2 de l'audit, non corrigé.** Une `exposition_centrale` NA à un âge retenu ferait échouer l'état global de l'effet de structure. Le cas est jugé inatteignable (exposition manquante en défaut, `R/donnees.R`). Non vérifié jusqu'à `construire_table()`.
- **Décompte de reproductibilité.** Un audit a compté 915 tests sur sa copie, et la session 916 sur la tête. L'écart vient de la copie (environnement), pas du code.
- **Fichiers parasites.** `/r.out`, `/c.out`, `/m.out` et `/g.out` sont des journaux de batterie écrits par erreur par un agent à la racine du conteneur, hors dépôt et sans effet.

## 3. En attente du mainteneur

- **Issues proposées, non créées** :
  - « moteur : fermeture déclarée d'une table de comparaison de génération (suite de #529, M917) », par `actuary-approfondi` (validation de fin de B59, point (e)), libellés `enhancement` et `needs-triage`. Le corps est en annexe : il n'est écrit nulle part ailleurs.
  - Pente négative Coale-Kisker (§ 3 de la feuille de route, bloc « B59, #529 ») : toujours sans réponse.
- **Pour information, aucune action demandée** :
  - O1 de `regulatory-approfondi` : `comparaison_fermee_2_embarquee` pourrait laisser croire qu'une table du moment imprimée est la référence de la règle des rentes. La phrase reste vraie.
  - I1 : « utilisateur / certificateur » contre « entreprise » ; texte arbitré par M919.
- **Toujours ouverts** :
  - issue à rédiger sur la couche texte des extraits du JOUE ;
  - question (Q2) de l'ADR 0024 (`AGE_ABERRANT`) ;
  - lieu hétérogène des statuts (hors B59) ;
  - retouche facultative du commentaire de `dernier_age_valeur` (`R/validation.R`, vers la ligne 5486 ; actuary : juste, retouche facultative).
- **Issues créées dans cette session** : #542 (règle absolue à échelle nulle) et #543 (statuts de la comparaison sous une marge non neutre, M948).

## 4. Renvois

- PR #537 ; commentaires de bilan du journal 7630748587 (11/12) et 7675024079 (13/12).
- Commits de la session, de `0981e7f` à `1e09f6d` (`git log --oneline d3231f0..HEAD`, 18 commits). Les messages portent les tableaux avant / après et les surfaces d'impact.
- Exécutions de la CI de références :
  - création 49026773398 (R25 à R27, sur `602e87a`), versée en `0981e7f` ;
  - régénération 49097959382 (R25 à R27, sur `e0a4c5f`), versée en `cf9d6a9`.
- Décisions : M941 à M948, au § 4 de `docs/feuille-de-route.md` (prochain numéro libre M949) ; § 1.62.
- ADR 0009 et 0024 : annotations du 13/12/2026 (plusieurs pour chacun).
- `docs/exigences.md`, E2.17, amendement de forme du 13/12/2026.

## 5. Skills, agents et workflows suggérés

- Après la fusion : `architect` pour le point d'étape, avec consignation de `f15f1d7` et `1e09f6d` et l'ouverture de la branche suivante (#542, #543 et l'issue de génération, selon la décision).
- Fable : 2 consultations sur 3 consommées pour B59, aucune dans cette session.

## Annexe — issue proposée par actuary-approfondi (non créée)

**Titre** : moteur : fermeture déclarée d'une table de comparaison de génération (suite de #529, M917). **Libellés** : `enhancement`, `needs-triage`.

> *Rédigé par l'agent actuary (IA).*
>
> **Contexte.** #529 ferme les seules tables de comparaison du moment (M917) ; une table à axe `generation` déclarée pour une fermeture est refusée `comparaison_fermeture_table_generation` et reste lue telle qu'imprimée sous R1. La spécification 7625843146 annonçait une issue de suite ; l'ADR 0024 range ce cas dans « Ce que l'ADR ne règle pas ».
> **Enjeu.** Survie à 65 ans au-delà du dernier âge à valeur, génération 1960 (spécification, *rapporté*) : TGH05 2,1·10⁻⁵, TGF05 1,8·10⁻⁴, table unique 2024 8,4·10⁻⁵. Faible sur les tables embarquées ; réel pour une table de génération importée qui s'arrête tôt.
> **Transition** : vivant → deces, étape `comparaison`, table B de génération.
> **Questions à trancher** : déclaration par (table, sexe lu, génération) ou règle commune sur l'axe d'âge ; dernier âge imprimé variable selon la génération (TGH05 : 113 à 120) ; générations 1900 à 1940 de la table unique 2024, dont le dernier q imprimé vaut 1 par calcul (artefact d'arrondi, M873) : refus ou sans objet ; les méthodes Denuit-Goderniaux, Kannisto K1 et Coale-Kisker ajustées sur les âges élevés d'une colonne de génération mêlent des années calendaires, à justifier avant tout choix.
> **Validation** : lignes `imprimee` `identical()` à celles du même plan sous `aucune` ; recoupement direct des paramètres et des facteurs (comme T4 et T5 de `tests/unitaires/test_comparaison_fermee.R`) ; `q = 1` écrit à l'âge de fin par génération.
> **Hors périmètre** : Kannisto K2 ; tout remplacement de la lecture sous R1.
> **Impact** : aucun sur les références existantes (plans sous `aucune` ou tables du moment).
