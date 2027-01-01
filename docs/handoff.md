# Handoff — claude/suivi-experience (31/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `f359846`. Batteries, machine de session, R 4.3.3, `C.UTF-8`, sur le `R/` et les `tests/unitaires/` de `43bceab`, inchangés depuis : unitaires, 8 987 tests ; reproductibilité, 1 204 ; concordance `--strict`, 1 005 (rejouée sur `f359846`) ; 0 échec partout. CI : sept contrôles verts sur `32bb19d` ; sur `43bceab`, trois verts et trois en cours, que la poussée du présent commit annule ; la CI du présent commit fait foi.

## 1. Suite prévue

B78 (PR #665) est terminée. Reste sa sortie du brouillon, si la PR est encore en brouillon à la lecture, puis la fusion, qui revient au mainteneur (commit de fusion).

1. **Avant la fusion** : `docs/agents/handoff.md`, « Sortir du brouillon », étapes 3 à 5. Toute correction de plus impose un nouveau handoff.
2. **Après la fusion** : vérifier que #658 à #662 sont fermées et que #656, #663, #664, #667 et #668 restent ouvertes.
3. **Branche suivante** : commande du mainteneur, puis point d'étape d'`architect` en premier commit (M688). Candidate : `claude/suivi-experience-suites`, seconde branche du suivi (feuille de route, § 2).

## 2. En cours, et pourquoi

Rien d'engagé. À savoir pour la suite :

- **#667 change des résultats** : R8, R9, R10, R28, R29, R33, R37 et R38 seront à régénérer, avec tableau avant / après et visa. Les tableaux et passages maintenus par M1318 sont à refaire en même temps, et un texte de statut (`lignes_exclues`), figé dans R37 et R38, est à compléter alors.
- **Contrôle « table de génération »** du § 11 de la spécification : non couvert par #662, reporté à #663. Le corps de #663 ne le dit pas encore (rubrique 3).
- **« 602 rejets, erreur type 8 »** dans la documentation, contre 604,7 ± 7,9 dans l'avis d'`actuary` : deux exécutions du même recalcul, sous des tirages différents ; ce n'est pas une erreur de recopie.
- **Simulation longue dans un conteneur** : une commande d'arrière-plan est arrêtée au bout de deux heures au plus. Le passage de #662 l'a été trois fois au moins, sans perte, parce que le script reprend au lot suivant ; le lancer par `setsid nohup`.
- **CI** : une poussée annule la CI du commit précédent, et l'agrégateur « Tests » passe en échec ; chercher `cancelled` avant de conclure.
- **Lots bruts de #662** : hors dépôt, perdus avec le conteneur. Le relevé versé et les graines suffisent à les refaire (environ 5 h sur un cœur).

## 3. En attente du mainteneur

- **Fusion de la PR #665**, une fois la CI verte.
- **#663** : accord pour y écrire le contrôle « table de génération » reporté de #662.
- **Au plan de la seconde branche** : six issues pour cinq au plus (#663, #667, #650, #640, #459, #664 ; M1301 fait sortir #640 la première) ; #666 et #668 sans branche. #666 change R8, R9 et R10, comme #667.
- **À revoir avec un lecteur** : le résultat principal du rapport de suivi n'arrive qu'à la 12e section sur 19 (ADR 0029, (ab)).
- **Article de Richards** (2016) : non lu, à déposer ou hôte à autoriser avant la livraison.
- Prochain numéro de décision libre : M1322.

## 4. Renvois

- **PR #665** : avancement, résultats, escalades, bilan du journal. Fable : 1/3.
- **Feuille de route** : § 1.81, § 2, § 3, § 4 (M1297 à M1321).
- **ADR 0029**, seconde annotation, à lire par la fin, (a) à (al) ; **ADR 0009**, annotation du 31/12/2026, acceptée (M1317).
- **Documentation** : section `sec:suivi`, en fin de Partie X.
- **#662** : `docs/recherche/`, `2026-12-31-suivi-experience-constat-portefeuilles-releve.md` et `…-avis-actuary.md`.
- **Validation de la documentation** : même dossier, `2026-12-31-suivi-experience-documentation-validation-actuary.md` et ses scripts (Wilcoxon).
- **Commits depuis le handoff précédent** (`e99c22f`) : R37 et R38 `0bffbad` ; #662 `f539fc9` ; documentation `a179db6` à `32bb19d` ; revue finale `8950ddc` à `43bceab` ; M1318 `f359846`.
- **Issues** : #668 créée ; #656 et #667 complétées.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan : `architect-approfondi`.
- #667 : `actuary-approfondi` pour la spécification (statistique, seuil, source), avant tout code ; circuit 1.
- #663 : circuit 1, `regulatory-approfondi` si une table homologuée est touchée.
- Partir d'agents neufs : ceux de la branche ont atteint 500 000 tokens de contexte ou plus.
