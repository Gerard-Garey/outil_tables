# Handoff — claude/marge-suites (14/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `fbc7e9e` (parent de ce commit), égale à `origin/claude/marge-suites` ; PR brouillon #548.
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`, session, sur `fbc7e9e`) : unitaires 7249 / 0 / 0 ; reproductibilité 952 / 0 / 0 attendu ; concordance `--strict` 794 / 0 / 0 ; codes de sortie 0. La liste d'attente de concordance est vide, comme `TRANSITIONS_EN_COURS`.
>
> **CI** :
> - `fbc7e9e` : sept contrôles en `success` (*vérifié*, `gh api …/commits/fbc7e9e/check-runs`) ;
> - `fee425c` : « Tests » en `failure`, seulement parce que trois jobs ont été annulés (`cancelled`) à la poussée suivante ; son arbre est contenu dans `fbc7e9e`, qui est vert.
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Les étapes (0) à (8) du plan de B60 sont faites (§ 1.63 de `docs/feuille-de-route.md`). Il reste la sortie du brouillon, que le mainteneur n'a pas encore demandée à la session. Première action, dans l'ordre (`docs/agents/handoff.md`, « Sortir du brouillon ») :
1. `git fetch origin claude/marge-suites`, puis `bash .claude/outils/controle_handoff.sh origin/claude/marge-suites`, qui doit sortir en statut 0 ;
2. `bash .claude/outils/controle_bilan_journal.sh 548`, qui doit sortir en statut 0 (le bilan du 14/12/2026 est au commentaire 7701652620) ;
3. cocher au corps de la PR #548 les cases « Handoff à jour » et « Bilan du journal des agents », avec la sortie des deux scripts ;
4. attendre que la CI de ce commit soit verte sur ses quatre jobs ;
5. `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/548/ccr/ready_for_review`, en citant la commande au corps de la PR ;
6. corps de la PR : un `Closes #N` par ligne, pour #540, #541, #542, #543 et #544. À vérifier avant la sortie du brouillon.

Tout commit postérieur à ce handoff le périme : il faut alors le réécrire en dernier commit.

## 2. En cours, et pourquoi

Rien de non commité. Voici les points qui ne sont écrits nulle part ailleurs, ou seulement en partie.

- **Écarts sous tolérance sur l'hôte.** R4, R5, R12 et R26 montrent des écarts de l'ordre de 1e-16 à 1e-15, avec un verdict OK. Ils viennent du LAPACK 3.12.0 du conteneur, différent de la plateforme de référence (3.10.0). Ce n'est pas un défaut.
- **Décompte de reproductibilité.** Il vaut 951 sous `LC_ALL=C` contre 952 en UTF-8 : le test T1 est sauté hors UTF-8, par conception.
- **Scratchpad partagé.** Un essai de mutation d'un agent a croisé la copie d'un autre agent. Depuis, chaque agent reçoit un dossier unique (`mktemp -d …`) ; à garder comme consigne dans les briefs.
- **Pistes écartées en (7), avec leur motif.**
  - Les deux statuts manquants sous la marge (/code-review) ne sont pas corrigés dans B60 : ils changeraient des chaînes de R25 et R26, donc une nouvelle régénération. Ils sont renvoyés à l'issue proposée (i).
  - Les décomptes NA de `apres_marge_*` ne sont pas traités : ils sont inatteignables par `construire_table()` (invariant (v) de `controler_table_finale()`, mesuré par `audit`).
  - L'Overfull de plus dans le PDF (107 → 108) est accepté : un nom de 37 caractères ne se coupe pas dans `\catalogue{}{}`. Voir l'issue proposée (iii).
- **Garde #541** de `tests/test_reproductibilite.R`. Elle est gardée et recâblée sur `REFERENCES_LUES`, contrairement au précédent #523 (`408f725`, retrait pur). La raison : la référence ne porte pas le rapport figé, donc la mention `zone_fermee_best_estimate` n'est contrôlée sur R25 et R27 que par elle.

## 3. En attente du mainteneur

- **Sortie du brouillon** de la PR #548 (rubrique 1).
- **Cinq issues proposées, non créées.** Titres, libellés et corps sont au § 3 de `docs/feuille-de-route.md` et dans le compte rendu d'`architect` repris au commentaire 7701652620 :
  - (i) statuts E2.20 de `coherence_regularite` sous la marge ;
  - (ii) titre de la section `etape_coherence_regularite` ;
  - (iii) Overfull des catalogues ;
  - (iv) contrôle exécutable de la condition de remesure (iii) de #542 (facultative) ;
  - (v) prédicat d'usage `"tarification"`.
- **ADR 0009, point 9.5.** La nature « valeur » des transitions est étendue aux valeurs logiques, et l'extension antérieure de la nature `type` (#177) est rattrapée. C'est l'élargissement d'une liste dite fermée, signalé dans l'annotation du 14/12/2026. Le mainteneur peut demander à le trancher.
- **Toujours ouverts, sans changement** :
  - #545 (G et Q2) et #546 (CK), sur `claude/comparaison-suites` ;
  - #547 (S) et #549 (portée de la règle A2), hors plan ;
  - l'option de repli de M950 est sans objet, toutes les issues étant faites.

## 4. Renvois

- **PR #548**, commentaires de la session :
  - 7691290448 : étape (3), #541 ;
  - 7701652620 : bilan de la session et du journal.
- **Commits de la session** (les messages portent les tableaux avant / après, les visas et les surfaces d'impact) :
  - (3) #541 : `8ea868c` ;
  - (4) #540 : `e217e1a`, `b60dbb7` ;
  - (5) #542 : `cd56357` ;
  - (R) : `2ca56f6` ;
  - (6) : `bff7fa0`, `54d43ca`, `fb97afd`, `1759aa9`, `a639e3b`, `1f70c0d`, `e7c53ce` ;
  - (7) : `58675e1`, `e177051`, `fee425c` ;
  - (8) : `fbc7e9e`.
- **Exécution de régénération** : 49275196585, sur `cd56357`, plateforme conforme.
- **Feuille de route** : § 1 (ligne de B60) et § 1.63 (avancement, escalades, tableau d'impact) ; prochain numéro libre : M967.
- **ADR annotés le 14/12/2026** : 0009, 0020 et 0024. `CONTEXT.md` : entrées « Table avant marge, table après marge » et « Classe de tolérance ».

## 5. Skills, agents et workflows suggérés

- **Sortie du brouillon** : la session seule, avec les scripts de la rubrique 1. Aucun agent n'est nécessaire.
- **Après la fusion** :
  - `architect` (fiche de base) fait le point d'étape et le plan de la branche suivante, avec les issues (i) à (v) si le mainteneur les crée ;
  - (i) et (ii) sont à regrouper avec la prochaine régénération de R25 et R26 ;
  - (v) peut passer en correctif rapide.
- **Fable** : 0/3 consommé pour B60.
