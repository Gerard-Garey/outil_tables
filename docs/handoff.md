# Handoff — claude/comparaison-tables (11/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `bbbabc6` (parent de ce commit), égale à `origin/claude/comparaison-tables` ; PR #528, encore en brouillon à la rédaction.
>
> **CI** sur `bbbabc6` : les sept contrôles sont `success` (*vérifié*, `gh api …/commits/bbbabc6/check-runs`), dont « Batteries (R 4.3.3, C.UTF-8) », « Batteries (R 4.3.3, locale C) », « Locales et écritures », « Absence de Java » et l'agrégateur « Tests (R 4.3.3) ». Après la poussée de ce handoff, c'est la CI du commit du handoff qui fait foi.
>
> **Batteries**, mesurées dans cette session sur le dernier état du code, sous `LC_ALL=C.UTF-8` :
> - unitaire : 6948 tests, 0 échec (`88587f6`, coder-approfondi) ;
> - reproductibilité : 852 tests, 0 échec, 0 attendu (`68b56b2`, session principale ; remesurée par `audit` sur une copie) ;
> - concordance `--strict` : 758 tests, 0 échec, 0 attendu (`68b56b2`, audit ; `tests/concordance_attente.csv` réduit à son en-tête).
>
> Depuis `68b56b2`, les seuls commits sont de domaine `docs:` (`0124d15`, `bbbabc6`).

## 1. Suite prévue

B58 est terminée : (0) à (8), références et revue finale (règle 10), avec toutes ses corrections revues sur leur diff. Restent, dans l'ordre (`docs/agents/handoff.md`, « Sortir du brouillon ») :

1. `bash .claude/outils/controle_handoff.sh origin/claude/comparaison-tables` au statut 0, puis `bash .claude/outils/controle_bilan_journal.sh 528` au statut 0. Le bilan est dans le commentaire 7621881969 de la PR (`bilan_journal.sh --depuis 2026-12-10`).
2. Cocher les cases « Contrôles » de la PR, avec les sorties des deux scripts.
3. CI verte sur le commit du handoff, puis sortie du brouillon : `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/528/ccr/ready_for_review`.
4. Fusion par le mainteneur (commit de fusion). Ensuite, vérifier que #434, #514, #523 et #524 sont fermées, puis faire le point d'étape d'`architect` (M688).

Ces étapes sont faites par la session qui rédige ce handoff, dans la foulée, si elle le peut. Tout commit postérieur périme ce handoff.

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne figurent nulle part ailleurs :

- **Revue finale (règle 10)** :
  - `audit`, effort `high`, a conclu « non conforme » sur F1. F1 est corrigé par la voie (a) (`977a21a`). La voie (b), qui refusait une clé de table répétée, est écartée parce qu'elle contredit M885.
  - `/code-review` (effort medium) a écarté par mesure deux candidats :
    - non-monotonie des décalages : le catalogue est seulement embarqué, et x + d(x) est strictement croissant sur TH 00-02 ;
    - `rang_ext` sans garde NA : le cas est inatteignable.
  - `regulatory-approfondi` n'a pas fait de passage distinct sur le code de F1 : aucun texte cité n'y est ajouté. Son contrôle de fin de branche (mentions et documentation) date d'avant F1.
- **En-têtes de R23 et R24 régénérées** : le runner a changé (Intel Xeon 8573C, `avx512f` oui). R1 à R22 gardent AMD EPYC 7763. Même image, même BLAS de référence, valeurs identiques au bit près. Le changement est consigné au corps de la PR (constat m1 d'audit sur `68b56b2`).
- **Observation non instruite** : `docwriter` a vu échouer sous `LC_ALL=C`, avec un script de mesure à lui, la construction de R23 (refus des décalages, nom accentué). `locale_c.R`, qui reconstruit R23 sous C, est vert, et la CI aussi. Cause probable : l'encodage du littéral dans ce script, à vérifier (*supposé*).
- **Facultatifs non faits** :
  - précision d'`actuary` vers la ligne 28706 de `docs/latex/doc_outil_tables.tex` : colonnes d'extremum NA à un âge où aucune table n'a de valeur ;
  - énumération des transitions closes du § non-régression, arrêtée à la onzième régénération (signalée par `docwriter`).

## 3. En attente du mainteneur

- **Fusion de la PR #528**, après sa sortie du brouillon.
- **Issues proposées, non créées** (corps au § 3 de `docs/feuille-de-route.md`, bloc « Fin de branche de B58 », et blocs précédents) :
  - E1 : versement de l'extrait JORF de la loi n° 2023-973, art. 35, et de la version antérieure de L111-7 ; compléter les « Limites » de `docs/sources/README.md` (réserve R1 de `regulatory`) ;
  - E2 : contrôle par script des littéraux de `R/` hors ASCII. Elle fusionne la proposition d'`audit` sur les neuf messages de `R/donnees.R` et l'incident de `977a21a`. Sa portée est à trancher au regard de M229 ;
  - E3 (facultative) : croissance stricte de x + d(x) pour les décalages embarqués ;
  - L1, L2 (point d'étape après B57) ;
  - documentaire (`docwriter`) : énumération des transitions closes à compléter.
- **Facultatif** (non recommandé par `regulatory` ni par `actuary`) : refuser TD/TV 88-90 sous la nature rente viagère.

## 4. Renvois

- **PR #528** : corps (avancement, résultats modifiés, escalades) ; commentaire 7621881969 (bilan du journal).
- **Commits de cette session** (après `02b1818`, handoff précédent) :
  - documentation : `d052bb8`, `f2a29cf`, `b182cc6`, `f6a35c3`, puis `1bb5595`, `3aad4f6`, `0124d15` ;
  - code : `eaa7a24`, `99d8f65`, `c13fae3`, `977a21a`, `88587f6` ;
  - références : `68b56b2` (exécution 48789919161) ;
  - consignation : `bbbabc6`.
- **Feuille de route** : § 1.61 (état de fin) ; § 4 : M901, M902 ; prochain numéro libre **M903**.
- **ADR** : 0023 (annotation du 11/12/2026) ; 0009 (annotation du 11/12/2026) ; `CONTEXT.md` (« Conjonction », « Rejeu »).
- **Issues** : périmètre #434, #514, #523, #524 (`Closes`, une par ligne) ; #529 (fermeture déclarée des tables de comparaison) reste ouverte.

## 5. Skills, agents et workflows suggérés

- Après la fusion : `architect-approfondi` pour le point d'étape et le plan de B59 (M688), avec le rattachement de E1 à E3, L1 et L2.
- Fable : 1/3 consommé pour B58 ; aucune consultation dans cette session.
