# Handoff — claude/bootstrap-suites (30/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `94c1f31`. Batteries, machine de session, R 4.3.3 : concordance `--strict` sur `94c1f31`, 956 tests ; unitaires, 8 862, sur le diff de `9cc68c5` avant sa dernière retouche de texte (*rapporté*, `coder-approfondi`) ; reproductibilité, 1 166, sur `6bd8d64` (*rapporté*, `audit`) ; 0 échec, aucun échec attendu, liste d'attente vide. Depuis `9cc68c5`, seuls des documents ont changé. CI verte sur `9cc68c5`, sept contrôles sur sept ; celle de `94c1f31`, en cours, est annulée par la poussée du handoff : la CI du présent commit fait foi.

## 1. Suite prévue

B76 (PR #649) est terminée ; la fusion revient au mainteneur (commit de fusion). Après elle :

1. Vérifier que #647, #605, #241, #531 et #648 sont fermées ; #231 reste ouverte (M1252).
2. Créer la branche locale suivante **avant** de lancer la consultation du point d'étape (M1064), puis point d'étape et plan par `architect-approfondi`, premier commit de cette branche (M688). La branche reste à choisir : `claude/doc-decomptes` avec #214, ou `claude/suivi-experience` (`docs/feuille-de-route.md`, § 1.79, « Suite prévue après la fusion »).
3. Y rattacher #650, #651 et #652, et y porter les points du § 3, « Fin de B76 ».

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **Feuille de route, § 1.79** : « Reste à faire » dit encore « en cours » pour les mentions de M1274 et M1276 et prévoit la relecture finale. Les deux sont faites : `94c1f31`, relu par `audit`, conforme avec une réserve mineure (rubrique 3, issue proposée). À solder au point d'étape.
- **Échec intermittent de la batterie unitaire** (#652, antérieur à B76) : « processus fils mort ou interrompu… error reading from connection ». Devant une CI rouge, lire ce message avant de chercher un défaut.
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » s'affiche alors en échec : vérifier `cancelled` d'abord.
- **Facteurs 0,892 et 0,321** cités en exemple (`sec:marge-quantile`) : absents de `R36.tsv`, donc non corrigés par une régénération de R36. Recette dans le message de `3026e94`.
- **Locale d'installation** : comparer deux versions du package installées sous des locales différentes fait apparaître un faux écart à l'étape `donnees` (marque d'encodage de textes). Installer les deux sous `C.UTF-8`.
- **TeX Live** n'est pas dans l'image de la session : l'installer pour recompiler le PDF (paquets : `docs/latex/CONVENTIONS.md`, section 6).
- **Machine** : `nproc` rend 1 à cause de `OMP_NUM_THREADS=1`, `nproc --all` rend 4.

## 3. En attente du mainteneur

- **Fusion de la PR #649**, une fois la CI verte.
- **Issue proposée, non créée** : « Documentation : inventorier les chiffres issus d'une exécution sans mention d'exception à E3.4 » (`needs-triage`). L'introduction dit que les exceptions sont signalées à côté des chiffres ; ce n'est pas vrai partout. Lignes de `docs/latex/doc_outil_tables.tex` à `94c1f31` : mesures sur R36 et sur les tolérances, ajoutées par B76 en partie (3418, 3752-3754, 4263-4270, 4311-4312) ; plus anciennes : 13402, 19726, 36097-36105 (*rapporté*, `docwriter` et `audit` ; liste non exhaustive). `CONVENTIONS.md`, l. 27 et 113, ne prévoit pas d'exception.
- **Article de Richards** (*British Actuarial Journal*, 21(3), 2016, p. 429-457) : non lu, à lire avant la livraison. Le résumé rapporté par un moteur de recherche ne mentionne pas de critique des décalages uniformes, contrairement à ce que disait M1261. Un PDF serait sur `vle.actuaries.org.uk` (*rapporté*, hôte non autorisé) : le déposer sous `docs/sources/`, ou autoriser l'hôte.
- **Avertissement `marge_quantile_zone_fermee`** : texte gardé, confirmé par `regulatory` ; la version plus complète reste une option (`docs/recherche/2026-12-29-b76-constat-couverture-actuary.md`, § 6 (a)).
- Prochain numéro de décision libre : M1277.

## 4. Renvois

- **PR #649** : résultats modifiés, consultations, bilan du journal. Fable : 0/3.
- **Feuille de route** : § 1.79 (consignation de fin), § 3 (« Fin de B76 »), § 4 (M1274 à M1276, note sur M1261).
- **Commits du 30/12/2026** : documentation par issue `1c31c4a` (#647), `7e1f19c` (#605), `a396d32` (#241), `8a4a40d` (#531), `6bd8d64` (#648) ; corrections `a7c9c08`, `6bbde55` ; mentions `94c1f31` ; tests `6f98320`, `0a53521`, `882cf83`, `7836026`, `9cc68c5` ; consignation `e0b26c0`, `3026e94`.
- **Handoff précédent** : `65bbd65`.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan : `architect-approfondi`.
- #652 : `mattpocock-skills:diagnosing-bugs`, puis `coder`.
