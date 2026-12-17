# Routage du modèle et de l'effort des agents

Politique appliquée par la session principale quand elle consulte `architect`, `actuary` ou `regulatory`. Décision : ADR 0001. Les agents de réalisation et de vérification (`coder`, `docwriter`, `audit`, `app-review`) suivent une règle plus simple, au § 10 (ADR 0010).

**Point de départ, pas politique figée.** Les valeurs ci-dessous sont celles du modèle de dépôt. Ce projet les a adaptées au cadrage du 14/10/2026 (§ 4.2, 4.3 et 9 : contrats partagés, seuil « macro », rôles dédoublés) et les réévalue à mesure qu'il évolue (§ 8).

## 1. Principes

1. **Opus par défaut, Fable rarement.** Fable est réservé aux cas du § 4.1, ou à l'accord du mainteneur ; il n'est jamais un réflexe devant une difficulté.
2. **L'effort se règle indépendamment du modèle** : `medium` pour la routine, `high` pour le jugement.
3. **Les sous-agents rendent des constats, des preuves et des points ouverts ; la session principale applique la politique et décide de la suite.** Un agent signale les critères qu'il a rencontrés (§ 6), il ne décide pas de sa propre escalade, et il ne peut lancer aucun autre agent (l'outil `Agent` est absent de sa liste d'outils).
4. **Aucune escalade sans motif observable, aucune boucle** : plafonds du § 5.
5. **Aucun remplacement silencieux** d'un modèle par un autre (§ 5.3).

## 2. Mécanisme

Le paramètre `model` d'un appel `Agent` l'emporte sur le `model` de la fiche. L'effort vient de la fiche (champ `effort`), qui prime sur l'effort de la session (documentation Claude Code des sous-agents, champ `effort` : « Overrides the session effort level ») mais n'est pas observable dans le journal (§ 7). Quand l'ADR 0001 a été écrit, l'effort ne pouvait pas être passé à l'appel ; il le peut depuis Claude Code 2.1.292 (paramètre `effort` d'un sous-agent non-fork, qui l'emporte sur la fiche), possibilité employée au § 10 mais pas encore ici. D'où deux fiches par rôle, au même corps :

| Fiche | Modèle servi | Effort | `maxTurns` | Usage |
|---|---|---|---|---|
| `architect`, `actuary`, `regulatory` | `opus` | `medium` | 40 | routine (§ 3) |
| `architect-approfondi`, `actuary-approfondi`, `regulatory-approfondi` | `opus` | `high` | 80 | jugement (§ 3) |
| `architect-approfondi`, `actuary-approfondi`, `regulatory-approfondi` appelées avec `model: "fable"` | Fable (fiche : `opus`, l'appel l'emporte) | `high` | 80 | cas du § 4.1, ou accord du mainteneur |

