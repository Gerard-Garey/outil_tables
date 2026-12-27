# Handoff — claude/bootstrap (27/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `d835953`. CI entièrement verte (sept contrôles) à `b4f41c4` ; `d835953` n'ajoute qu'un fichier sous `docs/recherche/`. Batteries, sur la machine de session : reproductibilité 1 144 tests, 0 échec, R34 et R35 comprises (contenu de `b4f41c4`) ; concordance `--strict` 1 015 tests, 0 échec, 25 échecs attendus de #643 et #644 (*rapporté*, contenu de `4c7034c`) ; unitaires 8 760 tests, 0 échec (*rapporté*, contenu de `8f18fcc`). La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B75, PR brouillon #645. Le code des cinq issues est fait et audité, R34 et R35 sont créées après visa, le constat de couverture est terminé sans dépassement, #642 est documentée. Dans l'ordre :

1. **Message de `incertitude_peu_evenements`** (première action) : hors LAML, la phrase sur la couverture n'est pas fondée. Texte, condition et tests exacts : `docs/recherche/2026-12-27-b75-constat-couverture-actuary.md`, § 3. Circuit 1 : `coder-approfondi`, puis `audit`. Aucun effet sur R1 à R35 (*raisonnement* d'`actuary`, à mesurer).
2. **Documentation**, une consultation neuve de `docwriter` par issue : #641, #646, #643, #644.
3. **Validation** du diff de la documentation par `actuary-approfondi`.
4. **Revue finale complète** : `audit` en effort `high` et `/code-review` ; corrections et leur revue.
5. **Consignation de fin** par `architect-approfondi`, handoff de fin de branche, sortie du brouillon (`docs/agents/handoff.md`).

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. La session s'est arrêtée après #642 et le constat, à la demande du mainteneur. À savoir :

- **Documentation, points de départ** : messages de `d9390c4` (#641), `95a6039` (#646), `93f7fc6`, `2c615d7` et `f4f2c8e` (#643), `8b7c2e9`, `c57b1ef` et `b4f41c4` (#644). Pour la couverture, employer les textes de la note du constat, § 4, y compris « À ne pas écrire ».
- **À valider par `actuary` à l'étape 3** : les trois précisions mesurées par `docwriter` dans la limite « sélection sur l'issue » (`d35fc52`) ; la ligne de statut `portee`, dont « table unique construite par l'outil » vient du contrôle M982 (déjà visée).
- **PDF** : à recompiler et commiter avec chaque `.tex` (`docs/latex/CONVENTIONS.md`). TeX Live n'est pas dans le conteneur ; les paquets de `CONVENTIONS.md` s'y installent par `apt-get` (quelques minutes). La liste d'attente de concordance fait l'objet d'un commit `tests:` séparé.
- **Consignation due par `architect`** : constat terminé, à la feuille de route ; note datée à la spécification, § 5, sur le message de l'action 1 ; annotation du rapport du 11/11/2026 sur Gross et Lai, toujours due. Mineur : des commentaires de `tests/reference/outils_reference.R` citent M929 pour un visa donné par M941, (c) (*rapporté*).
- **Essai de mutations** (§ 1.78), chiffres absents des messages de commit, *rapportés* : (3a-2), `coder` 12 tués sur 12, `audit` 4 survivants sur 11, dont 1 vrai manque ; (3b), `coder` 49 sur 50 et 1 équivalent, `audit` 7 survivants sur 14, dont 6 traités en reprise et le septième en (4) ; (4), `coder` 16 sur 16, `audit` 4 survivants sur 9, dont 2 vrais manques. Tous les vrais manques sont traités. Bilan à faire après la revue finale.
- **Locale C** : un `tryCatch(warning = )` autour d'une fonction du package peut casser son premier chargement sous `LC_ALL=C` (`7e0e7d6`). Passer les tests nouveaux sous `env -u LANG LC_ALL=C`.
- **Graines** : employées dans `tests/` jusqu'à 22540015 ; constat 22541001 à 22547500 ; essais 22548001 à 22548850 ; hors dépôt 22540006, 22540007 et 22549101 à 22549600.
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » apparaît alors en échec : vérifier `cancelled` d'abord.
- **Perdu avec le conteneur, sans conséquence** : les 2 600 jeux du constat ; la sortie brute est versée.

## 3. En attente du mainteneur

- Rien ne bloque la suite. À la fin : fusion de la PR.
- Prochain numéro de décision libre : M1251.

## 4. Renvois

- **PR #645** : résultats, escalades, bilan du journal. Fable : 2/3.
- **Décisions du 27/12/2026** : M1247 (#647 créée, hors B75), M1248 (CI, 60 min), M1249 (visa de R34 et R35), M1250 (textes « aucun intervalle » de la table unique, à la prochaine régénération de R21, R22 et R26).
- **ADR** : 0028 ; annotations du 27/12/2026 des ADR 0009, 0012, 0020, 0025 et 0028.
- **Constat** : `docs/recherche/2026-12-27-b75-constat-couverture-actuary.md` (`d835953`).
- **Spécifications** : `docs/recherche/2026-12-26-b75-specification-*.md`, annotées.
- **Plan** : `docs/feuille-de-route.md`, § 1.78. **Handoff précédent** : `766d6a1`.

## 5. Skills, agents et workflows suggérés

- Action 1 : `coder-approfondi`, puis `audit`.
- Documentation : `docwriter`, quatre consultations l'une après l'autre ; puis `actuary-approfondi`.
- Fin : `audit` en effort `high`, `/code-review`, `architect-approfondi`.
