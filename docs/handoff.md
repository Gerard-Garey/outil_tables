# Handoff — B49 `claude/lissage-quadratique-statuts` (05/12/2026, en cours de branche)

Le mainteneur a demandé cette passation en cours de branche : « termine 428, puis fait 436 et 426, puis rédige le handoff ». Elle suit la règle du handoff en fichier (`CLAUDE.md`, « Git et GitHub ») et remplace le handoff de B48.

## À lire d'abord : visas accordés a priori (exception)

Le 04/12/2026, le mainteneur a écrit : « Considère que tous les visas sont accordés a priori pour cette session. Il s'agit d'une exception et ils seront validés a posteriori lors de la prochaine session. » La feuille de route le consigne en M716. Les visas employés sous cette exception sont **non acquis** :

- **M717** : #428 et régénération (R) de R15, R18, R19 et R20 ;
- **M718** : #436 ;
- **M719** : constat de simulation (3′) de #426.

**Première tâche de la session suivante** : soumettre ces trois visas au mainteneur pour validation a posteriori, chacun sous un nouveau numéro M (prochain numéro libre : **M720**). Les tableaux avant / après sont aux messages de `375b672` et `0cf3a13`. L'exception ne vaut pas pour la session suivante : les visas de (4) à (7) suivent la règle ordinaire.

## État

