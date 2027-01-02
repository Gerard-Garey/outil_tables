# Handoff — claude/suivi-experience-suites (02/01/2027, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e8dad561`. Dernière CI complète et verte : `3066276d`, sept contrôles (*vérifié*), 9 003 tests unitaires, 1 212 de reproductibilité, 1 022 de concordance, 0 échec, 0 échec attendu, 39 références identiques au bit près. Depuis, aucun fichier de `R/` n'a changé : un cas de test (`80d0f892`), un script de mesure hors CI (`5a88f449`), le reste en documentation. Sur `e8dad561`, seule la concordance `--strict` est relancée (1 022, 0 échec) ; batterie unitaire entière lancée par le codeur sur l'arbre de `df6db049` (9 031 tests, 0 échec, *vérifié* au journal) ; reproductibilité non relancée. La CI du présent commit fait foi.

## 1. Suite prévue

1. **Fusion de la PR #669** par le mainteneur (commit de fusion), une fois verte la CI relancée par la sortie du brouillon.
2. Vérifier que #667, #650, #663, #664 et #459 sont fermées.
3. **Point d'étape après B79** (`architect-approfondi`), premier commit de la branche suivante. Branche déjà décidée : une branche courte, #666, #640 et #668 (M1326).

## 2. En cours, et pourquoi

Rien d'engagé, arbre propre. À savoir pour la suite :

- **Chaque passage de la batterie de reproductibilité** tire désormais la graine 22 960 000 (R39).
- **Écart sans effet, consigné à l'ADR 0019, annotation du 02/01/2027, (f)** : `controler_table_suivie()` écrit elle-même le refus `table_annee_non_admise` au lieu de passer par `refuser_table_avec_axe()`. Inatteignable tant que les axes ne sont que deux ; à reprendre avec le premier ajout d'axe.
- **Modes de `tests/mesures/regle_absolue_permutation.R`** : hors CI, donc un décompte de clés périmé n'y est vu que si on les lance. À vérifier à chaque ajout de clé dans `TOLERANCES`.
- **Décompte unitaire** : 9 031 tests sur la machine de session, 9 003 sur la CI. Écart antérieur à ces commits (9 028 contre 9 003), non expliqué ici.

## 3. En attente du mainteneur

- **Fusion de la PR #669.**
- **Au point d'étape** :
  1. découpage des huit issues à placer : #666, #640, #668 (branche courte), #670, #671, #672, #673 et #674 ; c'est plus que le plafond de cinq ;
  2. ajout de R39 au périmètre de #668 (**proposé**) ;
  3. pratique **proposée** : un patch mis en attente passe la batterie unitaire entière avant d'être dit « prêt ». Motif : l'échec T11 de `93c0cef6`, vu par la CI et non par l'audit.
- Prochain numéro de décision libre : M1352.

## 4. Renvois

- **PR #669** : avancement, résultats, escalades, bilan du journal. Fable : 0/3.
- **Feuille de route** : § 1.82 (état des critères un par un), § 3 (issues), § 4 (M1346 à M1351).
- **ADR** : 0029, (ao) à (au) ; 0009, deux annotations du 02/01/2027 ; 0012 et 0019, annotations du même jour.
- **R39** : `9176758f`, `f1e329c3` ; exécutions 53279035915 et 53279043817.
- **Issues créées** : #672 (exposition non comparée sans avertissement ; changera R37 et R39 sur visa ; avant la livraison de la v1, selon `actuary`), #673, #674.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan de la branche suivante : `architect-approfondi`.
- #672 : annotation de l'ADR 0029, point 7.5, avant le code ; circuit 1.
- #673 et #674 : textes seuls ; recenser d'abord les références qui les portent.
