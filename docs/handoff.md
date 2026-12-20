# Handoff — claude/solveurs-suites (20/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1ffba2d` (dernier commit avant celui-ci).
>
> **Batteries** (R 4.3.3, `LC_ALL=C.UTF-8`, hôte de la session, hors plateforme de référence), sur `1ffba2d` :
> - unitaires : 7632 tests, 0 échec ;
> - reproductibilité : 999 tests, 0 échec, 0 échec attendu ;
> - concordance `--strict` : 846 tests, 0 échec.
>
> **CI** : dernière exécution complète, sept contrôles en `success` sur `1989d5e` (*vérifié*, `gh api …/commits/1989d5e/check-runs`). Sur `1ffba2d` : en cours au relevé (six contrôles en `success`, « Batteries (R 4.3.3, C.UTF-8) » en cours) ; la poussée de ce handoff l'annule, la CI qui fait foi est celle du commit du handoff. Les `failure` de l'agrégateur sur `9d8e9cd` et `4e73fd6` viennent des annulations par poussée suivante (`cancel-in-progress`), non d'un échec de batterie.

## 1. Suite prévue

B68 (§ 1.71 de `docs/feuille-de-route.md`, PR brouillon #611) : étapes (0) à (5) faites, régénération (R) comprise. Restent, dans l'ordre :

1. **Validation du diff de la documentation par `actuary`** (règle 9 ; fiche de jugement, `docs/agents/routage.md` § 3), une fois, sur `1d97d05`, `039a89d`, `4e73fd6`, `1ffba2d`. Points que `docwriter` lui renvoie (non écrits ailleurs) :
   - #607 : « mention historique » de l'état antérieur (fiche du socle, « Confirmation au point rendu ») ; résumé des conditions (1) à (3) au catalogue de `CONSTANTES_POSITIONNEMENT` (« H = I sous l'algorithme de Fisher » couvre `glm_reference`, où I = J) ;
   - #610 : la mention écrit « E étant son « exposition au risque », temps d'observation (§ 2.3), soit l'exposition centrale E^c » ; la documentation (`sec:positionnement`, « Écart à la note II1291-12 ») présente cette identification comme une *lecture*, avec une seconde lecture E^i. Faut-il « lu comme » dans la mention (changement de texte du moteur, nouveau visa) ou le « soit » est-il acceptable ?
   - #608 : « critère à un côté, approximation au second ordre de λ²_J rapporté au seuil » ; borne de 4 seuils du jeu 437 justifiée par l'inégalité triangulaire en norme J, métrique en J(β̂) à l'ordre naturel ;
   - #609 : exemption `% citation : aucune` posée vers `doc_outil_tables.tex:37189` (« mention citée mot pour mot ») ; marqueurs ajoutés sur `lissage_echelle` et `positionnement_forme`, déjà citables avant #609.
   `regulatory` relit aussi le diff de #610 (texte de la note touché).
2. **Revue finale complète** (règle 10) du `git diff main...HEAD` par `audit` (effort `high`) et `/code-review`, sur une copie ; corrections revues sur leur diff.
3. **Consignation de fin** (7) par `architect-approfondi` : consigner **M1134 et M1135** au § 4 (pris en session, versés dans les commentaires 7887874184 de la PR #611 ; prochain numéro libre ensuite **M1136**), mettre à jour les lignes citées par `CONTEXT.md:70` (`R/positionnement.R:1021-1022` à `50551ef`, devenues `:1031` et `:1055` à `1ffba2d`, *vérifié* par `grep -n`), § 1.71 et tableau des branches.
4. **Handoff de fin** (8), puis contrôles (`controle_handoff.sh`, `controle_bilan_journal.sh 611`, `controle_escalades.sh 611`), CI verte, sortie du brouillon.

## 2. En cours, et pourquoi

Rien de non commité.

**Ce que les commits ne disent pas.**
- **Reprises et écarts de procédure** : la correction des deux libellés de #610 (reprise de `coder`) a été revue par `audit` *après* le commit `97d3d9c` (conforme) ; la reprise de #609 (limite ajoutée à l'en-tête du contrôle 7, commentaire seul) n'a été vérifiée que par la session, pas par `audit` : la revue finale la couvrira. Les libellés de `graines_admises.csv` corrigés selon le visa d'`actuary` ont été reportés par la session elle-même (texte du visa, mot pour mot), non par `coder`, la reprise unique étant épuisée.
- **#608, constat C1** : `coder` avait écrit la graine `600000L + 437L` pour faire taire `tests/controles/graines.R` ; corrigé en littéral `600437L` avec entrée A1 visée. À garder en mémoire pour la calibration (contournement d'un contrôle mécanique par un agent).
- **Spécification (β) #610** : chiffres « 1 175 et 1 248 » de la spécification = octets, non caractères (1125 et 1194 caractères).
- **Décompte de la reproductibilité** : 999 sous `C.UTF-8`, 998 ou 1000 selon la locale ou l'hôte (tests sautés hors UTF-8 ou hors Windows), sans lien avec le diff (mesures d'`audit`).
- **TeX Live** a été installé par apt dans le conteneur (paquets du job « Documentation » de `ci.yml`) ; une session suivante devra le réinstaller pour recompiler le PDF.
- Les scripts de mesure des agents (spécification, audits) sont dans le scratchpad de la session, éphémère. Rien n'est à garder hors de `tests/mesures/`.

## 3. En attente du mainteneur

- **Réserves de `coder` sur #609**, renvoyées par `audit` comme questions : (a) un `^` écrit seul est conservé par la normalisation (égal à `\^{}` ; LaTeX le refuse hors mode mathématique, donc pas de rendu faux silencieux) ; (b) l'inclusion d'un fragment est sans frontière de mot. Garder, ou durcir (issue) ?
- **Issues proposées par `docwriter`, non créées** (corps à rédiger d'après ces lignes, `> *Rédigé par l'agent docwriter (IA).*`, libellé `needs-triage`) :
  - historique des régénérations du chapitre de reproductibilité : les paragraphes « Étape (R) » s'arrêtent à (R2) de B66 ; R16 et R17 (B67, `e3e0bf0`) et R28 et R29 (B68, `c02f633`) n'y figurent pas ;
  - décompte « douze entrées visées » (libellé de T3 de `tests/unitaires/test_vocabulaire_rapport.R` et documentation, vers `doc_outil_tables.tex:39738`) : quinze depuis #588 et #589 (antérieur à B68) ;
  - contrôle 7 : admettre `MENTIONS_RAPPORT_PAR_ETAT_DE$contrat` dans les marqueurs (citations propres au contrat non contrôlables, dont la phrase « transpose » de #610).
- La question de #610 « soit E^c » / « lu comme » (rubrique 1) peut remonter au mainteneur si `actuary` propose de changer le texte du moteur.

## 4. Renvois

- **PR #611** : corps à jour (étapes et commits, résultats modifiés, escalades, bilan `--depuis 2026-12-20T12:53:37Z`) ; `controle_bilan_journal.sh 611` et `controle_escalades.sh 611` : statut 0 au relevé.
- **Commentaires de la PR #611** : spécification (0″) 7887586605 ; M1132, M1133 7887602145 ; relecture de `regulatory` et avis d'`actuary-approfondi` sur (β) 7887687876 (texte final de la mention) ; M1134, M1135 7887874184.
- **Commentaire d'amendement de #607** : 7887346005.
- **Régénération (R)** : exécution 50642298785, sur `97d3d9c`, commit `c02f633`.
- **Feuille de route** : § 1.71 ; § 4 jusqu'à M1133 (M1134, M1135 à consigner).
- **Issues** : au périmètre, à fermer par la fusion : #607, #610, #608, #609 ; hors périmètre : #605 (`claude/positionnement-derive`).
- **Handoff précédent** (fin de B67) : `660a98d`.

## 5. Skills, agents et workflows suggérés

- `actuary-approfondi` (validation du diff de la documentation, jugement) puis `regulatory` (diff de #610) ; si `actuary` demande un changement de texte du moteur, circuit 3 (`coder` → `audit`) et nouveau visa.
- `audit` à l'effort `high` et `/code-review` pour la revue finale complète.
- `architect-approfondi` pour la consignation de fin.
- Fable : 0/3 pour B68.
