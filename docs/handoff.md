# Handoff — claude/comparaison-tables (11/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `7e30a5c` (parent de ce commit), égale à `origin/claude/comparaison-tables` ; PR brouillon #528.
>
> **Batteries** sur `7e30a5c`, lancées par la session depuis la racine, l'une après l'autre, sous `LC_ALL=C.UTF-8` :
> - unitaire : 6942 tests, 0 échec, 0 attendu ;
> - reproductibilité : 852 tests, 0 échec, 0 attendu (R1 à R24 comparées ; transitions closes, `SANS_REFERENCE` vide) ;
> - concordance `--strict` : 917 tests, 0 échec, 47 attendus (lignes de `tests/concordance_attente.csv`, à résorber par `docwriter`).
> Code de sortie 0 pour les trois.
>
> **CI** : sur `7e30a5c` à la rédaction, cinq contrôles `success` (Contrôles du dépôt, Documentation, Absence de Java, Locales et écritures, Batteries locale C), « Batteries (R 4.3.3, C.UTF-8) » en cours (*vérifié*, `gh api …/commits/7e30a5c/check-runs`) ; la poussée de ce handoff l'annule (`cancel-in-progress`) : la CI du commit du handoff fait foi.

## 1. Suite prévue

Branche **B58** (plan au § 1.61 de `docs/feuille-de-route.md`, avancement du 11/12/2026). Tout le code et toutes les références sont faits : (0) à (5), mentions de la comparaison (M891 à M893, M897), étape (R) complète (R1 à R22 régénérées en fiche 7, R23 et R24 créées, visées). Restent, dans l'ordre :

1. **(6) passage unique de `docwriter`** (règle 9), une consultation et un commit `docs:` par issue, dans l'ordre #514, #523, #524, #434. Surfaces d'impact : messages de `d0db47a`, `2f619d8`, `8f2be85`, `af22fd9`, `a063ecf`, `71c9c64`, `408f725`, `ca65006`, et la liste de la rubrique 2. Puis validation du diff de la documentation par `actuary-approfondi`, et contrôle de `regulatory-approfondi` (dont le visa des trois textes `comparaison_sexe_*`, encore dû).
2. **Retrait de `MENTIONS_RAPPORT$table_comparaisons`** : `docwriter` retire d'abord sa citation de `docs/latex/` ; ensuite un commit `moteur:` retire la constante (MD5 épinglé de `test_rejeu.R` et décompte de `test_vocabulaire_rapport.R` à reporter), audit léger.
3. **(7) revue finale complète** (règle 10), sur une copie isolée : `audit` effort `high`, `regulatory-approfondi`, `/code-review`, sur `git diff main...HEAD` ; mineurs à traiter là (rubrique 2).
4. **(8)** consignation de fin par `architect-approfondi`, handoff de fin de branche, sortie du brouillon selon `docs/agents/handoff.md` (`controle_handoff.sh`, bilan du journal et `controle_bilan_journal.sh 528`, CI verte).

**Première action** : brief de `docwriter` pour #514, avec la liste de la rubrique 2.

## 2. En cours, et pourquoi

Rien de non commité. Points ouverts, écrits nulle part ailleurs ou dispersés :

- **Pour `docwriter` (6)**, en plus des surfaces d'impact des messages de commit :
  - `docs/latex/doc_outil_tables.tex` : « R1 à R22 » (l. 1667, 1864, 1937, 5174, 5290) devient « R1 à R24 » ; « 341 clés » (l. 3112) devient 368 ; `ECHELLES_ABSOLUES` 13 lignes ; exemple de plan sans `validite_usage` (vers l. 5918, serait refusé) ; « ne suppose $q_L = 1$ » encore présent dans la partie `donnees` ; citation de `MENTIONS_RAPPORT$table_comparaisons` (vers l. 31826) à retirer ;
  - mentions de la section `etape_comparaison` : conditions de choix (domaine, désignation, statut), ordre des mentions de ligne, textes cités mot pour mot s'ils le sont (contrôle 7) ;
  - `tests/concordance_attente.csv` : retirer les 10 lignes #523 et les lignes #524 rendues inutiles ; compléter l'entrée `controler_decalages_rejeu` (« ensemble égal à celui du plan, puis relus dans le package ») ; `DESIGNATION_RENTE_VIAGERE` à documenter ;
  - l'ordre est établi à partir d'`age_debut` d'`ordre_synthese` : « à tout âge d'entrée » s'entend des âges au moins égaux à `age_debut`.
- **Mineurs laissés pour la revue finale (7)** :
  - M-1 et M-2 de l'audit de #434 (`R/validation.R`, autour de la construction de `zone_fermee_experience`) : segment fermé sans ligne de `zone_fermee`, ou `zone_fermee` NULL, donnent un résultat vide ou une erreur R opaque ; inatteignables par `construire_table()` ; correction suggérée : `stop()` d'erreur de programmation ;
  - mineur A de #523 : `date_iso()` (`R/donnees.R`) duplique `texte_date()` (`R/rapport.R`) ;
  - drapeau `mention_l111_7` lu sur la seule clé `sexe` (à documenter au moins) ;
  - témoin facultatif proposé par `actuary` : table unique fermée à ω différents par sexe (voie `combinaison_lx`), mesuré juste, non figé en test.
