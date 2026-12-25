# Handoff — claude/ponderation-positionnement (25/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a2a24e1`. Batteries sur la CI à `83bc806`, locale C.UTF-8 : unitaires 8160 tests, reproductibilité 1086, concordance `--strict` 900, 0 échec et 0 échec attendu partout ; CI entièrement verte à ce commit. Les commits suivants ne touchent que la documentation (concordance rejouée sur `d281c82` : 900, 0 échec). La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B73 est terminée : PR #636, à fusionner par le mainteneur (commit de fusion). Après la fusion :

1. vérifier que #623, #628, #632 et #633 sont fermées ;
2. point d'étape d'`architect`, premier commit de la branche suivante, `claude/refus-donnees-suites` (M1206 : #630 en tête, requise en v1) ; y rattacher #637 et #638, sans branche.

## 2. En cours, et pourquoi

Rien d'engagé. À savoir :

- **Locale** : la batterie de reproductibilité compte 1084 tests en locale C et 1086 en C.UTF-8 (bloc T1 sauté hors UTF-8). Le conteneur démarre en locale C : lancer les batteries avec `LC_ALL=C.UTF-8`.
- **Unitaires** : 8187 tests en session (avant `83bc806`), 8160 sur la CI (après). L'écart existait déjà à `a8e0cdc` (8159 sur la CI) ; sa cause n'a pas été cherchée.
- **TeX** n'est pas installé dans un conteneur neuf : paquets de `docs/latex/CONVENTIONS.md`, § 6.
- **R33** : rejeu identique au bit près sur un seul autre poste ; conditions de réexamen de `regularite_r` à l'ADR 0009, annotation du 25/12/2026, (c).

## 3. En attente du mainteneur

- **Fusion** de la PR #636.
- **Pièces à fournir si possible** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou ; notice ACPR du 01/12/2023.
- Prochain numéro de décision libre : M1215.

## 4. Renvois

- **PR #636** : résultats, consultations, bilans du journal, contrôles.
- **Plan et consignation de fin** : `docs/feuille-de-route.md`, § 1.76.
- **R33** : `db5f818`, exécution 51787662344, visa M1213 ; ADR 0009, annotations du 25/12/2026.
- **Documentation** : `5c81d9d`, `3164512`, `936c3f1`, exigences `cdab1d4` ; corrections `c45442c` et `d281c82` ; validations : `docs/recherche/2026-12-25-fin-b73-validation-documentation.md`.
- **Revue finale** : test de la garde de sortie, `83bc806`.
- **Issues créées** : #637, #638 (M1214).
- **Handoff précédent** : `a8e0cdc`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` : point d'étape après B73 et plan de `claude/refus-donnees-suites`.
- `docwriter` : contexte final élevé (582 000 tokens au plus) ; garder une consultation neuve par issue.
