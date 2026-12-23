---
status: accepted
date: 2026-12-22
---

# Revue de version : toute version achevée est relue en entier, fond puis code, et ses décisions structurantes réexaminées, avant le cadrage de la version suivante

*Repris de l'ADR 0005 du dépôt modèle (PR #13).* Copie du texte du modèle (`Gerard-Garey/Modele_vibe_code`, fusion `227cf59`), sur instruction du mainteneur du 23/12/2026. Seuls les numéros d'ADR sont adaptés : 0005, 0002 et 0004 du modèle sont ici 0026, 0010 et 0021 ; 0001 est inchangé. `expert` s'y lit « `actuary` et `regulatory` », chacun dans son domaine ; « PR #13 » et « la session de rédaction » sont celles du modèle.

## Contexte

Un projet de long terme n'enchaîne pas une centaine de branches sans atteindre un jalon exploitable : il procède par versions, la première étant déjà exploitable sur un périmètre restreint. Tous les projets ne le font pas. Jusqu'ici, une version achevée était suivie directement du cadrage de la suivante.

Les relectures existantes portent sur une branche (audit léger, revue finale complète : règle 10 de `CLAUDE.md`) ou précèdent une livraison (« Revues périodiques »). Aucune ne remet en cause les choix faits pendant la version, par les agents ou par le mainteneur : « parfois le mainteneur a pu faire un choix sans y réfléchir pleinement, il faut donc le rechallenger ». Le mainteneur veut intercaler une relecture complète, « pour partir d'une version propre ». Elle « ne doit pas être énorme » : beaucoup de constats signalent un travail mal fait, qui appelle un plan de correction, puis une nouvelle revue.

Aucune mesure n'appuie la décision : elle vient de la pratique du mainteneur dans les projets dérivés du modèle. Seul le mécanisme a été regardé, dans la session de rédaction :

- `claude --version` → `2.1.356 (Claude Code)` ;
- le schéma de l'outil `Agent` y déclare le paramètre `effort` avec les valeurs `low`, `medium`, `high`, `xhigh`, `max` ;
- sonde, appel de la fiche `audit` avec `effort: "xhigh"` : appel accepté, l'agent a rendu la main normalement ; le journal local (`.claude/journal-agents.jsonl`, hook `SubagentStop`) relève le modèle servi `claude-opus-5-6` ; l'effort appliqué n'y est pas observable.

## Décision

