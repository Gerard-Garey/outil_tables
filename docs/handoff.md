# Handoff — claude/positionnement-brass-glm (18/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `0f25760` (dernier commit avant celui-ci).
>
> **Batteries.** Le code de `R/` n'a pas changé depuis `84a5889`, qui ne touche que des commentaires (AST identique, mesuré par `audit`).
> - Sur une copie de `118c906` (`audit`) : reproductibilité 999 tests, 0 échec, 29 verdicts OK, R28 572/572 et R29 590/590 au bit ; concordance `--strict` 828 tests, 0 échec.
> - Sur `d026f31` (`audit` et `coder-approfondi`) : unitaires 7567 tests, 0 échec.
> - Les commits suivants ne touchent que `docs/`, `CONTEXT.md` et des commentaires.
>
> **CI.** Sur `7774c91` (exécution 50269865294) : tous les jobs `success`. Sur `0f25760` au relevé de 12:15 UTC : « Documentation », « Contrôles du dépôt » et « Absence de Java » `success`, batteries et « Locales et écritures » `in_progress`. Sur `118c906`, les batteries ont été annulées par la poussée suivante. La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B65 est **terminée**. La PR #587 sort du brouillon une fois que le présent commit est poussé, que les contrôles de sortie passent (`controle_handoff.sh`, `controle_bilan_journal.sh`, `controle_escalades.sh`) et que la CI est verte. Il reste ensuite la fusion par le mainteneur (commit de fusion).

Après la fusion :
- vérifier que #588 et #589 sont fermées ;
- point d'étape d'`architect` (feuille de route, § 1.68, « Reste, étape (7) »).

## 2. En cours, et pourquoi

Rien de non commité. Ce que les commits ne disent pas :

- **Règle d'arrêt R2a** (`ad3da42`).
  - Origine : la revue finale (`/code-review`) a remonté un constat, mesuré comme **majeur** par `audit` : après un pas raccourci, le socle déclarait la convergence sans contrôler le décrément, ce qui produisait des tables loin de l'optimum, sans signal.
  - La correction (1) d'`audit` (`j == 0L` seul) a été écartée : elle refusait à tort 45 grandes bases sur 200 qui étaient à l'optimum (mesure d'`actuary-approfondi`, *rapportée*, non versée).
  - R2b (décrément au point rendu) a été déconseillée : aucun gain sur le pire cas.
- **Mesures hors dépôt, perdues avec le conteneur** : fuzz d'`audit` (3 000 jeux pathologiques, 1 500 réalistes) et grandes bases d'`actuary-approfondi`. Leurs résultats sont dans le corps de la PR et dans les messages de `ad3da42` et `d026f31`.
- **Constat (B) de `/code-review`** (`chol2inv(chol(info))` sans garde) : jamais atteint par le moteur, seulement par le socle appelé directement. Versé à l'issue (i).
- **Contre-vérification MortalityLaws** : non exécutée (R ≥ 4.5.0 requis). Recommandation de métrique à l'issue (iii).

## 3. En attente du mainteneur

- **Fusion** de la PR #587, une fois sortie du brouillon.
- **Issues proposées, non créées** : (i) suites des réserves du positionnement, (ii) méthode 1 et lecture de E, (iii) MortalityLaws. Corps complets en commentaire de la PR : https://github.com/Gerard-Garey/outil_tables/pull/587#issuecomment-7839958499. Le commentaire de fin sur #5 y est aussi, à déposer une fois (iii) créée.
- **Rattachement de #594** à `claude/constantes-utf8`, proposé par `architect-approfondi`.
- **Pour information**, le mainteneur peut rouvrir :
  - R2a (feuille de route, § 4, note du 18/12/2026) ;
  - la lecture E = E^c de la note II1291-12 (deux lectures documentées). Le versement de la note II1291-11 v1.4 pourrait la trancher.

## 4. Renvois

- **PR** : #587. **Issues** : #588, #589 (`Closes`) ; #594, #595 créées le 18/12/2026 (M1078) ; #591 à #593 (M1072) ; #5 (commentaire de fin à venir).
- **Décisions** : M1068 à M1078, et note du 18/12/2026 au § 4 de `docs/feuille-de-route.md` ; § 1.68 (consignation de fin) ; ADR 0009 et 0015 annotés (`0f25760`).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | Références R28 et R29 (visa P6, M1076) | `505f56a` |
  | Documentation de #588 | `0ef60dd`, `ced2f87` |
  | Documentation de #589 | `ac91d37`, `88375a7` |
  | Réserves de la validation et des citations | `7774c91` |
  | Correction R2a | `ad3da42`, `d026f31` |
  | Documentation de R2a | `a7e15e0` |
  | Libellés m1 et m2 | `84a5889`, `118c906` |
  | Consignation de fin | `0f25760` |

- **Constats consignés** : commentaire 7835583735 de #589 (H0 à R = 9 999).
- **Handoff précédent** : `34fd36a`.

## 5. Skills, agents et workflows suggérés

- **Point d'étape après la fusion** : `architect` (fiche de base, ou `-approfondi` si un plan de branche est à fixer). La prochaine branche du rang suivant est à choisir. Le module `positionnement` a trois suites en attente : (i), #592, #593.
- **Fable** : 0/3 pour B65.
