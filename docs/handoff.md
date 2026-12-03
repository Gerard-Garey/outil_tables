# Handoff — B47 `claude/fermeture-textes` (03/12/2026)

Passation rédigée sur demande du mainteneur (« Termine #440 et #443 puis rédige le handoff »), selon la règle du handoff en fichier (`CLAUDE.md`, « Git et GitHub » ; M677). Elle remplace le handoff en commentaire de la PR #429 (commentaire 7371862716), qui était le handoff à jour pendant la période de transition.

## État

- **Branche de travail** : `claude/fermeture-textes` (B47), PR brouillon **#442** ; tête : le commit qui porte ce fichier (parent `2dbac67`).
- **Plan** (D8 (a), M683 ; `docs/feuille-de-route.md`, § 1.50) : #440, #443, #445, #439, #447, dans cet ordre ; régénération unique (R) de R18 à R20 entre #445 et #439.
- **Fait** : (0), (0′), (1) #440, (2) #443.
- **Reste** : (3) #445 ; (R) ; (4) #439 ; (5) #447 ; (6) `docwriter` ; (7) validation de la documentation ; (8) revue finale ; (9) consignation de fin, nouveau `docs/handoff.md`, PDF.
- **CI** :
  - `69ae4c1` : quatre jobs `success` ;
  - `8f0f7c4` : jobs annulés, la poussée de `2dbac67` les ayant remplacés ;
  - `2dbac67` : « Tests (R 4.3.3) » en cours à la rédaction, les trois autres jobs `success`. **À vérifier en reprenant.**
- **Prochain numéro de décision libre : M686.**

## Fait dans cette session (03/12/2026)

### Organisation

- **PR #441 (correctif rapide, `4b10107`), fusionnée en `589981d`** : handoff en fichier `docs/handoff.md`.
- **`b979795` (`claude:`, D1 (b))** : un conflit sur `docs/handoff.md` lors d'une fusion de `main` se résout en faveur de la branche qui reçoit `main`.
- **Point d'étape après B46** : `architect-approfondi`, en lecture seule. Le mainteneur a tranché D1 à D10 le même jour, toutes selon la recommandation, avec deux réponses complémentaires :
  - #438 attend la prochaine branche qui touche `test_facteur_rente.R` ;
  - accord pour créer l'issue de la table unique.
- **Ouverture de B47** : `1e924c7`, PR #442.
- **Consignation (0)** : `2e8bd65` (M676 à M685).
- **Issues créées** :
  - #443 à #449 ;
  - #450 (table unique, D9 (a)) ;
  - commentaire D7 (iii) sur #5 (7375649241) ;
  - libellé `bug` ajouté à #440.

### Exécutions hors CI ordonnées (D7, M682)

- **(i) Contre-vérification de `facteur_rente()` par `lifecontingencies`** (`11a280a`) :
  - version 1.6.0, prise dans l'archive CRAN : les versions 1.6.3 et 1.6.4 exigent R ≥ 4.4.0 ;
  - R 4.3.3 ; étalonnage E1 à E3 conforme ; 216 valeurs ;
  - écart relatif maximal au moteur : 2,28e-15 ;
  - la lecture de ces valeurs par les tests reste l'objet de #438, hors B47.
- **(ii) `constat_fermeture_delta_h.R jeux=1000`** (copie `git archive` de `1e924c7`) :
  - environ 59 min (J1 15,2 ; J2 18,1 ; J3 17,0 ; J1m 9,1) ;
  - critères (M1) à (M3) de K2 acceptés sous J1 (949, 980, 2042,30) et sous J1m (952, 977, 2019,79) ; sans objet sous J2 et J3 ;
  - aucun refus ;
  - la ligne « <= 0.0081 » se lit 0,0082 : c'est le défaut corrigé par #446 ;
  - le journal n'est pas versé : il était dans le scratchpad de la session, perdu après elle. Les chiffres ci-dessus sont ceux consignés en M682.

### Correctif rapide hors branche (D3 (a), M678)

- **PR #451, fusionnée en `22c7db4`** :
  - `b6e47a5` (#446) : borne de fausse alarme arrondie vers le haut ;
  - `c3a6fc4` (#444) : arrêt de `regle_absolue_permutation.R` sur un contrôle d'entrée en échec.
- `coder` a fait le travail, puis `audit` léger (conforme avec réserves, réserve appliquée).
- #444 et #446 sont fermées.
- `main` a été fusionnée dans B47 en `2dbac67`.

### (0′) Préalables

- **Lecture amont de `regulatory-approfondi`** (#440, #443) :
  - pièces relues sur l'image ;
  - Thatcher, Kannisto et Vaupel (1998) accessible : c'est la branche (a) de M679 ;
  - Coale-Kisker inaccessible : la dérogation M649 et M668 est maintenue.
- **Décisions du mainteneur du 03/12/2026** :
  - « Wald » est intégré à #440 (contraire à M267, comme « Garwood » l'est à M200) ;
  - E2.25 pour une édition HTML sans pagination : chapitre et section, plus fichier, un SHA-256 par fichier lu.
- **Avis d'`actuary-approfondi`** : textes définitifs de #440, #443 et #445 ; visa a priori à trois conditions (textes mot pour mot ; seules les lignes prévues ; tables finales et verdicts identiques).
- **`2363a90` (`docs:`, M685)** : pièces citées par lien dans `docs/sources/README.md` ; annotations datées de `docs/recherche/2026-11-05-sources-v1.md`. Toutes les empreintes ont été remesurées par la session.

### (1) #440

- **`31314c3` (`moteur:`)** : `coder-approfondi`, d'office (circuit 2).
  - Garwood et Wald retirés ; `intervalle_poisson_exact_fermeture()` ; garde-fou `test_appellations.R` étendu ; retouches de M678 (7), dont `par_annee` retiré.
  - `transition_440()` est déclarée dans `TRANSITIONS_EN_COURS`.
  - `EMPREINTE_CODE` : `80cffdde…` → `c6974e82011a6c9c76f3046b942c7ae5`.
- **`69ae4c1` (`docs:` minimal, exception de la règle 9)** : renommage dans la documentation, pour la concordance.
- **Revues** :
  - audit léger : conforme avec réserves ; le constat mineur a été reporté dans #443 ;
  - contrôle de `regulatory` : conforme avec réserves. Réserve : `doc_outil_tables.tex:2786` (« bornes de Wald ») manque à la surface d'impact. **Il faut l'ajouter au brief de `docwriter`.**

### (2) #443

- **`8f0f7c4` (`moteur:`)** : `coder-approfondi`.
- **Textes changés** :
  - statut et réserve des quatre `intervalle`, par `MENTION_INTERVALLE_FERMETURE` : un seul appel de `mention_independance("intervalle")`, marqué UTF-8, sans quoi le texte est abîmé sous la locale C ;
  - formes et références de Kannisto et de Denuit-Goderniaux, option (b) ;
  - `zone_fin_2` ;
  - titre de la section de cohérence ;
  - « constat de calcul » retiré.
- **Transitions** : `transition_443()` est ajoutée, et `transition_440()` déclare la même valeur finale aux positions `intervalle`.
- **Empreintes** : `MD5_MENTIONS_RAPPORT` → `b3e45b44…` ; `EMPREINTE_CODE` → `0c963fa86c3af7eed73c7635b2b55e42`.
- **Visa** : `actuary` a confirmé son visa a priori. Il a validé `MENTION_INTERVALLE_FERMETURE` et la double déclaration des transitions.
- **Revues** :
  - audit léger : conforme avec réserves (C1, libellé du témoin UTF-8 corrigé avant le commit) ;
  - contrôle de `regulatory` : conforme. Sa réserve C1 (empreinte de `mainfraim.htm` et réserve sur l'année dans `docs/sources/README.md`) est corrigée dans le commit qui porte ce fichier.
- **Écarts de référence** : R18 (`forme`, `reference_methode`, statut [9]) ; R19 (`forme`, `reference_methode`, `ecarts`, statut [2] relevant de #440, statut [15]) ; R20 (statut [11]). R1 à R17 sont identiques ; aucune table finale ni aucun verdict ne change (MD5 de `x$table` et des `resultat`).

## Prochaines actions

### (3) #445 : circuit 3 (`coder`, puis `audit` léger), visa d'`actuary` sur le message

Texte fixé par `actuary-approfondi` à l'étape (0′), § 3. Le scratchpad de la session sera perdu : le texte est recopié ici.

**Cas, dans `ajuster_kannisto_k2()` et chez son appelant :**
- (a) état `information`, ni J ni I n'est définie positive au point courant ;
- (b) état `information`, convergence avec I définie positive et J non définie positive ;
- (c) état `convergee`, I non définie positive.

**Correction :**
- Les cas (b) et (c) gardent leur texte actuel, octet pour octet (le test vers `test_fermeture.R:953` reste vert).
- Le cas (a), soit `r$etat == "information"` et `!information_definie_positive(r$I)`, reçoit :

> Fermeture (Kannisto K2)%s, segment %s : ni la matrice d'information observée ni la matrice d'information de Fisher n'est définie positive au dernier point évalué (ln b = %s, c = %s, après %d itération(s)) : l'algorithme s'y arrête sans convergence, aucune des deux ne permettant d'y calculer un pas ; déplacer x* ou x_max, ou retenir Kannisto K1.

- Arguments : `mention`, `libelle_segment_fermeture(valeurs_seg[[s]])`, `formuler("%.17g", r$a - r$c * t0)`, `formuler("%.17g", r$c)`, `r$iterations`.
- `details` reste inchangé.

**Tests :**
- L'injection actuelle (vers `test_fermeture.R:938`) passe `I = NULL`. Elle tomberait désormais dans le cas (a).
- Il faut donc injecter `I = diag(2)` pour (b), et `I = matrix(1, 2, 2)` avec `J` non définie positive pour (a).
- Le test de (a) exige les fragments « observée » et « de Fisher ». Témoin : un message de (a) réduit à « observée » doit le faire échouer.

Aucune référence ne change ; seuls changent le message et `EMPREINTE_CODE`.

### (R) Régénération unique de R18 à R20, sur la CI seule

- Elle est faite par la session principale, jamais par un agent, après visa (celui d'`actuary`, puisque aucune table finale ni aucun verdict ne change ; à confirmer par le comparateur).
- Le précédent est B46 : `0a653d7` (exécution 46939815716, mode `regeneration`) et ADR 0009, troisième annotation du 02/12/2026. Workflow de régénération : `.github/workflows/references.yml` (lire son mode d'emploi).
- Au même commit, retirer `transition_440()`, `transition_443()`, `chaine_440_443()`, `REMPLACEMENTS_440`, `REMPLACEMENTS_443` et `STATUTS_440` de `tests/test_reproductibilite.R`.

### (4) #439 et (5) #447

- Circuit 3, `tests:` ; corps des issues.
- #447 doit aussi compléter le commentaire de `GRAINE_MONTE_CARLO_R15` (`tests/reference/outils_reference.R`, vers les l. 712-718).

### (6) `docwriter`

Un seul passage, une consultation et un commit `docs:` par issue (#440, #443, #445, #439, #447). Il part des surfaces d'impact des messages de `31314c3` et `8f0f7c4`, complétées par :
- `doc_outil_tables.tex:2786` (« bornes de Wald ») ;
- l. 22172 (« forme de Wald linéarisée ») : interprétation, à trancher avec `actuary`, puis le mainteneur si nécessaire ;
- l'entrée `MENTION_INTERVALLE_FERMETURE` du catalogue `fonctions-fermeture`. Retirer alors sa ligne de `tests/concordance_attente.csv` : elle tomberait en succès inattendu ;
- la réserve de surdispersion (l. 18189-18195), à aligner sur la mention du moteur, et « issue à venir » à retirer ;
- les libellés de T28 et T51 (« (N) par_annee »), à reformuler après n4 : question de `coder`, non tranchée.

Aucun moteur TeX dans la session cloud : prendre le PDF de l'artefact de la CI (un commit par branche, D10 de M646).

### (7) à (9)

- (7) `actuary` valide le diff de la documentation, puis `regulatory` en contrôle la conformité.
- (8) Revue finale complète (règle 10) : `audit` en effort `high`, `/code-review` et `regulatory`, sur copie `git archive`.
- (9) Consignation de fin par `architect` (§ 1.50, avancement ; M686 et suivants), bilan du journal dans la PR, nouveau `docs/handoff.md`, puis sortie du brouillon.

## À noter au corps de la PR #442 (« Escalades, relances et arrêts »)

- **Relance ciblée d'`architect-approfondi`** : la mission « corps des issues » s'est arrêtée à sa limite de 80 tours sans rien écrire ; elle a été reprise par message.
- **Correctif rapide #451 en circuit 3 sans le workflow `circuit-technique`** : `coder` (Sonnet), puis `audit`, puis une reprise de `coder`.
- **`coder-approfondi`** : employé d'office pour #440 et #443 (circuit 2), à l'effort `medium`. Aucun emploi hors des circuits 1 et 2.
- **Fable** : 0/3.
- **Bilan du journal** : `bash .claude/outils/bilan_journal.sh --depuis 2026-12-03T10:27:00Z`, à coller avant la fin de la session.

## Points ouverts pour le mainteneur

- Aucune décision n'est attendue pour avancer jusqu'à (R).
- **Informations** :
  - `actuary` a étendu le garde-fou des appellations au-delà des seuls statuts (tous les textes fixes de la fermeture et le catalogue) ;
  - les références non touchées (`REFERENCE_METHODE_LISSAGE`, `_COHERENCE_REGULARITE`, `_POSITIONNEMENT`) citent sans adresse ni date de consultation, à la différence de la lettre d'E2.25. C'est hors de B47 (M680), à examiner dans la matrice de conformité de `regulatory`.
- **Encore ouverts, des points d'étape antérieurs** :
  - contre-vérification ELT de Denuit-Goderniaux (commentaire sur #5) ;
  - #438 ;
  - préparation de #450 (spécification d'`actuary` en commentaire, D9 (a)), non commencée.

## Repères

- Commits : auteur `Claude <noreply@anthropic.com>`.
- La branche cloud assignée `ccr-6c3f0ecb-owy4wf` a été supprimée localement ; sa suppression sur le dépôt a été refusée par le proxy. Elle reste sur `origin` : à supprimer par le mainteneur.
- La feuille de route, § 1.50, n'a pas été mise à jour depuis la consignation (0) : l'avancement de (0′), (1) et (2) est décrit ici et sera consigné par `architect` à la consignation suivante.