- **Notes de circuit de cette session, à reporter dans la PR #528** (une ligne chacune ; pas encore faites) :
  - `coder-approfondi` d'office (circuit 2) pour les mentions (`a063ecf`), une reprise sur constats mineurs C1 et C2 d'audit ; et pour l'étape (R) (`71c9c64`, `408f725`, `ca65006`) ;
  - la session a écrit elle-même des correctifs mécaniques, revus par `audit` : six commentaires de `R/rapport.R` (renvois M89n), échappements `\uXXXX` de `70ecb48`, insertions de provenance de `ff1fa5c` (texte de `regulatory`) ;
  - Fable : aucune consultation dans cette session (1/3 pour la branche).
- **Outillage du conteneur**, qui disparaît avec lui : locale `fr_FR.ISO-8859-1` générée par `localedef` pour `locale_latin1.R` (la CI l'a) ; comptes rendus des agents de cette session dans le scratchpad (`/tmp/claude-0/s/076908265655/scratchpad/` : textes définitifs des mentions, visas, plan de R23) — leur contenu est repris dans les messages de commit, l'ADR 0009 et la feuille de route.

## 3. En attente du mainteneur

- Issues proposées non créées :
  - **L1** et **L2** (§ 3 de la feuille de route, « Corps des issues à créer » ; M868) ;
  - **littéraux de refus hors latin-1 sur `main`** (proposée par `audit`) : neuf messages de refus de `R/donnees.R` (`table_reference()`, `analyser_table_format2()`, `complement_citees()`) mêlent un caractère hors latin-1 et des accents, texte altéré sous installation latin-1 ; aucune grandeur touchée ; avec un script de contrôle du motif dans `R/` (principe 7). Libellé `needs-triage` ; corps à rédiger par `audit` (`> *Rédigé par l'agent audit (IA).*`).
- Facultatif (`regulatory`, `actuary` : non recommandé) : refuser TD/TV 88-90 sous la nature rente viagère ; aucun texte ne le demande.

## 4. Renvois

- **PR #528** : corps (avancement, résultats modifiés, escalades) ; commentaires 7584714253 (bilan du journal) et 7597513583 (avancement du 10/12/2026).
- **Commits de cette session** (après `af22fd9`, handoff précédent non commité ; dernier handoff commité `2684035`) :
  - `ff1fa5c` `donnees:` provenances TGH05 et TGF05 (A223-8, A932-3-11, ANC 2015-11 art. 142-4 ; M895) ;
  - `007a30a` `docs:` E2.17 (M890, M893, M894, M896, M897) ;
  - `131b29c` `docs:` M890 à M897, ADR 0023 (seconde annotation du 10/12/2026), `CONTEXT.md` ;
  - `a063ecf` `moteur:` mentions de la comparaison (M891 à M893, M897) ;
  - `70ecb48` `moteur:` littéraux échappés (latin-1) ;
  - `71c9c64` `tests:` plans R23 et R24, 27 clés (M898, M899) ;
  - `408f725` `tests:` R1 à R22 régénérées (exécution 48679237334), transitions closes ;
  - `ca65006` `tests:` R23 et R24 créées (exécution 48684220799 ; visa M900) ;
  - `7e30a5c` `docs:` ADR 0009 annoté, M898 à M900.
- **Issues** : périmètre #434, #514, #523, #524 (`Closes`).
- **Feuille de route** : § 1.61 (avancement du 11/12/2026) ; § 4 : M890 à M900, prochain numéro libre **M901**.
- **ADR** : 0023 (annotation seconde du 10/12/2026) ; 0009 (annotation du 11/12/2026).

## 5. Skills, agents et workflows suggérés

- `docwriter` (règle 9, une consultation par issue, en série) ; puis `actuary-approfondi` (validation du diff de la documentation) et `regulatory-approfondi` (contrôle, visa des textes `comparaison_sexe_*`).
- `coder` ou `coder-approfondi` pour le retrait de `table_comparaisons` et les mineurs de (7), puis `audit` léger.
- (7) : `audit` effort `high`, `regulatory-approfondi`, `/code-review` ; mesures sur copie isolée (`git archive`), jamais dans l'arbre de la session ; un seul processeur : batteries l'une après l'autre.
- (8) : `architect-approfondi` ; `bash .claude/outils/bilan_journal.sh --depuis <date>` pour le bilan du journal.
- Fable : 1/3 consommé pour B58 ; aucun cas du § 4.1 de `docs/agents/routage.md` rencontré dans cette session.