- **Branche de travail** : `claude/lissage-quadratique-statuts` (B49), PR brouillon **#463**. La tête est le commit qui porte ce fichier.
- **Plan** (§ 1.52 de `docs/feuille-de-route.md` ; ordre #428, #436, #426, #427, M704) :
  - (0′) : fait ;
  - (1) #428 : fait ;
  - (2) #436 : fait ;
  - (R) : fait ;
  - (3′) #426 : fait, passage compris ;
  - (0″) et (3) : sans objet (aucun signal, M709) ;
  - (4) à (7) : **restent à faire**.
- **Décisions de la session** : M704 à M711 (point d'étape et (0′)) ; M712 à M719, consignées dans le commit qui porte ce fichier (D6 (a), titre de #426, 5000 jeux, S6, visas a priori).
- **Issues ouvertes** : 63, PR exclues (vérifié par `gh api`).

## Commits de la branche

| Étape | Commit | Objet |
|---|---|---|
| Point d'étape | `ae3b66d` | Point d'étape après B48, M700 à M703, plan proposé (§ 1.52) |
| D1 à D5 | `41e7c0c`, `bf759da` | Consignation de M704 à M708 ; `docs/agents/routage.md` § 7 (fiche `general-purpose` de `/code-review`) |
| (0′) | `3e30499` | M709 à M711 ; ADR 0017, point 5.9, annoté ; « Biais de lissage » dans `CONTEXT.md` |
| (1) #428 | `375b672` | Texte de statut `table_lissee/levier` (commentaire 7424983788) ; `EMPREINTE_CODE` passe de `f4d2ce36…` à `4695420701fa38b1a034c80c09a62d3e` |
| (2) #436 | `e77bc22` | Quatre gardes d'entrée dans `suites_bord_sans_deces()` ; test « W T6 bis » ; `EMPREINTE_CODE` `591a339fca7f5ff324a8b4b5b837e9c0` |
| (R) | `0cf3a13` | R15, R18, R19, R20 régénérées sur la CI (exécution 47447552132, artefact 15899608961) ; transition `#428` close |
| (3′) #426 | `3d3e1d5` | Outils, script (modes `prevision`, `essai`, `passage`), règle de lecture L0 à L5 et `PREVISION` commitées avant le passage ; test U1 à U6 ; plage de graines [22271200 ; 22301199] |
| Consignation | ce commit | M712 à M719 ; § 1, § 1.52, § 2, § 3, § 4 alignés ; ce fichier |

## Résultats

- **(R)** : seules quatre chaînes de statut changent, une par référence, sans aucune valeur numérique. Aucune table finale ni aucun verdict ne change. Les autres références sont identiques.
  - Empreintes « résultat » après la régénération : R15 `538fc5d6…`, R18 `315006d5…`, R19 `9646a843…`, R20 `fe8527ab…`.
- **Passage de (3′)** (commentaire 7429981025 de la PR #463) :
  - Exécution : arbre `3d3e1d5` propre, du 05/12/2026 00:25:31Z à 02:09:39Z, `rc = 0`. Bilan : 14 tests, 0 échec. 5000 jeux, tous à grille complète.
  - Contrôles : T4, zéro discordance ; aucune ligne L0.
  - Lecture :
    - L2 : 32 lignes sur 32 compatibles avec le biais de lissage attendu.
    - L3 : aucun signe contraire. On compte 9 surestimations et 10 sous-estimations, toutes de même signe que le biais attendu. 5 signes ne sont pas résolus, à cause de l'erreur Monte-Carlo (S2, S5 F 20). Sur les 8 lignes de QUAD (S7, S8), le biais attendu est nul (résultat exact).
    - L4 : effet de sélection constaté à l'âge 20, sauf en S3 où la moyenne des tables acceptées est inférieure ; non mesurable en S4, où aucune table n'est acceptée.
  - Statut : constat de simulation.
  - Le journal de 372 lignes était dans le bloc-notes de la session, qui est éphémère. Le passage se rejoue à l'identique (environ 1 h 45 sur un cœur) par `LC_ALL=C.UTF-8 Rscript tests/mesures/constat_biais_lissage_quadratique.R passage`, sur un arbre propre à `3d3e1d5` ou à un arbre où ces fichiers sont inchangés (MD5 du script `70352cfb…`, de l'aide `933f4634…`).
- **CI** : `3d3e1d5`, quatre jobs `success`. La CI du commit qui porte ce fichier est à constater.

## Étapes restantes (session suivante)

0. **Validation a posteriori** de M717 à M719 par le mainteneur (voir plus haut).
1. **(4) `docwriter`** (règle 9) : un seul passage, une consultation et un commit `docs:` par issue, dans l'ordre **#427, #428, #426**, puis #436 si sa surface d'impact documentaire n'est pas vide. #426 se documente en circuit 4, à partir de deux sources : la spécification du commentaire 7424997175 (§ 5) et le constat de (3′) (spécification 7425776614, passage 7429981025). Les surfaces d'impact sont aux messages des commits.
2. **(5)** Validation du diff de la documentation par `actuary-approfondi`.
3. **(6)** Revue finale complète (règle 10), sur une copie `git archive` ou un clone isolé : `audit` à l'effort `high`, puis `/code-review` (ligne de PR avec la fiche `general-purpose`, M708).
4. **(7)** Consignation de clôture par `architect`, puis handoff de fin de branche, puis sortie du brouillon, une fois la CI verte.

## Points ouverts pour le mainteneur

1. Validation a posteriori de M717 à M719.
2. **(iv)** #461 en tête de `claude/fermeture-suites`, avec le rattachement de #459 et #460 (texte `validation_unite_contrat`, commentaire 7423621904 sur #460).
3. **(v)** Questions Q1 à Q8 de #450, au plan de `claude/table-unique`.
4. Encore ouverts depuis les passations antérieures : #438 ; contre-vérification ELT de Denuit-Goderniaux (commentaire sur #5) ; issue proposée B de B47 (refus K2), si elle n'a pas été reprise.

## Escalades, relances et arrêts

- Le corps de la PR #463 porte une ligne par consultation et par reprise.
- **Reprise unique de `coder` sur #428** : constat bloquant B1, des littéraux UTF-8 bruts qui échouent sous la locale C. Corrigé par des échappements `\uXXXX`.
- **`coder-approfondi` d'office en circuit 1** pour (3′) (D6 (a), M712), effort `medium`. Une reprise unique a corrigé les constats C1 à C3, avec les libellés fixés par `actuary-approfondi`. `coder-approfondi` n'est jamais passé à `high`.
- **Fable** : 0/3.
- Le visa d'`actuary-approfondi` prévu pour (R) a été remplacé par l'accord a priori du mainteneur (M716, M717). C'est un écart au plan, consigné.

## Bilan du journal

`bash .claude/outils/bilan_journal.sh --depuis 2026-12-04T20:38:52Z`, relevé le 05/12/2026 avant la consignation d'`architect` :

```
agent                    modele(s) servi(s)               n reprises  appels    ctx moyen      ctx max duree moy
actuary                  claude-opus-5-5                  1        0      23        76312        76312      191s
actuary-approfondi       claude-opus-5-5                  3        1     140       165177       193608      781s
architect                claude-opus-5-5                  2        0      61       112614       119915      246s
architect-approfondi     claude-opus-5-5                  1        0      67       246677       246677      798s
audit                    claude-opus-5-5                  3        1      81        80471       121931      892s
coder                    claude-sonnet-5-5                3        0      74        60178        91715     1176s
coder-approfondi         claude-opus-5-5                  1        1      66       228423       228423     3010s
```

Le relevé ne compte pas la consignation d'`architect` du 05/12/2026. Il signale aussi 21 événements `SubagentStop` sans transcript au moment du hook.

## Repères

- Commits : auteur `Claude <noreply@anthropic.com>`.
- Règle de la locale C : dans les fichiers de test lus sous la locale C, écrire les littéraux non ASCII en `\uXXXX`.
- La batterie unitaire complète dure environ 13 à 16 minutes : la lancer en arrière-plan.
