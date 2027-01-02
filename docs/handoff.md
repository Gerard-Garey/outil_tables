# Handoff — claude/suivi-experience-suites (02/01/2027, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `6e0d46ee`. Batteries longues non relancées sur cette tête, qui ne change que `docs/` et `CONTEXT.md` depuis `eeea91c7` (*vérifié*, `git diff --stat`). Sur `eeea91c7`, les sept contrôles de la CI sont verts ; unitaires, 9 028 tests (`audit`) ; reproductibilité, 1 204, aucun échec attendu (codeur, *rapporté*) ; concordance `--strict`, relancée sur cette tête, 1 093, 22 échecs attendus ; 0 échec partout. La CI du présent commit fait foi.

## 1. Suite prévue

Le mainteneur a fixé l'arrêt avant R39. Dans l'ordre :

1. **Première action** : lui poser les quatre décisions de la rubrique 3 ; la première bloque R39.
2. Selon ses réponses, appliquer les patchs A et B (`docs/recherche/2027-01-02-suivi-generation-patchs-en-attente.md`), batteries, commits ; `architect` annote les ADR 0029 et 0012.
3. **(C)** : R39. Commiter le patch C, faire relire son exécution par `audit`, deux productions sur la CI, **visa du mainteneur**.
4. (4) documentation, (5) revue finale, (6) consignation et handoff : feuille de route, § 1.82.

## 2. En cours, et pourquoi

Rien d'engagé, arbre propre. Faits dans cette session : #650 (V2), (R), (S), (3a) et (3b). À savoir pour la suite :

- **Patch C** : dès qu'il est commité, chaque passage de la batterie de reproductibilité, CI comprise, tire la graine 22 960 000. Ne le commiter que pour créer R39. Ni le codeur, ni `audit` ne l'ont tirée.
- **Après les patchs A et B**, refaire la comparaison sur portefeuilles d'essai que demande la lecture de (S), si le calcul de `R/validation.R` change.
- **Étape (4), chiffres simulés** : lignes LaTeX prêtes et passages à retirer dans `docs/recherche/2027-01-02-tests-attendus-faibles-constat-avis-actuary.md`, § 3 et 4 ; il signale cinq passages devenus faux que la spécification n'avait pas listés.
- **Étape (4), surface d'impact** : messages de `6743b24f`, `b0de86c5`, `98415fb1` et `eeea91c7` ; vider `tests/concordance_attente.csv` (22 entrées). Encadré « Écart nommé à E2.18 » périmé (visa de `regulatory`, même dossier).
- **Tolérance d'`uniroot()`** (ADR 0009, annotation du 01/01/2027, (d)) : mesurée sans effet par le codeur de #650 (*rapporté*) : valeur par défaut contre 1, 0,1, 0,01 et 1e-14, 600 lois par cas, écart de 3,9e-16 au plus sur les probabilités. Consignée nulle part ailleurs : à porter à l'ADR 0009.
- **Message de `7749fd9c`** : les 19 tests en moins sont les tests « seul écart » des transitions, non les échecs attendus, redevenus des tests ordinaires.
- **Constat C3 de l'audit de (3a)** (la génération oubliée dans la description d'une empreinte) : refus du rejeu corrigé dans `eeea91c7` ; le texte du rapport des tables synthétiques reste (issue proposée, rubrique 3).
- **Graines** : essais hors dépôt autour de 22 930 000 à 22 940 000, 22 950 001, 22 950 002, 22 952 010, 22 952 011, 22 960 001, 22 960 000 dans des copies jetables pour d'autres jeux que celui de R39, 22 970 000 et 22 999 001 à 22 999 701. Prendre ailleurs.
- **Machine de session** : un seul cœur ; une surveillance en arrière-plan s'arrête après deux heures.

## 3. En attente du mainteneur