- Les fiches `-approfondi` sont **générées** par `bash .claude/outils/fiches_jumelles.sh` à partir de la fiche de base : seul le frontmatter diffère (nom, description, effort, `maxTurns` et, pour `coder`, le modèle) ; les autres champs admis (`tools`, `model` hors `coder`, `autoCompactWindow`) sont reportés tels quels (variable `CHAMPS_ADMIS` du script ; fenêtre d'auto-compaction : M728). Ne jamais les modifier à la main ; la CI vérifie la concordance (`--verifier`). La liste des rôles dédoublés est la variable `ROLES` du script : `architect`, `actuary` et `regulatory` (décision Q9 du cadrage, A4), et `coder`, dont la fiche `-approfondi` a ses propres paramètres (fonction `parametres` du script, § 10).
- Fable en `xhigh` ou `max` : jamais sans accord explicite du mainteneur (il faudrait alors une troisième fiche, à créer sur décision). Fable en `medium` (fiche de base appelée avec `model: "fable"`) : sur indication explicite du mainteneur seulement.
- Les modèles sont désignés par **alias** (`opus`, `fable`), qui suivent les nouvelles versions ; le journal (§ 7) note la version effectivement servie.
- Une fiche modifiée ou créée ne se vérifie que dans une **session neuve** (`docs/agents/issue-tracker.md`, constat 3). Le dépôt modèle a constaté le rechargement d'une fiche modifiée avec Claude Code 2.1.302 (son ADR 0002) ; ce projet ne le retrouve pas : le 18/10/2026, dans la session qui venait de passer `coder.md` à `model: sonnet`, `coder` a été servi en `claude-opus-5-5`, et `coder-approfondi`, créée dans la même session, était inconnue de l'outil `Agent` (ADR 0010).

## 3. Matrice

« Routine » = fiche de base (Opus `medium`) ; « jugement » = fiche `-approfondi` (Opus `high`) ; « Fable » = fiche `-approfondi` avec `model: "fable"`.

| Rôle | Mission | Signaux observables | Départ | Preuves attendues | Suite | Arrêt |
|---|---|---|---|---|---|---|
| architect | Rattacher les nouvelles issues au point d'étape (lot) | aucun critère du § 4.2 | routine | tableau de couverture : chaque issue du lot → tâche → branche prévue, ou hors plan / doublon, avec la raison | un critère du § 4.2 → ligne « issue sensible » | toutes les issues du lot couvertes |
| architect | Point d'étape après fusion | lot ≥ 8 issues **nouvelles ou modifiées depuis le dernier point d'étape** (créées, rouvertes, ou dont le corps, les libellés ou le rattachement ont changé ; M79, point d'étape du 20/10/2026 : compté sur les issues ouvertes, 21 ce jour-là, le signal était toujours vrai) ; les fermetures d'issues par la fusion de la branche close ne comptent pas dans le lot (M833, 08/12/2026), plusieurs branches touchées, ou un module du package ajouté ou redécoupé | routine ; jugement si l'un des signaux | SHA cités, dépendances ajoutées / retirées explicites, décisions M-n | seuil « macro » (§ 4.3) atteint → Fable **proposé** au mainteneur | feuille de route à jour |
| architect | Plan de la branche suivante | — | jugement | trois à cinq issues, ordre des commits, agent et circuit par tâche, critères d'acceptation | § 4.1 | plan complet |
| architect | Mise à jour de fin de branche : plusieurs annotations d'ADR et feuille de route | — | jugement (M68, C.6 (a) : troisième arrêt d'une fiche de routine à la limite de 40 tours sur une mission large, après `architect` le 16/10/2026 et `actuary` le 18/10/2026 ; le 20/10/2026, `architect` en routine, annotations des ADR 0011 et 0009 et feuille de route de fin de B4, relance ciblée, PR #51) | SHA cités, chaque annotation datée avec ses mesures marquées vérifiée / hypothèse / non vérifiée, renvois entre ADR, feuille de route et issues contrôlés | relance ciblée si une preuve manque | annotations et feuille de route rédigées |
| architect | Consignation du point d'étape au premier commit de la branche de travail (M688), et consignation de fin de branche | — | jugement (M974, D6 (a) du point d'étape après B60, 14/12/2026 : en B60, les deux consignations confiées à la fiche de routine, `b9efcb8` au premier commit et `fbc7e9e` en fin de branche, se sont arrêtées à la limite de tours et ont été finies par une relance ciblée ; écart déjà relevé en B39, M610, et en B53, M823 ; le plan d'une branche nomme `architect-approfondi` pour ces deux consignations) | SHA cités, décisions M-n consignées au § 4 de la feuille de route, annotations datées avec leurs mesures marquées vérifiée / hypothèse / non vérifiée | relance ciblée si une preuve manque | feuille de route (et annotations) rédigées |
| architect | Consignation en cours de branche d'une décision du mainteneur : une annotation d'ADR et la feuille de route | — | routine (M79, point d'étape du 20/10/2026 : les quatrième à sixième mises à jour de `claude/fiche-rapport`, une décision M70, M71 ou M72 chacune, ont été faites sur la fiche de routine, que la feuille de route nomme) | SHA cités, annotation datée avec ses mesures marquées vérifiée / hypothèse / non vérifiée, décision M-n consignée au § 4 de la feuille de route | plus d'une annotation d'ADR, ou mise à jour de fin de branche → ligne précédente (jugement) ; relance ciblée si une preuve manque | annotation et feuille de route rédigées |
| architect | Issue sensible : ADR, invariant de `CLAUDE.md` ou contrat partagé touché | § 4.2 | jugement | ADR et invariants cités, effet sur les contrats, branches touchées | § 4.1 ; sinon Fable **proposé** | avis rendu, ou décision du mainteneur |
| architect | Rédaction d'un ADR **d'architecture** (couches, invariants, contrats) | — | **Fable** (routage initial) | contexte, options écartées, conséquences | décision du mainteneur | ADR proposé |
| architect | Rédaction d'un ADR d'organisation (Git, processus, outillage) | — | jugement | idem | idem | idem |
| actuary, regulatory | Validation après audit, sans changement de résultat | — | routine | diff, rapport d'audit, verdict référencé | relance ciblée si une preuve manque | verdict |
| actuary, regulatory | Validation du diff de la documentation de fin de branche (règle 9 de `CLAUDE.md`), **y compris la validation d'une retouche de cette documentation** (corrections de la revue finale ou postérieures, revues sur leur diff) | — | jugement (M58, Q6 : la validation de toute la documentation de la PR #18 par la fiche de routine s'est arrêtée à la limite de 40 tours, relance ciblée du 18/10/2026 ; M79, point d'étape du 20/10/2026 : la revue des retouches `50897ad..63b4bc5` de la PR #68, seule consultation d'`actuary` en routine de la branche, s'est arrêtée à la même limite, relance ciblée) | diff de `docs/latex/` par issue, concordance code ↔ documentation vérifiée sur le code, chaque constat avec `fichier:ligne` | relance ciblée si une preuve manque | verdict |
| actuary, regulatory | Validation avec tableau avant / après (hors résultat final ou verdict) ; conformité à une source ; spécification ou plan | — | jugement | citation précise (texte, article, paragraphe) ou mesure exécutée ; chaque conclusion marquée vérifiée / hypothèse / non vérifiée | § 4.1 ; deux lectures → § 4.4 | verdict, matrice ou plan complet |
| actuary | Examen de fond d'une annotation d'ADR ou d'un ADR rédigé par `architect` (critère de non-régression, contrat partagé) | — | jugement (M610, D9 (a), 27/11/2026 : mission rencontrée en B39, examen de l'annotation du 26/11/2026 de l'ADR 0009 par `actuary-approfondi`, sous Fable sur accord du mainteneur, consultation 2/3 de la branche, M606) | constats numérotés, avec une mesure exécutée ou une citation par point | désaccord avec `architect` → § 4.1.2 | avis rendu |
| actuary | Remesure d'avis antérieurs sur un nouvel état du code, avant le code (réserve d'une décision) | — | jugement (M610, D9 (a), 27/11/2026 : B39, étape (0′), remesure des avis du 15/11/2026 sur `148893c` sous la réserve de D11 (a), M604 ; limite de 80 tours atteinte, relance ciblée, M606) | chaque mesure refaite, avec le SHA de l'état mesuré, et les bornes de la réserve confrontées | relance ciblée | remesure complète |
| actuary, regulatory | Nouvelle approche, méthode nouvelle | au moins deux options sans preuve qui départage | jugement | options, apport de chacune, références retrouvées | **arbitrage du mainteneur** ; Fable seulement à sa demande ou par § 4.1 | options décrites |
| tous | Changement d'un résultat final ou d'un verdict | tableau avant / après | jugement | tableau avant / après, lignes expliquées | Fable **seulement sur décision du mainteneur** | visa du mainteneur |

Mission absente de la matrice (par exemple révision globale, relecture d'une PR, revue de fond avant livraison) : jugement par défaut ; la session principale propose de l'ajouter à la matrice au point d'étape suivant.

## 4. Critères

### 4.1 Fable sans demander au mainteneur (liste fermée)

1. **Échec documenté d'Opus `high`** : après la consultation en jugement (et, s'il y a lieu, la relance ciblée), la preuve attendue manque encore **et** le blocage est de raisonnement — ni une information manquante, ni une exploration interrompue (§ 5.1).
2. **Désaccord entre agents** : expert contre `audit`, deux experts entre eux, ou un avis rendu par un agent qui contredit un ADR accepté alors que la question ne porte pas sur cet ADR (une issue ou une consultation qui propose de le modifier est une issue sensible, § 4.2 : Opus `high` d'abord, ADR 0001, décision 3). Fable **instruit** le désaccord, par une consultation neuve de la fiche `-approfondi` du rôle dont relève la question (le fond à `actuary`, la forme du code et les ADR à `architect`), avec le dossier (§ 5.4) ; la décision reste au mainteneur quand `CLAUDE.md` la lui réserve.
3. **Rédaction d'un ADR d'architecture** (routage initial, § 3).

Tout autre usage de Fable est **proposé** au mainteneur (un message, réponse oui / non), qui peut aussi le demander d'office.

### 4.2 Issue sensible (revue plus forte, même pour une seule issue)

- un ADR accepté ou un invariant de `CLAUDE.md`, « Architecture », est contredit ou modifié ;
- un **contrat partagé** change : la signature de `construire_table()`, le catalogue des rôles et les recettes d'exposition, le format du plan et de la fiche de construction, l'objet résultat lu par l'application et le rapport figé, l'objet surface de mortalité, le format des tables de référence embarquées et de leurs fichiers de provenance, le format des jeux simulés, le critère de non-régression ;
- un résultat final ou un verdict change (Fable sur décision du mainteneur seulement).

Le nombre d'issues d'un lot n'est qu'un complément : un gros lot fait passer en jugement, il ne déclenche jamais Fable à lui seul ; une issue unique à fort impact est sensible quel que soit le lot.

### 4.3 Seuil « macro » du point d'étape (Fable proposé au mainteneur)

Un nouvel ADR d'architecture, ou le remplacement d'un ADR, est proposé ; **ou**, selon leur importance, au-dessus des seuils suivants :
- un seul module du package dont les dépendances changent, ou un contrat partagé du § 4.2 touché ;
- au moins deux branches suivantes redécoupées ou réordonnées ;
- un jalon dont le contenu change.

Sous le seuil : jugement, sans question au mainteneur.

### 4.4 Ni Fable ni effort : obtenir une information ou une preuve

- **Deux lectures d'une source** : vérifier d'abord qu'il ne s'agit pas d'un problème de documentation (version erronée, texte inaccessible, extraction défectueuse) ; si oui, obtenir la bonne source. Si les deux lectures subsistent, l'expert les décrit et le mainteneur tranche (`CLAUDE.md`) : Fable n'est pas requis.
- **Issue insuffisamment décrite** : question au mainteneur (libellé `needs-info`), pas d'escalade.
- **Source non retrouvée** par l'agent : décision du mainteneur, même si l'agent se dit sûr.
- **Question qu'aucun test ni aucune source ne tranche** : d'abord chercher la mesure ou la source ; si le blocage est de raisonnement, Fable est **proposé**.

## 5. Transitions, plafonds et arrêts

### 5.1 Cinq actions, choisies selon la nature du blocage

| Blocage constaté dans le retour | Action | Forme |
|---|---|---|
| statut `complet` sans les preuves prévues, retour marqué partiel par Claude Code (plafond de tours `maxTurns` atteint), ou retour sans bloc « Retour » | **relance ciblée** | reprise du même agent (`SendMessage`), contexte conservé, même fiche ; statut requalifié `partiel` |
| exploration incomplète (lectures non faites, périmètre non couvert) ou blocage de raisonnement, en routine | **hausse d'effort** | consultation neuve de la fiche `-approfondi`, avec le dossier (§ 5.4) |
| exploration incomplète en jugement | **relance ciblée** | reprise du même agent (`SendMessage`), même fiche ; ensuite arrêt (§ 5.2) |
| blocage de raisonnement en jugement, ou critère du § 4.1 | **changement de modèle** | consultation neuve de la fiche `-approfondi` avec `model: "fable"`, avec le dossier |
| information, source ou mesure manquante | **obtenir l'information ou la preuve** | lancer la mesure, retrouver la source, ou demander au mainteneur |
| décision réservée (visa, deux lectures, approche, source non retrouvée, Fable proposé) | **décision humaine** | question au mainteneur, avec les rapports |

Ordre selon la nature du blocage : information → preuve ; exploration → effort ; raisonnement → effort en routine, puis modèle en jugement. Pas de palier Opus `high` imposé avant Fable quand un critère du § 4.1 est présent d'emblée : § 4.1.3 (ADR d'architecture) dès le départ, § 4.1.2 (désaccord) dès qu'il est constaté, même entre consultations de routine.

### 5.2 Plafonds

- **Par question** : au plus une relance ciblée, une hausse d'effort et une consultation Fable ; ensuite arrêt et compte rendu au mainteneur, statut `revue requise` ; l'accord du mainteneur lève le plafond (§ 5.5).
- **Par branche de travail** : au-delà de **3 consultations Fable** (ADR compris), accord du mainteneur avant chaque nouvelle consultation. Dans une vague autorisée (ADR 0013), le plafond vaut **par branche** de la vague, sans report ni mise en commun entre branches ; chaque PR tient son compteur.
- **Par consultation** : `maxTurns` de la fiche (40 ou 80). Ce plafond borne les tours, **pas les tokens** ; une réponse courte ne borne pas le raisonnement.

### 5.3 Modèle indisponible, plafond atteint

Arrêt et question au mainteneur : attendre, ou accepter une consultation Opus `high` dont l'avis porte la mention « rendu sans Fable, à revoir ». Jamais de remplacement silencieux : la session principale compare le modèle servi, relevé par le journal (§ 7), au modèle demandé, qu'elle note dans la ligne d'escalade de la PR (le journal ne voit pas le `model` passé à l'appel).

### 5.4 Dossier d'escalade

Une consultation neuve (hausse d'effort ou changement de modèle) reçoit un dossier court, et non une nouvelle revue globale :

```
Question résiduelle :
Contraintes (ADR, invariants, décisions M-n) :
Conclusions établies (avec leurs preuves) :
Sources et fichiers utiles (chemins, articles) :
Tentatives et résultats (fiche, modèle, statut, ce qui a manqué) :
Contradictions :
Preuve attendue pour conclure :
```

### 5.5 Priorité entre règles

1. `CLAUDE.md` (visa, décisions réservées au mainteneur, deux lectures d'une source) ;
2. indisponibilité d'un modèle ou plafond atteint (§ 5.2, § 5.3) : arrêt et question au mainteneur ; son accord lève le plafond ;
3. décisions explicites du mainteneur ;
4. critères du § 4.1 ;
5. jugement de la session principale, appuyé sur les signaux du § 3.

Un signal auto-déclaré (difficulté ressentie, note de confiance) complète l'analyse sans la remplacer.

## 6. Retour structuré des agents

Chaque consultation se termine par un bloc « Retour » (fiches `architect` et `actuary`, section « Retour ») : statut (`complet`, `partiel`, `revue requise`), résultat, preuves (chaque conclusion vérifiée / hypothèse / non vérifiée), informations manquantes, décisions non résolues, critères déclenchés (§ 4), prochaine action recommandée. `architect` y ajoute le tableau de couverture du lot et les dépendances modifiées. `complet` exige toutes les preuves prévues au § 3 ; sinon la session principale requalifie en `partiel` (§ 5.1).

## 7. Traçabilité

- **Journal local** : le hook `SubagentStop` (`.claude/hooks/journal_agents.sh`) ajoute une ligne JSON par sous-agent terminé (toutes fiches, pas seulement les consultations) à `.claude/journal-agents.jsonl` (non versionné) : date, agent, identifiant, modèles servis, nombre d'appels au modèle, contexte au dernier appel (tokens d'entrée, cache compris), durée. Une ligne **sans agent et sans appel** porte en plus une clé `diagnostic` (#74, `69a600d`) : le nom de l'événement reçu (`evenement`), trois booléens de présence, `agent_id`, `agent_transcript_path` et `meta_json` (fichier `.meta.json` attendu à côté du transcript), et, depuis #95, `transcript` (`"present"` ou `"absent"` : existence du fichier de transcript lui-même **au moment du hook**, le transcript étant écrit de façon asynchrone ; « absent » aussi quand aucun chemin n'est connu), sans aucun contenu (ni prompt, ni texte, ni chemin) ; les autres lignes gardent leur format, et une ligne sans agent qui a des appels ne porte pas la clé (le bilan l'affiche « ? » elle aussi). Il ne mesure ni l'effort (non exposé) ni les tokens de sortie (non fiables dans le transcript). Le transcript est écrit de façon asynchrone et peut ne pas contenir les derniers messages quand le hook s'exécute : appels et contexte au dernier appel sont des minorants possibles. En session cloud, il disparaît avec le conteneur : avant la fin d'une telle session, la session principale colle la sortie de `bash .claude/outils/bilan_journal.sh`, bornée comme le dit la puce « Bilan », dans un commentaire de la PR de la branche de travail. Ce relevé est **obligatoire** avant la fin de **chaque** session cloud, qu'elle ait ou non consulté un agent (case du modèle de PR, `.github/pull_request_template.md` ; M68, C.6 (c)) : aucun bilan n'a été collé dans les PR #12, #18 et #51, si bien que les points d'étape des 19 et 20/10/2026 n'ont pu mesurer ni les modèles servis ni les appels.
- **Bilan** : `bash .claude/outils/bilan_journal.sh` agrège le journal par agent et par modèle. Une reprise (`SendMessage`) ajoute pour le même sous-agent une ligne cumulative (appels, durée attente comprise) : le bilan ne garde que la dernière et compte les reprises. Les lignes dont `diagnostic.transcript` vaut `"absent"` (événements `SubagentStop` sans transcript : #95) ne sont pas des agents du projet : le bilan les exclut du tableau et les compte à part, dans une ligne de pied (« evenements SubagentStop sans transcript au moment du hook (hors tableau) : N ») ; « ? » ne désigne plus que les lignes sans agent dont le transcript est présent, ou dont la clé `transcript` est absente de la ligne (journaux antérieurs à #95, non reclassés). **Bornage** (M613, D4 (a), 28/11/2026) : le bilan collé dans la PR d'une branche est borné à la période de la branche, `bash .claude/outils/bilan_journal.sh --depuis <date et heure UTC de création de la branche>` (option de #95 et #153), la commande exacte étant citée au-dessus de la sortie. Les consultations faites hors branche avant cette date (consignation préparatoire, lecture hors code, entre la fusion précédente et la création de la branche) ont un bilan à part, relevé **juste avant** la création de la branche (`--depuis <date et heure UTC de la fusion précédente>`) et collé sous un titre distinct, en tête du corps de la PR ; leurs lignes restent au § 5 de `docs/feuille-de-route.md`. Ce relevé est fait à chaque point d'étape, même s'il est vide, dans la session (le conteneur) qui a porté les consultations ; relevé dans un autre conteneur, il ne mesure que celui-ci, et sa sortie est notée comme telle (M986, 15/12/2026, amendée par M1064, 17/12/2026). Le script n'a pas de borne de fin : un bilan hors branche relevé après la création de la branche compterait aussi les agents de la branche. Depuis M688 (04/12/2026 ; D5 (a)), le point d'étape est le premier commit de la branche de travail ; depuis M1064 (17/12/2026 ; D17 (a) du point d'étape après B64), la session **crée la branche locale avant de lancer la consultation du point d'étape** : cette consultation est imputée à la branche, tombe dans son bilan (`--depuis` la date et l'heure de création de la branche locale) et ses lignes vont au corps de sa PR ; le bilan hors branche et le § 5 de `docs/feuille-de-route.md` ne valent plus que pour les consultations faites avant la création de la branche (précédent : écart (vi) de B64, consultation du point d'étape comptée hors branche). Avant la sortie du brouillon, `bash .claude/outils/controle_bilan_journal.sh <numéro de PR>` vérifie que le bilan est bien collé : commande `bilan_journal.sh --depuis` suivie d'une date réelle (la ligne du modèle de PR ne compte pas) et sortie du bilan, dans un même texte, corps ou commentaire (#501 ; précédent : PR #493 fusionnée sans bilan, M823) ; témoins : `bash .claude/outils/controle_bilan_journal_temoins.sh`. Ensuite, `bash .claude/outils/controle_escalades.sh <numéro de PR>` confronte la section « Escalades, relances et arrêts » au bilan collé : chaque agent d'un bilan de la PR (bilan de la branche et bilan hors branche) doit être nommé, comme mot entier, dans au moins une ligne de cette section, et un agent servi par Fable dans une ligne qui porte aussi « Fable » ; le nombre de lignes par agent est donné à côté du nombre de consultations, pour information ; le contrôle ne juge ni la mission ni le statut d'une ligne (#582 ; précédent : corps de la PR #567 arrêté à l'étape (4) de B63, quatrième branche de suite) ; témoins : `bash .claude/outils/controle_escalades_temoins.sh`. Une ligne du bilan qui ne se rattache à aucune mission consignée est signalée d'une ligne « mission non tracée » au format de la puce « Trace durable » (précédent : `general-purpose` du bilan de la PR #390, § 5 de `docs/feuille-de-route.md`, 28/11/2026).
- **Trace durable** : chaque escalade (hausse d'effort, Fable), relance ciblée ou arrêt est noté par la session principale dans la PR de la branche de travail, une ligne : `mission / fiche / modèle / critère déclenché / statut obtenu / suite`. La **mission** est le libellé de la ligne de la matrice (§ 3) dont relève la consultation (« mission absente de la matrice » le cas échéant), suivi de son objet (issue, étape du plan) ; la **fiche** est celle effectivement appelée (`architect` ou `architect-approfondi`, par exemple), le modèle étant celui demandé à l'appel (§ 5.3). Motif (M79, point d'étape du 20/10/2026) : la ligne « `architect`, `actuary` / fiche / limite de 40 tours atteinte » de la PR #68 ne disait ni la mission ni la fiche, et la calibration (§ 8) n'a pas pu attribuer les deux relances à une ligne de la matrice. Pour les agents de réalisation et de vérification (§ 10), la mission est la tâche (issue, étape du plan). **Agent hors projet** (fiche absente de `.claude/agents/`, par exemple `general-purpose`) : la PR de la branche de travail consigne sa mission (objet, étape du plan, livrable attendu) d'une ligne au même format, qu'il y ait ou non escalade, la fiche étant le type d'agent appelé ; un tel agent n'entre dans aucune ligne de la matrice (§ 3) (M610, D9 (a), 27/11/2026 ; précédent : transcripteurs `general-purpose` de B22, écart relevé au point d'étape du 15/11/2026, § 5 de `docs/feuille-de-route.md`). `/code-review` lance un agent hors projet : sa ligne au corps de la PR nomme la fiche `general-purpose` (M708, D5 (a) du point d'étape après B48, 04/12/2026). Hors de toute branche ouverte (point d'étape entre deux branches, par exemple), la ligne va dans la section « Escalades, relances et arrêts hors branche » de `docs/feuille-de-route.md`, et une consultation Fable faite hors branche compte pour la branche suivante (§ 5.2). Une consultation qui ne relève d'aucune branche alors qu'une ou plusieurs sont ouvertes (évaluation d'ensemble, consultation sur une issue hors périmètre) est **imputée à la branche nommée par le brief** de la consultation : la ligne va dans la PR de cette branche et la consultation Fable compte à son plafond (§ 5.2) ; un brief qui ne nomme pas de branche est complété par la session avant l'appel, explicitement, jamais par un choix par défaut (ADR 0013, point 5) (exemple : évaluation de la parallélisation du 05/11/2026, imputée à B12, M199).
- **Bloc-notes des agents** : tout brief d'un agent qui mesure sur une copie (`git archive`, clone isolé) ou écrit des scripts de travail lui assigne un sous-dossier propre du bloc-notes de la session, nommé par l'agent et la mission (par exemple `<bloc-notes>/audit_b62_revue_finale/`) ; l'agent n'écrit que là, et ne réutilise pas un script d'un autre sous-dossier sans le relire (M999 (c), 15/12/2026 ; précédent : en B62, des scripts de même nom écrits par plusieurs agents à la racine du bloc-notes partagé se sont écrasés, calibration (v) de la consignation de fin de B62).
- `/usage` (abonnement) attribue approximativement l'usage récent aux sous-agents (24 h ou 7 jours, poste courant seulement) ; l'export OpenTelemetry est l'autre source, que le modèle ne configure pas.

## 8. Calibration et retour arrière

- **Calibration** : après les dix premières consultations `architect` et `actuary` d'un projet, puis à chaque point d'étape d'`architect`, relire le bilan du journal (collé dans la PR, § 7 ; son absence est consignée comme écart au point d'étape) et les lignes d'escalade des PR : part des relances ciblées (fiches trop légères ?), escalades vers Fable et leur apport réel, contexte au dernier appel (lectures trop larges ?). Ajuster les seuils et efforts par un commit `claude:` motivé ; une réorientation durable s'annote dans l'ADR 0001.
- **Écarts de calibration relevés** (point d'étape après B39, 27/11/2026, M610, D9 (a)) : (1) la consignation de fin (10) de B39 a été confiée à la fiche de routine `architect` et s'est arrêtée à la limite de 40 tours, puis a été finie par une relance ciblée : c'est le cas que tranche déjà la ligne « Mise à jour de fin de branche » du § 3 (jugement, M68, C.6 (a)) ; écart d'application, pas de seuil à changer ; le plan de B40 nomme `architect-approfondi` pour sa consignation de fin ; (2) deux missions d'`actuary` de B39 n'avaient pas de ligne à la matrice (examen de fond de l'annotation d'un ADR, remesure d'avis antérieurs avant le code ; la seconde a atteint la limite de 80 tours) : lignes ajoutées au § 3 ; (3) la règle du § 7 sur les consultations hors branche n'a pas été suivie aux points d'étape après B29 à B38 (lignes aux corps des PR, pas au § 5 de `docs/feuille-de-route.md`) : ligne récapitulative au § 5 (D7 (a)), règle reprise à partir du point d'étape après B39 ; amendement du § 7 à examiner au point d'étape suivant.
- **Retour au comportement antérieur** (Fable pour tout), sur décision du mainteneur : de préférence, annuler le commit de fusion de la PR qui a introduit la politique (`git revert -m 1 <sha>`), puis rétablir l'ADR 0001 (que l'annulation supprime) avec une annotation datée « Politique abandonnée le … » (ou `superseded by NNNN` si un nouvel ADR consigne le retour) ; dans un projet créé depuis le modèle, qui n'a pas ce commit, ou à défaut, à la main : remettre `model: fable` dans `architect.md`, `actuary.md` et `regulatory.md`, retirer `effort` et `maxTurns`, retirer `architect`, `actuary` et `regulatory` de `ROLES` dans `.claude/outils/fiches_jumelles.sh`, supprimer leurs fiches `-approfondi`, retirer de `CLAUDE.md` le paragraphe « Routage du modèle et de l'effort », et annoter l'ADR 0001.

## 9. Adapter la politique à un projet

Emplacements réellement lus :

| Emplacement | Ce qu'on y adapte |
|---|---|
| `docs/agents/routage.md` (ce fichier) | matrice (§ 3), seuils et contrats partagés (§ 4.2, § 4.3), plafonds (§ 5.2) |
| frontmatter de `architect.md`, `actuary.md` et `regulatory.md` | effort et `maxTurns` de routine ; le script reprend leur modèle, leurs outils, leur fenêtre d'auto-compaction et leur corps dans les fiches `-approfondi` |
| `.claude/outils/fiches_jumelles.sh`, variables `ROLES`, `EFFORT_APPROFONDI`, `TOURS_APPROFONDI`, fonction `parametres` | rôles dédoublés (experts supplémentaires), effort et plafond de jugement ; paramètres propres à un rôle (`coder-approfondi`, § 10) |
| frontmatter de `coder.md`, `audit.md`, `docwriter.md`, `app-review.md` | modèle et effort des agents de réalisation et de vérification (§ 10) |
| `.claude/settings.json`, clé `autoCompactWindow` | fenêtre d'auto-compaction de toutes les sessions du dépôt (M729) ; une fenêtre enregistrée par `/autocompact` pour un modèle l'emporte sur elle dans le même fichier ; articulation avec le champ `autoCompactWindow` des fiches (M728) non documentée, non mesurée |
| `CLAUDE.md`, « Sous-agents » | renvoi à ce fichier ; règles qui priment (§ 5.5, rang 1) ; liste du § 4.1, plafonds du § 5.2 et règles du § 10, recopiés : à tenir identiques |

Ces critères s'articulent avec `CLAUDE.md` sans le remplacer : les décisions qu'il réserve au mainteneur restent les siennes quel que soit le modèle. Vérification : `bash .claude/outils/fiches_jumelles.sh --verifier` (CI), puis, dans une session neuve (§ 2), une consultation de chaque fiche suivie de `bash .claude/outils/bilan_journal.sh` pour lire le modèle servi.

Exemple d'adaptation (projet de calcul réglementaire) : contrats partagés = table des paramètres réglementaires et format d'entrée ; seuil « macro » = une couche de calcul touchée suffit ; un deuxième expert `regulatory` ajouté à `ROLES` ; validation après audit en jugement, parce qu'un écart de conformité y coûte plus qu'une consultation Opus `high`.

## 10. Agents de réalisation et de vérification

Décision : ADR 0010 (reprise de l'ADR 0002 du dépôt modèle). Le modèle et l'effort sont fixés par la fiche ; la session choisit seulement entre `coder` et `coder-approfondi`, et passe l'effort `high` dans deux cas.

| Fiche | Modèle | Effort | Emploi |
|---|---|---|---|
| `coder` | `sonnet` | `high` | par défaut |
| `coder-approfondi` | `opus` | `medium` (`high` à l'appel, sur accord du mainteneur) | d'office en circuits 1 et 2 ; ailleurs sur accord du mainteneur |
| `audit` | `opus` | `medium` (`high` à l'appel pour la revue finale complète, règle 10) | — |
| `docwriter` | `opus` | `medium` | — |
| `app-review` | `sonnet` | `high` | — |

- **`coder-approfondi`** : même corps et mêmes outils que `coder`, générée par `bash .claude/outils/fiches_jumelles.sh` (fonction `parametres` : modèle Opus, effort `medium`, sans plafond de tours propre : celui de `coder.md`, aucun aujourd'hui) ; ne jamais la modifier à la main.
- **D'office** : en circuits 1 et 2 de `CLAUDE.md` (évolution de fond, correction de conformité), chaque appel de `coder`, reprises comprises, va à `coder-approfondi`.
- **Sur accord du mainteneur** (un message, réponse oui / non ; pas de plafond chiffré, chaque emploi est validé) : la session propose `coder-approfondi` pour une tâche de codage longue ou complexe — par exemple plusieurs modules du package ou un contrat partagé (§ 4.2) touchés, un refactoring étendu, un algorithme à concevoir — ou pour reprendre une issue de circuit 3 finie en `arrete` parce que `coder` n'a pas corrigé les constats après la reprise. Un arrêt pour une autre raison (question pour `actuary` ou `regulatory`, visa, contradiction entre vérificateurs) suit `CLAUDE.md`, sans changement de fiche. L'effort `high` (paramètre `effort` de l'appel) se propose de même, en le motivant.
- **Workflow `circuit-technique`** (circuit 3) : `coder` par défaut ; le mainteneur, qui seul lance le workflow, y confie l'issue à `coder-approfondi` par l'option `--approfondi` (`--approfondi=high` pour l'effort `high`) : la donner vaut accord. Le rapport du workflow indique la fiche employée ; une option mal formée arrête le workflow. Les étapes mécaniques (état du dépôt, batteries) restent sur `audit` en effort `low`. Pour relancer avec `--approfondi` une issue finie en `arrete`, l'arbre de travail doit être propre (le workflow le vérifie au lancement) : la session sauvegarde d'abord hors du dépôt le travail du premier passage (`git diff` et les fichiers non suivis listés au rapport), puis, avec l'accord du mainteneur, remet l'arbre à la tête de lancement ; à défaut, elle reprend l'issue hors workflow (`coder-approfondi` sur l'arbre en l'état, puis `audit` léger).
- **`docwriter`, passage unique de fin de branche** (règle 9 de `CLAUDE.md`) : une consultation par issue, l'une après l'autre, sur l'état final du code ; chacune rend le commit `docs:` de son issue et part de la surface d'impact documentaire listée par `coder`. Le passage reste unique : aucune consultation de `docwriter` avant la fin de branche, hors exceptions de la règle 9. Motif (M356, point d'étape du 09/11/2026) : en B15, une seule consultation pour cinq issues a demandé six reprises et atteint 516 272 tokens de contexte au dernier appel (bilan du journal, https://github.com/Gerard-Garey/outil_tables/pull/188#issuecomment-6745810123).
- **Trace** : chaque emploi de `coder-approfondi` hors circuits 1 et 2, et chaque passage de `coder-approfondi` à l'effort `high`, est noté d'une ligne dans la PR : `mission / fiche / modèle / critère déclenché / statut obtenu / suite` (§ 7 ; mission = la tâche, M79).
- **Motifs** : `coder` exécute des tâches délimitées par un plan ou une issue, et ses erreurs sont rattrapées par les batteries et par `audit` ; le fond et les tâches longues ou complexes gardent Opus ; `audit`, dernier filet, et `docwriter`, dont le livrable est relu par des tiers (actuaire certificateur, ACPR), restent sur Opus. Fixer l'effort dans chaque fiche évite qu'une session lancée en effort élevé y entraîne tous les agents.
- **Calibration** : comme au § 8, à chaque point d'étape d'`architect` : modèles servis (journal, § 7), reprises et arrêts du workflow, constats trouvés en revue finale complète, emplois de `coder-approfondi` notés dans les PR.
- **Retour arrière** : de préférence, annuler le commit de fusion de la PR qui a introduit l'ADR 0010 (`git revert -m 1 <sha>`). À la main : dans `coder.md`, remettre `model: opus` et retirer `effort`, la mention « Fiche de routine » et la consigne de périmètre ; retirer `effort` d'`audit.md`, `docwriter.md` et `app-review.md` (l'effort redevient celui de la session) ; retirer `coder` de `ROLES` et son cas de `parametres`, supprimer `coder-approfondi.md` et l'option `--approfondi` du workflow ; dans `CLAUDE.md`, retirer le paragraphe « Modèle et effort des agents de réalisation et de vérification », rétablir le principe 8 et le décompte des fiches (dix) ; dans ce document, retirer ce § 10 et ses renvois (titre, introduction, § 2, § 8, § 9) ; retirer les entrées de `CONTEXT.md` et du README, et la mention de `coder-approfondi` du modèle de PR ; annoter les ADR 0001 et 0010. Un retour partiel (par exemple `coder` seul sur Opus) garde les efforts fixés des autres fiches.
