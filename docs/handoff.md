# Handoff — claude/tolerances-permutation (10/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `0c54744` (parent de ce commit), égale à `origin/claude/tolerances-permutation` ; PR brouillon #521.
>
> **Batteries** sur `0c54744`, lancées par la session depuis la racine sous `LC_ALL=C.UTF-8`, code de sortie 0 pour les trois :
> - unitaire : 6706 tests, 0 échec ;
> - reproductibilité : 815 tests, 0 échec ;
> - concordance `--strict` : 732 tests, 0 échec.
>
> **CI** : sur `0c54744`, 3 contrôles en `success` et 3 jobs R en cours à la rédaction ; la poussée de ce handoff les annule (`cancel-in-progress`). La CI qui fait foi est celle du commit du handoff. Les CI de `438df20` et des têtes intermédiaires ont été annulées par les poussées suivantes (agrégateur « Tests (R 4.3.3) » en `failure` sur `438df20` pour cette seule raison : jobs R `cancelled`).

## 1. Suite prévue

Toutes les étapes du plan (`docs/feuille-de-route.md`, § 1.60) sont faites, (6) comprise (`0c54744`). Il reste, dans cet ordre :

1. `bash .claude/outils/controle_handoff.sh origin/claude/tolerances-permutation` au statut 0 et `bash .claude/outils/controle_bilan_journal.sh 521` au statut 0 (déjà 0 avant ce handoff : commentaires 7570070153 et 7578973054) ; sorties citées au corps de la PR, cases « Handoff à jour » et « Bilan du journal des agents » cochées ;
2. CI verte sur le commit de ce handoff (quatre jobs de `.github/workflows/ci.yml`) ;
3. sortie du brouillon : `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/521/ccr/ready_for_review` ;
4. fusion par le mainteneur (commit de fusion), puis vérifier que #515, #510 et #509 sont fermées.

**Première action**, si la session précédente s'est arrêtée avant la sortie du brouillon : refaire les étapes 1 à 3.

## 2. En cours, et pourquoi

Rien de non commité. Ce qui n'est écrit nulle part ailleurs :

- **Mineurs laissés sans correction**, par décision de la session (affichage d'une mesure hors CI, verdict rouge préservé ; relecture d'`audit` sur `899ca0d..438df20` : « ne demandent pas de reprise ») : n1 `tests/mesures/outils_restitution_permutation.R:90` (`non_fini` lu sur la ligne du maximum) et n2 `tests/unitaires/test_regle_absolue_permutation.R:174` (commentaire « 4e-14 » pour 3e-14), repris en issue proposée N4 ; n3 : le message de `349b879` annonce tous les littéraux échappés, trois ne le sont qu'en `bb33543` (historique non réécrit).
- **Scénario adverse « chemin à espace »** : seul le lancement par **chemin absolu** exerce le site de premier niveau des batteries (mesure d'`audit` : sur `origin/main`, chemin relatif exit 0, chemin absolu exit 1). La branche passe les trois batteries par chemin absolu. Consigné à la calibration de B57.
- **TeX Live** a été installé par apt dans ce conteneur par `docwriter` pour recompiler le PDF (pdfTeX-1.40.25) ; il disparaît avec le conteneur.
- **Avertissement de la batterie unitaire** `dir.create(… inst/extdata) already exists` (`tests/unitaires/test_harnais.R:467`) : préexistant sur `main`, sans échec ; issue proposée N2.

## 3. En attente du mainteneur

- **Fusion** de la PR #521, une fois la CI verte et la PR sortie du brouillon.
- **Issues proposées, non créées** (titres, libellés et corps au § 3 de la feuille de route, bloc « Fin de branche de B57 ») :
  - N1 : pas d'issue ; commentaire proposé sur #520 (trois scripts de contrôle absents de `tab:scripts-controle`, dont `git_dans_mesures.R`) ;
  - N2 : avertissement `dir.create()` et libellé périmé du témoin R5 de `test_harnais.R` ;
  - N3 : resserrer l'écart D2 de `decodage_chemin_script.R` (le grep doit lire `commandArgs()`) : décision de principe ;
  - N4 : mineurs n1 et n2 du mode 497.
- **Pour information** : mention datée du 10/12/2026 de l'ADR 0009 (troisième annotation, (c) étendu à `statistiques/valeur` sous M857 et M858 ; seconde annotation du 08/11/2026, (a) 2 ajoutée aux lectures dépassées), sans décision nouvelle ; à contester si l'écart à la lettre de M416, (3) pour `statistiques/valeur` demandait sa propre décision.

## 4. Renvois

- **PR #521** : corps (avancement, escalades) ; commentaires 7570070153 (bilan du conteneur précédent) et 7578973054 (escalades de fin et bilan de ce conteneur, `--depuis 2026-12-10`).
- **Commits depuis le handoff précédent** (`d31a79b`) :

  | Étape | SHA | Objet |
  |---|---|---|
  | (4) | `5aed0fb` | docs #515 |
  | (4) | `4c3a367` | docs #510 |
  | (4) | `49ba656` | docs #509 |
  | (4) | `814b91f`, `461d1ed` | réserves d'`actuary-approfondi` |
  | (5) | `6556a4b`, `899ca0d` | constats m1 à m4 d'`audit` (#515, #509) |
  | (5) | `349b879`, `bb33543`, `438df20` | constats de `/code-review` (#510, #509, #515) |
  | (6) | `0c54744` | consignation de fin, mention datée de l'ADR 0009 |

- **Feuille de route** : § 1.60 (état des étapes, calibration de B57, escalades) ; § 3 (#509, #510, #515 fermées à la fusion ; N1 à N4) ; § 4 : aucune décision nouvelle, prochain numéro libre **M861**.
- **ADR 0009** : troisième annotation du 09/12/2026 et mention datée du 10/12/2026.
- **Handoff précédent** : `d31a79b`.

## 5. Skills, agents et workflows suggérés

- Aucun agent pour finir B57 : seulement les deux scripts de contrôle, la CI et la sortie du brouillon.
- Après la fusion : **`architect-approfondi`** pour le point d'étape après B57 et le plan de B58 (candidate `claude/marge-comparaison`, dont la dépendance à B57 est levée), avec la création de N2 à N4 sur accord du mainteneur ; le mainteneur a demandé à cette occasion un bilan de ce qui reste pour la v1 (requis ou reportable, branche par branche).
