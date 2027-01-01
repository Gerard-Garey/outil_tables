# Handoff — claude/suivi-experience-suites (01/01/2027, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `7bdd6bd`. Batteries sur cette tête, machine de session, R 4.3.3, session hors UTF-8 : unitaires, 8 999 tests ; reproductibilité, 1 222, 19 échecs attendus (#667) ; concordance `--strict`, 1 017, 3 échecs attendus (#667) ; 0 échec partout. En `C.UTF-8`, sur les mêmes `R/` et `tests/` : mêmes totaux, sauf 1 223 en reproductibilité (*rapporté*, `audit` ; un test est sauté hors UTF-8). CI de `7bdd6bd` : trois contrôles verts, trois en cours, que la poussée du présent commit annule ; la CI du présent commit fait foi.

## 1. Suite prévue

Étape (2) de B79 : **#650**, signes, suites et Wilcoxon après ajustement. Plan accepté (M1325) : feuille de route, § 1.82.

1. **Première action** : `coder-approfondi` neuf (circuit 1), sur la colonne (2) du « Découpage » du § 1.82. Il lit la spécification, § 5, 6, 9.4, 9.6, 10, puis les § 16 et 17, qui remplacent les textes qu'ils nomment ; ADR 0015, annotation du 01/01/2027, (d) ; ADR 0017 et 0009, annotations du même jour.
2. Puis `audit`, avis d'`actuary-approfondi`, tableau avant / après des treize références sous une relation ajustée, **visa V2**, commit.
3. Ensuite (R), une seule régénération sur la CI pour #667 et #650 ; (S), (D), (3a), (3b), (C), (4) à (6).

Toutes les décisions nécessaires à #650 sont prises (M1334 à M1336) : rien à redemander avant le tableau.

## 2. En cours, et pourquoi

Rien d'engagé, arbre propre. À savoir pour la suite :

- **Jusqu'à (R), dix-neuf échecs sont attendus** dans la batterie de reproductibilité, et trois dans la concordance (`tests/concordance_attente.csv`, à vider à l'étape (4)). C'est voulu : `TRANSITIONS_EN_COURS`, ADR 0009.
- **Piège du commit (2)** : pour les treize plans, les transitions de #667 et de #650 doivent déclarer à l'identique la valeur finale de `valeur`, `etat` et `statut` (ADR 0009, annotation du 01/01/2027, (c)). `transition_667()` est dans `tests/test_reproductibilite.R` ; écrire ses textes accentués échappés, sinon la batterie s'arrête sous la locale C.
- **Cas à comparer à l'arrondi près** : le majeur de #667 venait d'un total d'attendus égal à 10 au dernier bit près. Chercher le même genre de cas dans la loi des suites, et mesurer que la tolérance d'`uniroot()` est sans effet (ADR 0009, (d)).
- **La mention sur #408** (spécification, § 16.5) se pose au commit (2).
- **Message de `6743b24`, « limite de 3 α retirée »** : formule trompeuse. La phrase sur 3 α reste dans la mention `tests_produite` ; seule la réserve propre à l'ancien X² est partie. À lire sur le code avant l'étape (4).
- **Prototype et scripts de mesure** des agents : hors dépôt, perdus avec le conteneur. Le prototype était faux à n = S (spécification, § 16.2) ; les valeurs attendues du codeur sont au § 10 et au § 11.
- **Durées** : chaque batterie longue dépasse neuf minutes quand les trois tournent ensemble ; les lancer en arrière-plan.
- **Simulation (S)** : environ 5 h 25 pour le constat de portefeuilles (spécification, § 8). Adapter d'abord `tests/mesures/constat_suivi_portefeuilles.R` au X² regroupé ; lancer par `setsid nohup`.

## 3. En attente du mainteneur

- **Aucune décision ne bloque #650.** Prochain visa : V2, sur son tableau.
- **Au point (D)** : si #663 sort de la branche, l'ordre des sections du rapport de suivi (M1327) sort-il avec elle ?
- **Au point d'étape après B79** : #670 et #671 dans la branche courte (#666, #640, #668), qui atteindrait cinq issues ; rang de cette branche par rapport à `claude/lissage-suite`.
- **Seuil de 10** : accepté sans source (M1332). Renshaw (1991) et Cochran (1954) restent non lus ; la note II1291-14 v1.4, lue, ne donne aucun seuil.
- Prochain numéro de décision libre : M1344.

## 4. Renvois

- **PR #669**, brouillon : avancement, résultats, escalades, bilan du journal. Fable : 0/3.
- **Feuille de route** : § 1.82 ; § 4, M1322 à M1343.
- **Spécification** : `docs/recherche/2027-01-01-tests-attendus-faibles-specification-actuary.md` (graines à son § 8).
- **ADR** : 0009, 0015, 0017 et 0029, annotations du 01/01/2027, acceptées (M1342).
- **Commits** : point d'étape `fca2f95` ; plan accepté `f7c30be` ; E2.18, #664 `858b2c0` ; spécification `11c2e58` ; étape P et ADR `dcc366d`, `0f5accc` ; #667 `6743b24` ; consignation `7bdd6bd`.
- **#664** : texte versé (M1329, M1330) ; ses suites dans la documentation sont listées au § 1.82, (0″).
- **Issues** : #670 et #671 créées ; #650, #459, #667 et #671 commentées ; #663 complétée.

## 5. Skills, agents et workflows suggérés

- #650 : `coder-approfondi`, puis `audit` et `actuary-approfondi`, en circuit 1.
- Partir d'agents neufs : `coder-approfondi` a dépassé 550 000 tokens de contexte, `actuary-approfondi` 480 000.
- L'audit indépendant a trouvé ce que ni la spécification ni le codeur n'avaient vu : lui demander de nouveau une réécriture indépendante et des mutations.
- Consignations en cours de branche : `architect`.
