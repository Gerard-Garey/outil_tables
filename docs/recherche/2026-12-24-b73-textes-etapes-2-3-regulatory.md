# Phrase ajoutée à `table_ponderee` : avis bref de `regulatory`

> *Agent `regulatory-approfondi` (IA), 24 décembre 2026, pour #632. Aucune écriture dans le dépôt.*

**Aucun texte n'interdit cette phrase, et elle ne contredit pas `table_ponderee_certification`. Je demande une précision d'un mot : « test statistique ».**

**Raison.** Les Lignes directrices de 2006 emploient « test » dans un sens large, qui comprend le ratio O/A.
- Chap. 4, I, p. 36/40 : « les tests présentés dans cette partie ».
- Chap. 4, III.2, p. 38/40, sous le titre « Vérification de la fidélité à la mortalité observée » : le certificateur peut demander « que d'autres tests soient effectués », en plus des critères cités.
- Chap. 4, III.2.b, p. 39/40 : le ratio O/A est l'un de ces critères, « une vérification simple et assez pragmatique de la fidélité de la table construite », y compris « en montants ».

Avec #633, l'étape `validation` restituera ce ratio en montants. Pour un certificateur qui lit ces Lignes directrices, « aucun test de fidélité aux observations n'est calculé » deviendrait alors inexact, et le rapport paraîtrait se contredire. Avant #633, la phrase est juste.

**Texte corrigé** (`table_ponderee_4`, `R/rapport.R`, vers l. 2394) :

> Sous cette pondération, aucun test statistique de fidélité aux observations n'est calculé.

Le reste de la mention est inchangé. La phrase est vraie avant et après #633, puisque la spécification laisse tous les tests non calculés.

**Même mot à ajouter dans `fermeture_ponderee`** (§ 4 du même avis d'`actuary`), pour la même raison : « aucun test statistique de fidélité aux observations n'est calculé, ni dans la zone fermée ni en deçà ».

**À côté de la mention de certification : cohérent.** La phrase constate une limite et ne juge pas la table. L'appréciation reste au certificateur, conformément à Q-R1 (neutralité).

## Retour

- **Statut** : `complet`.
- **Résultat** : conforme avec « test statistique », aux deux endroits.
- **Preuves** : passages des Lignes directrices vérifiés sur la source (couche texte, SHA-256 `70ba7463…`) ; comportement après #633 d'après la spécification d'`actuary` (§ 2), non exécuté.
- **Informations manquantes** : aucune.
- **Décisions non résolues** : aucune ; pas de question au mainteneur.
- **Critères déclenchés** : aucun. Précision de vocabulaire, sans désaccord de fond avec `actuary`.
- **Prochaine action recommandée** : `coder-approfondi` porte le mot aux deux textes ; `actuary` en est informé.