**Décisions, posées dans la session, sans réponse :**
1. **Rapport sous une table par génération** : retirer les cellules sans exposition ni décès de `suivi/resultat/cellules` et citer la table d'exposition en structure seule (354,7 → 16,0 Mo à 3 millions de têtes, 10 segments, 30 ans). Patch A, audité. Recommandation : oui. À trancher avant R39.
2. **E2.18, note (4)** : y dire que les tables par génération et par sexe sont suivies, et nommer le refus de la table embarquée d'un sexe pour l'autre (comportement actuel du code). Recommandation : oui. Texte de `regulatory` ci-dessous.
3. **Mention du champ légal de la table unique 2024** au rapport de suivi. Patch B, audité. Recommandation : oui.
4. **Annotation du 02/01/2027 de l'ADR 0029**, (ao) à (as) : à accepter.

Texte proposé pour la note (4) :

> (4) **Écarts nommés à « n'importe quelle table »** : une table **pondérée par les montants**, construite par l'outil, est refusée en v1 (`table_ponderee_non_suivie`, M1307), car le ratio, en nombre de décès, pourrait s'écarter de 1 sans que la mortalité ait changé ; d'une table importée, l'outil ne peut pas savoir si elle est pondérée, et le rapport le dit. TF 00-02, refusée telle qu'imprimée au Journal officiel, n'entre que **corrigée**, comme table importée, déclarée non homologuée (E2.26). Les tables **par génération**, dont la table unique 2024, sont suivies, de même que deux tables de même axe données une par sexe (M1290, #663) ; une table par génération est refusée si les observations ne portent pas la date de naissance (recette `agregats`, `generation_sans_date_naissance`), car l'année de naissance n'est jamais déduite de l'âge. Une table **par année calendaire** est refusée (`table_annee_non_admise`). Une table embarquée **établie pour un sexe** n'est pas suivie pour l'autre (`table_modalite_absente`). Appliquer une seule table à tous les assurés, ce que A132-18, septième alinéa, prévoit pour les tarifs établis d'après les tables homologuées quand une table unique est retenue, passe par une table importée, sous la seule modalité « ensemble », déclarée non homologuée (E2.26). Les autres refus sont dans la documentation (section « Suivi d'expérience », encadré « Écart nommé à E2.18 »). Un refus de l'outil ne dispense pas l'entreprise de la comparaison avec les données tirées de l'expérience.

**Ensuite :**
- **Visa de R39**, à sa création.
- **Deux issues proposées, non créées** (feuille de route, § 3) : douze statuts de la validation sous `smr` qui ne citent pas l'état porté quand n = S ; texte de l'empreinte des tables synthétiques, au rapport de construction, qui omet la génération.
- **Au point d'étape après B79** : #670 et #671 dans la branche courte (#666, #640, #668), et rang de cette branche.
- Prochain numéro de décision libre : M1346.

## 4. Renvois

- **PR #669**, brouillon : avancement, résultats, escalades, bilan du journal. Fable : 0/3.
- **Feuille de route** : § 1.82 ; § 4, M1344 (visa V2) et M1345 (#663 reste).
- **#667 et #650** : spécification du 01/01/2027, § 18 et 19 ; relevé et lecture de (S), `docs/recherche/2027-01-02-tests-attendus-faibles-constat-*.md`.
- **#663** : `docs/recherche/2027-01-02-suivi-generation-*.md` (spécification, dont le plan de R39 au § 5 ; visa de `regulatory` ; patchs en attente).
- **Commits** : #650 `b0de86c5` ; (R) `7749fd9c`, exécution 53212671959 ; règle de (S) `4b635884` ; (3a) `98415fb1` ; (3b) `eeea91c7` ; consignation `6e0d46ee`.

## 5. Skills, agents et workflows suggérés

- Patchs A, B et C : la session les applique ; `audit` sur C, qu'il n'a que lu.
- Annotations d'ADR après les décisions : `architect-approfondi`.
- Étape (4) : `docwriter`, une consultation par issue, puis `actuary-approfondi` et `regulatory-approfondi`.
- Étape (5) : `audit` en effort `high`, puis `/code-review`.
- Partir d'agents neufs : ceux de cette session ont atteint 200 000 à 500 000 tokens de contexte.
