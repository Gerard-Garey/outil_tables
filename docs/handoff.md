# Handoff — claude/marge-suites (14/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a162eb9` (parent de ce commit ; consignation de M967 et M968, documentation seule au-dessus de `fbc7e9e`) ; PR brouillon #548. Ce handoff remplace celui de `4a5bbd4`.
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`, session, sur `fbc7e9e` ; `a162eb9` ne change que `docs/`, concordance `--strict` remesurée à 794 / 0 par `architect`) : unitaires 7249 / 0 / 0 ; reproductibilité 952 / 0 / 0 attendu ; concordance `--strict` 794 / 0 / 0 ; codes de sortie 0. La liste d'attente de concordance est vide, comme `TRANSITIONS_EN_COURS`.
>
> **CI** :
> - `fbc7e9e` : sept contrôles en `success` (*vérifié*, `gh api …/commits/fbc7e9e/check-runs`) ;
> - `fee425c` : « Tests » en `failure`, seulement parce que trois jobs ont été annulés (`cancelled`) à la poussée suivante ; son arbre est contenu dans `fbc7e9e`, qui est vert.
>
> La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Les étapes (0) à (8) du plan de B60 sont faites (§ 1.63 de `docs/feuille-de-route.md`), et le mainteneur a demandé la sortie du brouillon une fois la CI verte (14/12/2026). La session qui écrit ce handoff enchaîne : `controle_handoff.sh` et `controle_bilan_journal.sh 548` au statut 0, cases de la PR cochées, CI verte sur ce commit, puis `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/548/ccr/ready_for_review`. Si elle n'a pas pu le faire, la session suivante reprend ces étapes (`docs/agents/handoff.md`, « Sortir du brouillon »). Le corps de la PR porte déjà un `Closes #N` par ligne pour #540 à #544.

Après la fusion : vérifier que #540, #541, #542, #543 et #544 sont fermées ; point d'étape d'`architect`.

Tout commit postérieur à ce handoff le périme : il faut alors le réécrire en dernier commit.

## 2. En cours, et pourquoi

Rien de non commité. Voici les points qui ne sont écrits nulle part ailleurs, ou seulement en partie.

- **Écarts sous tolérance sur l'hôte.** R4, R5, R12 et R26 montrent des écarts de l'ordre de 1e-16 à 1e-15, avec un verdict OK. Ils viennent du LAPACK 3.12.0 du conteneur, différent de la plateforme de référence (3.10.0). Ce n'est pas un défaut.
- **Décompte de reproductibilité.** Il vaut 951 sous `LC_ALL=C` contre 952 en UTF-8 : le test T1 est sauté hors UTF-8, par conception.
- **Scratchpad partagé.** Un essai de mutation d'un agent a croisé la copie d'un autre agent. Depuis, chaque agent reçoit un dossier unique (`mktemp -d …`) ; à garder comme consigne dans les briefs.
- **Pistes écartées en (7), avec leur motif.**
  - Les deux statuts manquants sous la marge (/code-review) ne sont pas corrigés dans B60 : ils changeraient des chaînes de R25 et R26, donc une nouvelle régénération. Ils sont renvoyés à #550.
  - Les décomptes NA de `apres_marge_*` ne sont pas traités : ils sont inatteignables par `construire_table()` (invariant (v) de `controler_table_finale()`, mesuré par `audit`).
  - L'Overfull de plus dans le PDF (107 → 108) est accepté : un nom de 37 caractères ne se coupe pas dans `\catalogue{}{}`. Voir #552.
- **Garde #541** de `tests/test_reproductibilite.R`. Elle est gardée et recâblée sur `REFERENCES_LUES`, contrairement au précédent #523 (`408f725`, retrait pur). La raison : la référence ne porte pas le rapport figé, donc la mention `zone_fermee_best_estimate` n'est contrôlée sur R25 et R27 que par elle.

## 3. En attente du mainteneur

- **Fusion** de la PR #548, une fois sortie du brouillon (commit de fusion).
- **Décidé le 14/12/2026** (consigné en `a162eb9`) : M967, élargissements de la liste fermée du point 9.5 de l'ADR 0009 maintenus ; M968, création des cinq issues de fin de B60, faite par la session : #550 (statuts E2.20 sous la marge), #551 (titre de la section `etape_coherence_regularite`), #552 (Overfull des catalogues), #553 (contrôle de la condition de remesure (iii) de #542), #554 (prédicat d'usage `"tarification"`). Prochain numéro libre : M969.
- **Toujours ouverts, sans changement** :
  - #545 (G et Q2) et #546 (CK), sur `claude/comparaison-suites` ;
  - #547 (S) et #549 (portée de la règle A2), hors plan ;
  - l'option de repli de M950 est sans objet, toutes les issues étant faites.

## 4. Renvois

- **PR #548**, commentaires de la session :
  - 7691290448 : étape (3), #541 ;
  - 7701652620 : bilan de la session et du journal.
- **Issues créées** : #550 à #554 (M968).
- **Commits de la session** (les messages portent les tableaux avant / après, les visas et les surfaces d'impact) :
  - (3) #541 : `8ea868c` ;
  - (4) #540 : `e217e1a`, `b60dbb7` ;
  - (5) #542 : `cd56357` ;
  - (R) : `2ca56f6` ;
  - (6) : `bff7fa0`, `54d43ca`, `fb97afd`, `1759aa9`, `a639e3b`, `1f70c0d`, `e7c53ce` ;
  - (7) : `58675e1`, `e177051`, `fee425c` ;
  - (8) : `fbc7e9e` ; décisions M967 et M968 : `a162eb9`.
- **Exécution de régénération** : 49275196585, sur `cd56357`, plateforme conforme.
- **Feuille de route** : § 1 (ligne de B60) et § 1.63 (avancement, escalades, tableau d'impact) ; prochain numéro libre : M967.
- **ADR annotés le 14/12/2026** : 0009, 0020 et 0024. `CONTEXT.md` : entrées « Table avant marge, table après marge » et « Classe de tolérance ».

## 5. Skills, agents et workflows suggérés

- **Sortie du brouillon** : la session seule, avec les scripts de la rubrique 1. Aucun agent n'est nécessaire.
- **Après la fusion** :
  - `architect` (fiche de base) fait le point d'étape et le plan de la branche suivante, avec #550 à #554 ;
  - #550 et #551 sont à regrouper avec la prochaine régénération de R25 et R26 ;
  - #554 peut passer en correctif rapide.
- **Fable** : 0/3 consommé pour B60.
