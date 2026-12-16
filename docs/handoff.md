# Handoff — claude/export-table-finale (16/12/2026, cours de branche, après le passage de docwriter)

> *Rédigé par la session principale (IA).* État mesuré : tête `799e4db` (dernier commit avant celui-ci).
>
> **Batteries** sur `799e4db`, arbre de la session (`LC_ALL=C.UTF-8`) :
>
> | Batterie | Tests | Échecs |
> |---|---|---|
> | Unitaires | 7436 | 0 |
> | Reproductibilité | 955 | 0 |
> | Concordance `--strict` | 804 | 0 (0 échec attendu : les 13 lignes #437 de `tests/concordance_attente.csv` sont retirées) |
>
> **CI** de `799e4db` (relevé du 16/12/2026, `gh api …/commits/799e4db/check-runs`) : Documentation, Absence de Java, Contrôles du dépôt, Batteries locale C, Locales et écritures `success` ; Batteries C.UTF-8 en cours au relevé, annulée par la poussée de ce handoff. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B63 (PR brouillon #567) : les quatre issues du périmètre (#563, #565, #566, #437) sont faites et documentées. Reste la fin de branche, dans l'ordre du § 1.66 de `docs/feuille-de-route.md` :

1. **Validation du diff de la documentation** par `actuary-approfondi` (une fois, en fin de branche) : `git diff a29f125..799e4db -- docs/latex README.md`. Lui poser aussi les quatre questions de `docwriter` sur #437 (rubrique 2).
2. **PDF de la documentation** : non recompilé dans cette session (`pdflatex` absent du conteneur ; commits `1658384`, `fba7161`, `940abe0` sans le PDF, écart à `docs/latex/CONVENTIONS.md` § 1 noté dans leurs messages). Le recompiler (commande de `README.md`) et le commiter seul (`docs: PDF de la documentation recompilé (état final de B63 …)`, comme `a64eabc` à B62). Le job « Documentation » de la CI publie le PDF compilé en artefact : le télécharger depuis le conteneur n'a pas été essayé (*supposé* possible par `gh api …/actions/artifacts`).
3. **Revue finale complète** (règle 10) sur `git diff main...HEAD`, sur copie `git archive` : `audit` (`effort: "high"`) et `/code-review` en même temps ; `regulatory-approfondi` (en-tête de l'export : M3, M6, M7, M8 ; T11). Porter à `audit` : lignes `export`, `doubles`, `corps` de l'en-tête de l'export sans test ; littéral non ASCII non échappé de `R/rapport.R:344` (`reporter_retenues()`, depuis `3b42737`) relevé par `architect` sous installation C (classe de #572).
4. **Consignation de fin** par `architect-approfondi` (M974) : M1016 à compléter (lecture de `regulatory-approfondi` faite, rubrique 2), création de #575 et commentaire sur #549 à consigner (M1018 et suivants), décompte des issues ouvertes du § 3 à remesurer.
5. Bilan du journal après la dernière consultation (M1010), handoff de fin de branche, contrôles `controle_handoff.sh` et `controle_bilan_journal.sh`, sortie du brouillon.

## 2. En cours, et pourquoi

Rien de non commité.

Ce que les commits ne disent pas :
- **#566, lecture de `regulatory-approfondi` (16/12/2026)** : l'arrêté du 14/08/2017 (art. 1er, III, p. 2 de l'extrait) n'insère que des mots dans le premier alinéa de A132-18, sans désigner d'alinéa ; décompte M219 inchangé, la règle de la table unique reste le septième alinéa (recoupé par A132-19, « huitième alinéa », l'arrêté de 2024, « quatrième alinéa », et A441-4, III, « a du 2° ») ; extrait identique au pixel aux p. 26 à 30 du numéro complet ; aucune entrée LEGI pour A132-18 du 10/11 au 15/12/2026. Citations du dépôt conformes (Limites de `tests/controles/table_unique_construite.R:132`, `table_unique_admises.csv`, E2.24) ; documentation LaTeX inchangée (vérifié par `docwriter`). Le corps de #566 décrit mal la provenance (« seulement rapporté ») : à rectifier dans le commentaire de clôture, pas dans le corps. **#566 se ferme par la PR, sans commit `docs:` propre.**
- **Pièce de #566** : déposée par le mainteneur sur la branche temporaire `Gerard-Garey-tempo-1` (`f5beeec`, numéro complet, 191 p.). L'empreinte `6585706a…` de #13 est celle d'un autre PDF (texte seul), non comparable à l'extrait versé (`87cab8d`).
- **`README.md:46`** porte, dans `fba7161` (#565), une correction de #563 que la consultation 1 de `docwriter` n'avait pas vue (même ligne, indissociable).
- **#437, questions de `docwriter` pour `actuary-approfondi`** : (i) point 3.1, un sens écrit comme constat (Q8 (ii)), l'autre « constaté sur ces objets, sans être démontré » : lecture juste ? (ii) `tab:statuts-export` reprend l'ADR 0025, point 8.5, sauf `table/intensite_analytique` complété de « `NULL` hors Kannisto » ; (iii) relecture des doubles sous Windows écrite « non mesurée pour `utils::read.csv()` » ; (iv) paraphrases de N1, N3, N5, N6 et des lignes `doubles`, `corps`, `export` (`MENTIONS_EXPORT` non citable sous le contrôle 7).
- **Écarts relevés par `docwriter`, non corrigés** : ADR 0025, point 14, T9 annonce « octets identiques avant et après » alors que le test ne vérifie qu'un paragraphe par mention (l'égalité est un constat du tableau avant / après de `c50343b`) ; l'en-tête de `tests/controles/table_unique_construite.R` attribue la désignation « table unique 2024 » à M983 (elle vient de `CONTEXT.md`, M890).

## 3. En attente du mainteneur

- **Suppression de la branche `Gerard-Garey-tempo-1`** : accordée le 16/12/2026, mais refusée depuis le conteneur (`git push --delete` : déconnexion ; API : 403 du proxy). À faire par le mainteneur.
- **Issues proposées par `docwriter` (#437), non créées** :
  - « tests : présence et égalité des lignes `export`, `doubles` et `corps` de l'en-tête de l'export » (`enhancement`, `needs-triage`) ;
  - « docs : liste des ADR dans le tableau de l'Objet du document » (`bug`, `needs-triage` ; « ADR 0002 à 0009 et 0011 à 0017 », périmé depuis l'ADR 0018) ;
  - « moteur : commentaire de `CLES_EMPREINTES_EXPORT` déplacé » (`needs-triage` ; correctif rapide, résultats identiques).
- Fait le 16/12/2026 sur décision du mainteneur, à consigner : **#575** créée (provenances de TGH05 et TGF05, statut de A132-18 à aligner sur le fac-similé versé ; `bug`, `needs-triage`, hors B63) ; commentaire de levée de la réserve de l'exception 3 publié sur #549 (https://github.com/Gerard-Garey/outil_tables/issues/549#issuecomment-7770635411).

## 4. Renvois

- **PR** : #567 (brouillon) ; commentaire du bilan du journal de la session précédente : https://github.com/Gerard-Garey/outil_tables/pull/567#issuecomment-7769152334.
- **Plan et décisions** : `docs/feuille-de-route.md`, § 1.66 ; § 4, M1016, M1017 (prochain numéro libre **M1018**).
- **ADR** : 0025 et son annotation du 16/12/2026 (`aaaad0b`).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | #566, extrait du JO n° 208 versé | `87cab8d` |
  | M1016, M1017 | `4ee1bee` |
  | Annotation de l'ADR 0025 | `aaaad0b` |
  | Documentation #563 | `1658384` |
  | Documentation #565 (+ `README.md:46`) | `fba7161` |
  | Documentation #437 ; liste d'attente retirée | `940abe0`, `799e4db` |

- **Issues** : périmètre #563, #565, #566, #437 ; créées hors B63 : #568 à #573, #575.

## 5. Skills, agents et workflows suggérés

- `actuary-approfondi` : validation du diff de la documentation et quatre questions de #437.
- Revue finale : `audit` (`effort: "high"`) et `/code-review` lancés ensemble ; `regulatory-approfondi`.
- `architect-approfondi` : consignation de fin (M974).
- `docwriter` seulement si `actuary-approfondi` demande des retouches (règle 9 : retouches du même passage).
- Fable : 1/3 consommé pour B63.
