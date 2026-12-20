# Handoff — claude/solveurs-suites (20/12/2026, fin de branche, après correction de la CI)

> *Rédigé par la session principale (IA).* État mesuré : tête `28350d0` (dernier commit avant celui-ci). Ce handoff remplace celui de `c229b7a`, périmé par `28350d0`.
>
> **Batteries** (R 4.3.3, hôte de la session, hors plateforme de référence) :
> - sur une copie de `1e22d5c`, `LC_ALL=C.UTF-8` : unitaires 7635 tests, 0 échec ; reproductibilité 999 tests, 0 échec, 0 échec attendu ; concordance `--strict` 847 tests, 0 échec ;
> - après `28350d0` (mesures de `coder` et d'`audit` sur copie) : unitaires 7635 tests, 0 échec, sous `env -u LANG LC_ALL=C` (commande du job « locale C ») comme sous `LC_ALL=C.UTF-8` ; concordance `--strict` 847 tests, 0 échec sous les deux locales. Les commits entre `1e22d5c` et `28350d0` ne touchent que la documentation de pilotage (`9f4a8a6`, `a4d2f6c`), le handoff et ce test : reproductibilité non relancée.
>
> **CI** : **rouge** sur `c229b7a` (exécution 50686216671) : job « Batteries (R 4.3.3, locale C) », 7607 tests, 2 échecs (témoins 0xE9 et 0xC3 de `3f05b01`), agrégateur en `failure` ; les cinq autres jobs en `success`, références à 0 écart. Corrigé par `28350d0` ; la CI qui fait foi est celle du commit de ce handoff, non relevée à l'écriture.

## 1. Suite prévue

B68 est terminée (§ 1.71 de `docs/feuille-de-route.md`, consignation de fin `9f4a8a6`). Restent :

1. CI verte sur le commit de ce handoff (quatre jobs de `.github/workflows/ci.yml` ; vérifier en particulier « Batteries (R 4.3.3, locale C) », rouge sur le handoff précédent), puis `bash .claude/outils/controle_handoff.sh origin/claude/solveurs-suites` au statut 0, cases « Handoff à jour » de la PR #611 cochées, sortie du brouillon par `gh api -X POST repos/Gerard-Garey/outil_tables/pulls/611/ccr/ready_for_review`. La session en cours s'en charge ; si elle s'interrompt avant, une session suivante reprend ici.
2. Fusion par le mainteneur (commit de fusion), puis vérifier que #607, #610, #608 et #609 sont fermées.
3. Après la fusion : point d'étape d'`architect` (M688), qui soumet au mainteneur les cinq issues proposées du § 3 (« Fin de B68, en attente »).

## 2. En cours, et pourquoi

Rien de non commité.

**Ce que les commits ne disent pas.**
- **CI rouge du premier handoff (`c229b7a`)** : les deux témoins non UTF-8 de #609 (`3f05b01`) construisaient leur ligne par `paste0()` d'une chaîne marquée UTF-8 et d'un octet brut ; quand toute la batterie tourne sous la locale C, R traduit l'octet en « <e9> », texte valide, et le témoin ne teste plus rien. La session, `coder` et les audits n'avaient lancé les batteries que sous `C.UTF-8`. Leçon : un test qui dépend de la locale se mesure sous les deux locales de la CI (`env -u LANG LC_ALL=C` et `LC_ALL=C.UTF-8`). L'échec existait depuis `3f05b01`, masqué par les annulations de CI des poussées suivantes.
- La correction de #610 (M1136) est venue de la validation de la documentation : `actuary-approfondi` a retiré l'avis (β) qu'il avait donné plus tôt dans la branche, et `regulatory` l'a rejoint indépendamment. Le texte accepté sous M1134 a été amendé sur ce seul fragment.
- **Couverture du contrôle 7 pour `positionnement_ecart_note`** : M1138 a été appliquée par un marqueur sur une seconde citation du passage, dans la mention historique, parce que la forme `(fragment)` lit seulement du premier « au premier » qui suivent. Ce marqueur protège la valeur du moteur ; la ligne de la citation principale (`doc_outil_tables.tex`, vers 38258) reste hors contrôle, ce que signale un commentaire `%`. L'égalité de la citation entière (1142 points de code) n'a été établie que par des mesures ponctuelles (`docwriter`, `actuary`). Une forme de marqueur lisant la citation entière est l'issue proposée (iv).
- `coder-approfondi` a été appelé d'office pour la reprise de #610 (circuit 2, correction de conformité) ; la reprise de C3 a été confiée à `coder`.
- Les retouches `1e22d5c` ont été écrites par la session sur le texte même des vérificateurs, puis revues sur leur diff par `actuary`.
- La suppression de la branche assignée `claude/focused-carson-p5b0mw` (locale et distante) a été refusée par le mode d'autorisation de la session : elle existe encore sur `origin`, à supprimer par le mainteneur.
- TeX Live a été installé dans le conteneur pour recompiler le PDF (708 pages, 0 erreur, 79 Overfull comme avant).

## 3. En attente du mainteneur

- Fusion de la PR #611 après la sortie du brouillon.
- Cinq issues proposées, non créées (§ 3 de la feuille de route, « Fin de B68, en attente ») : (i) historique des régénérations du chapitre de reproductibilité ; (ii) décompte « douze entrées visées » ; (iii) contrôle 7 admettant la valeur `contrat` ; (iv) marqueur lisant une citation entière à guillemets intérieurs ; (v) concordance arrêtée dans `nchar()` sur une citation non UTF-8 sous une locale UTF-8.
- Suppression de la branche distante `claude/focused-carson-p5b0mw`.

## 4. Renvois

- **PR #611** : corps à jour (étapes (0) à (8), résultats modifiés, escalades, bilan `--depuis 2026-12-20T12:53:37Z`) ; `controle_bilan_journal.sh 611` et `controle_escalades.sh 611` au statut 0.
- **Décisions** : M1134, M1135 (commentaire 7887874184) ; M1136 à M1139 (commentaire 7893849745) ; consignées au § 4 de la feuille de route ; prochain numéro libre M1140.
- **Commits de fin** : reprises `2721f4e`, `ff54274`, `26e78d2`, `3f05b01`, correctif de la CI `28350d0` ; documentation `15e47dd`, `194257e`, `986db0c`, `646e01d`, `1e22d5c` ; consignation `9f4a8a6` ; ADR 0009 annoté `a4d2f6c`.
- **Issues** fermées par la fusion : #607, #610, #608, #609 ; hors périmètre : #605 (`claude/positionnement-derive`).
- **Handoffs précédents** : fin de B68, périmé par la CI rouge, `c229b7a` ; cours de B68 `6795b15`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` pour le point d'étape après la fusion de B68, avec soumission des issues (i) à (v).
- Les issues (iii), (iv) et (v) touchent toutes `tests/concordance_doc_moteur.R` : une même branche d'outillage, circuit 3 (`circuit-technique`).
- Fable : 0/3 pour B68.