Arrêtée par le mainteneur le 22 décembre 2026, en entretien (vingt questions, skill `grilling`, puis confirmation d'un résumé), puis par deux questions complémentaires posées le même jour, après la rédaction d'une première version de cet ADR (portée du point 7 ; point 23), et par quatre questions de dernière minute, le même jour, après la sortie du brouillon de la PR #13 (points 24 à 26 ; correction de la définition de l'audit de version, dans la fiche `audit` et `CONTEXT.md`).

**Cadre**

1. **Nom** : « revue de version », menée sur une branche « de revue de version ».
2. **Déclaration** : la feuille de route gagne une section « Versions ». Vide ou « sans objet », la règle ne s'applique pas.
3. **Lancement** : `architect` inscrit la revue au point d'étape qui suit la dernière branche de la version ; la session ne l'ouvre que sur commande explicite du mainteneur. Aucun cadrage de la version suivante d'ici là.
4. **Constat de version** : terme nouveau du glossaire, pour chaque point que la revue soumet au mainteneur par sa propre question (point 15), de nature « défaut » (bloquant ou majeur) ou « décision à reconfirmer ». Le « constat » des audits de branche garde sa définition.

**Relecteurs et réglages**

5. **Inventaire** des décisions structurantes, par `expert-approfondi` en effort `high` (sa fiche) et par `coder-approfondi`, sur Opus, en effort `high`. La règle vaut accord permanent du mainteneur pour ce second réglage.
6. **Relecture de fond**, en effort `xhigh` : les experts pour le fond, `architect-approfondi` pour les décisions d'architecture et d'organisation, aux mêmes règles. La documentation de fond y est lue comme la théorie de la version.
7. **Fable** : proposé par la session à chaque revue de version, après l'inventaire ; le mainteneur décide. La question annonce l'effort `xhigh`. Une seule réponse vaut pour toute la relecture de fond de la revue (consultations des experts et d'`architect`, leurs relances, compléments que le mainteneur demande en séance), hors du plafond de trois consultations Fable par branche. Les autres consultations de la branche (spécification et validation d'une correction, ADR, feuille de route, plan de correction) suivent `docs/agents/routage.md`, plafond compris.
8. **Audit de version** : `audit` relit le code et les tests, et leur concordance avec la documentation, en effort `xhigh`, sur Opus, jamais sur Fable.
9. **Interface** : `app-review` la relit en entier si le projet en a une, avec le réglage de sa fiche (Sonnet, effort `high`).
10. **`docwriter`** ne relit pas : il applique les corrections.

**Séquence**

11. **Deux séances** : le mainteneur tranche d'abord les constats des experts et d'`architect` ; `audit` relit ensuite le code contre la théorie arrêtée ; une seconde séance porte sur ses constats.
12. **Corriger, puis auditer** : les corrections de fond décidées en première séance sont réalisées avant l'audit de version, qui voit l'état final.
13. **Corrections sur la branche de revue** quand elles sont peu nombreuses ; sa fusion clôt la version.
14. **Revue finale complète** (règle 10) : sur cette branche, elle porte sur ce qui suit l'audit de version ; sans correction après lui, il en tient lieu.

**Séances**

15. **Une question par constat de version**, jamais de regroupement : un constat à la fois pour les plus importants, des tours de quatre au plus pour les autres.
16. **Importance** (haute ou normale) classée par le relecteur.
17. **Défauts mineurs** : hors des constats de version, dans une liste à part, avec une seule question en fin de séance (les corriger sur la branche, en faire des issues, les laisser).

**Seuil**

18. **Plus de dix défauts** (bloquants et majeurs), cumulés sur les deux séances, appellent un plan de correction, puis une nouvelle revue de version. Les décisions à reconfirmer et les défauts mineurs ne comptent pas. Valeur de départ, que chaque projet adapte.
19. **Seuil atteint dès la première séance** : `audit` ne relit pas ; il relira dans la nouvelle revue.

**Traces et forme**

20. **Fichier temporaire** `docs/revue-de-version.md`, commité sur la branche (inventaire, constats, décisions), retiré par un commit avant le handoff de fin de branche. Ce qui dure va dans la feuille de route (M-n), les ADR et les issues.
21. **Clôture** notée dans la seule feuille de route : version close, PR, SHA de fusion.
22. **Forme** : le présent ADR, une règle courte dans `CLAUDE.md`, le détail dans `docs/agents/revue-de-version.md`. Pas de workflow.

**Désaccord entre relecteurs**

23. **Avis contraires de deux relecteurs** sur une même décision : portés en séance, dans un seul constat de version qui expose les deux avis. Le mainteneur tranche, ou répond « à instruire » ; aucune consultation Fable ne part sans lui. Dérogation à l'ADR 0001, limitée à la revue de version.

**Précisions de dernière minute**

24. **Documentation de fond corrigée en fin de branche** : une correction de documentation de fond décidée en première séance attend le passage unique de `docwriter` (règle 9, inchangée). Entre-temps, l'audit de version lit la décision notée dans le fichier. Cela précise le point 12 : `audit` voit l'état final du code, et la décision tient lieu du texte non encore corrigé. Ce texte, écrit après l'audit, est relu par la revue finale complète (point 14).
25. **Plan de correction refusé** : il n'est reproposé que si la seconde séance ajoute des défauts.
26. **Alerte sur les corrections retenues** : quand les défauts à corriger et les décisions renversées, ensemble, dépassent dix, la session le signale au mainteneur à la fin de la séance et lui demande s'il veut un plan de correction. Rien n'est automatique, et les décisions renversées ne comptent toujours pas dans le seuil du point 18. Valeur de départ, que chaque projet adapte.

**Mise en œuvre choisie par la session, non soumise au mainteneur** (modifiable sans rouvrir les points 1 à 26) :

- a. les inventaires sont menés séparément, puis réunis sans tri par la session, qui attribue chaque décision à un relecteur ;
- b. chaque correction retenue devient une issue ; la décision prise en séance vaut accord pour la créer ;
- c. la branche se nomme `claude/revue-version-<N>`, suffixée `-2`, `-3`… pour une nouvelle revue de la même version, dont le SHA de départ ne change pas ;
- d. une étape de CI n'admet `docs/revue-de-version.md` que sur une PR en brouillon (`CLAUDE.md`, principe 7 des workflows : tout contrôle mécanique est un script) ;
- e. au seuil, la session propose le plan de correction et le mainteneur décide ;
- f. la nouvelle revue qui suit un plan de correction est complète ;
- g. décompte du seuil (point 18) : un défaut relevé par plusieurs relecteurs compte une fois ; un défaut infirmé en séance ne compte pas ; un défaut reconnu compte, corrigé ou non ;
- h. une décision structurante confirmée, mais que l'inventaire donnait consignée « nulle part », est consignée à la clôture (ADR ou M-n) ;
- i. pour la version relue, la revue de version tient lieu de la revue de fond d'`expert` et de la relecture intégrale d'`app-review` avant livraison (`CLAUDE.md`, « Revues périodiques ») ; celle de `docwriter` reste due, puisqu'il ne relit pas ici (point 10) ;
- j. le point d'étape s'écrit dans la feuille de route au début de la branche qui s'ouvre, ou par un correctif rapide `docs:` ;
- k. à l'étape 6, toutes les autres corrections (code, tests, `docs/exigences.md`, règles du projet : `CLAUDE.md`, `CONTEXT.md`, `.claude`, `docs/agents`, `.github`) précèdent l'audit de version ; celles des ADR attendent l'étape 9, comme la documentation de fond (point 24), et `audit` lit de même la décision notée ;
- l. un constat réuni (défaut relevé par plusieurs relecteurs, ou avis contraires) garde la nature et l'importance les plus fortes données par les relecteurs ;
- m. une nouvelle revue de la même version reçoit le fichier de la revue précédente, relu dans l'historique git, pour ne pas relever de nouveau un défaut infirmé ni une décision déjà tranchée ;
- n. l'inventaire lit aussi les règles du projet (`CLAUDE.md`, `CONTEXT.md`, `.claude`, `docs/agents`, `.github`), où s'écrivent les décisions d'architecture et d'organisation. Pour la première version d'un projet créé depuis le modèle, il en prend le diff depuis le premier commit du projet : une règle héritée du modèle, comme un ADR hérité, n'y entre que si elle a été modifiée, pour que la revue reste mesurée ;
- o. alerte (point 26) : refusée à la première séance, elle ne revient après la seconde que si celle-ci ajoute des corrections retenues ; un plan décidé dès la première séance, après le seuil ou après l'alerte, suspend les étapes 6 à 8 (extension du point 19 à l'alerte, que le mainteneur n'a pas tranchée ; ligne ajoutée par la session).

## Options écartées

Les raisons sont celles affichées ou données pendant l'entretien ; « sans raison consignée » quand aucune n'a été notée. « Recommandée » signale une option que la session recommandait et que le mainteneur a écartée.

- **Nom** (point 1) : « branche finale », terme d'origine du mainteneur, trop proche de « revue finale complète » ; « relecture de version », sans raison consignée.
- **Glossaire** (point 4) : élargir « constat », ou deux termes sans terme commun : sans raison consignée.
- **Déclaration** (point 2) : passage À ADAPTER de `CLAUDE.md`, ou règle applicable à tout projet : sans raison consignée. Tous les projets ne procèdent pas par versions (contexte).
- **Ouverture d'office** de la revue (point 3) : elle coûte cher.
- **Experts seuls, ou architecture hors de la revue** (point 6) : aucun agent compétent ne contesterait les décisions d'architecture et d'organisation.
- **Périmètre** (points 9 et 10) : experts et `audit` seulement, ou `app-review` et `docwriter` tous deux relecteurs : sans raison consignée. La documentation de fond est déjà lue par les experts et par `audit`.
- **Une question sur Fable expert par expert** (point 7) : sans raison consignée.
- **Accord sur Fable étendu à toute la branche de revue** (point 7) : plus simple à retenir, mais nettement plus coûteux en Fable.
- **Fable instruit d'abord tout désaccord entre relecteurs**, comme le prévoit l'ADR 0001 (point 23) : une consultation Fable partirait sans le mainteneur, même s'il a choisi Opus pour la relecture ; elle compterait dans le plafond de trois par branche.
- **`coder-approfondi` en `medium`** à l'inventaire, sa fiche (point 5) : recommandée, écartée sans raison consignée.
- **`app-review` en `xhigh`, ou sur Opus en `xhigh`** (point 9) : sans raison consignée.
- **Une seule séance à la fin**, `audit` signalant les points de théorie contestés (point 11) : recommandée, écartée sans raison consignée.
- **Audit d'abord, toutes les corrections ensuite** (point 12) : `audit` ne verrait pas l'état final.
- **Toute correction sur des branches suivantes** (point 13) : sans raison consignée.
- **Relire tout le diff une seconde fois** en revue finale (point 14) : sans raison consignée ; l'audit de version vient de lire tout le code.
- **Rythme** (point 15) : un constat à la fois pour tous (recommandée), ou tours de quatre pour tous : remplacés par la réponse rédigée par le mainteneur, sans raison consignée.
- **Importance** (point 16) : critère fixe — défaut bloquant, résultat final, verdict, ADR, invariant — (recommandée), ou jugement de la session : écartés sans raison consignée.
- **Défauts mineurs** (point 17) : un constat chacun, ou correction d'office sans question : sans raison consignée.
- **Seuil** (point 18) : seuil sur les corrections retenues, au-delà d'une branche de travail (recommandée), jugement du mainteneur seul, ou cinq défauts : écartés sans raison consignée. Dix constats de toutes natures : une décision à reconfirmer est un produit normal de la revue.
- **`docwriter` avant l'audit de version**, avec un second passage en fin de branche si besoin (point 24) : ce serait une exception nouvelle à la règle 9.
- **Plan refusé** (point 25) : ne plus le reproposer, ou le reproposer toujours : sans raison consignée.
- **Décisions renversées** (point 26) : aucune règle, à revoir après la première revue réelle (recommandée), ou les faire compter dans le seuil : écartées sans raison consignée.
- **Audit malgré le seuil**, pour nourrir le plan (point 19) : le code va beaucoup changer.
- **Fichier jamais commité** (point 20) : une session cloud perd tout fichier non commité. **Fichier conservé dans `main`** comme procès-verbal : sans raison consignée.
- **Clôture** (point 21) : feuille de route et tag `vN` posé par le mainteneur (recommandée), ou tag posé par la session : écartés sans raison consignée.
- **Un workflow en plus** (point 22) : les séances et la question sur Fable sont des échanges avec le mainteneur.

## Rapport aux ADR acceptés

- **ADR 0001, décision 2** (« Fable en `high` ; `xhigh` ou `max` sur accord ») : complété. La réponse du mainteneur au point 7 est cet accord, donné une fois pour toute la relecture de fond ; c'est pourquoi la question annonce l'effort `xhigh`. S'y ajoute un usage que l'ADR 0001 ne prévoyait pas : la fiche `-approfondi` sur Opus en `xhigh`.
- **ADR 0001, décision 2**, cas du désaccord entre agents (« Fable instruit, le mainteneur tranche ») : **dérogation**, décidée par le mainteneur (point 23) et limitée à la revue de version. Il tranche toujours, mais Fable n'instruit plus d'office : la séance lui porte aussitôt les deux avis, et il peut demander une instruction. La règle vaut aux deux séances, quelle qu'ait été sa réponse sur Fable.
- **ADR 0001, décision 4** (au-delà de trois consultations Fable par branche, accord du mainteneur) : complété. L'accord est donné une fois pour la relecture de fond, et ces consultations n'entament pas le plafond de la branche.
- **ADR 0010, décision 3** (`audit` en `high` pour la revue finale complète) : complété. L'audit de version est une profondeur nouvelle, en `xhigh` ; la revue finale complète garde l'effort `high`, seule son étendue change sur une branche de revue de version (point 14).
- **ADR 0010, décision 2** (`coder-approfondi` hors circuits 1 et 2, et en `high`, avec l'accord du mainteneur « au cas par cas ») : **dérogation**, limitée à l'inventaire. Le point 5 y substitue un accord permanent ; la ligne de trace dans la PR reste due.
- **ADR 0021**, point 7 (sortie du brouillon une fois la CI verte, puis main rendue) : complété. La session attend en plus le passage de CI que relance la sortie du brouillon. Le reste est inchangé. Le retrait du fichier temporaire précède le commit du handoff, qui reste le dernier de la branche.

## Conséquences

- Fichiers :
  - `docs/agents/revue-de-version.md` (nouveau) : étapes, réglages, seuil, trames ;
  - `CLAUDE.md` : paragraphe « Revue de version », « Revues périodiques », règle 10, paragraphe sur le routage (exception au désaccord entre agents), paragraphe sur le modèle et l'effort des agents de réalisation et de vérification, puce de la feuille de route ;
  - `docs/agents/handoff.md`, « Sortir du brouillon », étape 5 : l'événement `ready_for_review` ajouté à la CI la relance à la sortie du brouillon ; la session attend ce second passage vert avant de rendre la main. Vaut pour toute branche de travail, pas seulement pour une revue de version ;
  - `docs/agents/routage.md` : § 1, § 2, § 3, § 4.1, § 5.2, § 5.3, § 9, § 10 ;
  - fiches `expert`, `architect`, `audit`, `coder`, `app-review`, et fiches `-approfondi` régénérées ;
  - `README.md`, `.github/pull_request_template.md`, `.github/workflows/ci.yml` ;
  - `docs/feuille-de-route.md` : section « Versions » ;
  - `CONTEXT.md` : termes de la revue de version ;
  - ADR 0001, 0010 et 0021 : annotation datée.
- Effet sur les résultats : aucun par l'ADR lui-même. Une revue de version peut en changer : tableau avant / après et visa restent dus, la décision prise en séance choisissant la correction sans viser le tableau.
- Une branche de revue de version fait exception au périmètre fermé d'avance (`CLAUDE.md`, « Git et GitHub ») : son périmètre se constitue en séance.
- Ce que l'ADR ne règle pas :
  - **procédure jamais exécutée** sur un projet : le seuil, le découpage des séances et les réglages sont des valeurs de départ, à revoir après la première revue réelle ;
  - **coût d'une relecture `xhigh` de toute une version** : rien ne le borne en tokens. Les 80 tours des fiches `-approfondi` bornent les tours seulement, et `audit` n'a pas de `maxTurns` ; les seuls freins sont la commande explicite du mainteneur (point 3) et l'arrêt au seuil (point 19) ;
  - **effort effectif non observable** au journal (`docs/agents/routage.md`, § 7) : seul le modèle servi l'est. Fable en `xhigh` n'a pas été essayé ;
  - **décisions renversées en grand nombre** : l'alerte du point 26 les signale, sans rien imposer. Si le mainteneur ne veut pas de plan, la branche de revue peut rester lourde. La valeur de dix n'a pas été éprouvée ;
  - **indépendance limitée des relecteurs** : `architect` et `expert` réexaminent des décisions que les mêmes fiches ont pu prendre ou rédiger, sur les mêmes modèles. Le contexte est neuf, les angles morts sont peut-être communs (hypothèse, non mesurée) ;
  - **projets déjà créés depuis le modèle** : la règle ne les atteint pas ; leur alignement se fait à la main, hors de ce dépôt.

Issues : aucune (branche `claude/revue-de-version`, ouverte sur instruction du mainteneur).

*Mention datée du 23 décembre 2026 (`architect-approfondi` ; `4aecb08`) — valeurs et précisions propres à ce projet.* Les seuils des points 18 et 26 sont confirmés à dix (M1179) ; la revue de version ne dispense pas de la matrice de conformité complète de `regulatory` avant livraison, que la précision i ne nommait pas (M1178) ; le premier commit de la branche de revue est le point d'étape d'`architect` (M688, précision j), le fichier `docs/revue-de-version.md` venant ensuite.
