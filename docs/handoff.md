# Handoff — claude/export-table-finale (16/12/2026, cours de branche, arrêt sur demande du mainteneur)

> *Rédigé par la session principale (IA).* État mesuré : code à `c50343b` ; parent de ce commit : `a21cf6e` (handoff précédent, seul `docs/handoff.md` modifié).
>
> **Batteries** sur `c50343b`, arbre de la session (`LC_ALL=C.UTF-8`) :
>
> | Batterie | Tests | Échecs |
> |---|---|---|
> | Unitaires | 7436 | 0 |
> | Reproductibilité | 955 | 0 |
> | Concordance `--strict` | 848 | 0 (13 échecs attendus : lignes #437 de `tests/concordance_attente.csv`, règle 9) |
>
> - Sous `LC_ALL=C`, batterie unitaire mesurée par `audit` sur une copie isolée de l'état final de #437 : 7436 tests, 0 échec.
> - **CI** de `c50343b` (relevé du 16/12/2026, `gh api …/commits/c50343b/check-runs`) : cinq contrôles `success` (Contrôles du dépôt, Batteries locale C, Documentation, Absence de Java, Locales et écritures) ; « Batteries (R 4.3.3, C.UTF-8) » `cancelled` par la poussée du handoff précédent `a21cf6e` (`cancel-in-progress`), d'où « Tests (R 4.3.3) » `failure` sur ce commit. CI de `a21cf6e` en cours au relevé, annulée à son tour par ce commit. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B63 (PR brouillon #567) : (1) #563, (2) #565 et (4) #437 sont faites et commitées ; reste (3) #566, bloquée (rubrique 3), puis la fin de branche.

**Décision du mainteneur du 16/12/2026 sur #566** (réponse au formulaire de questions de la session, *rapportée*, à consigner en M1016 par `architect` avec la création de #572 et #573) : le mainteneur **dépose lui-même** le fac-similé du JO n° 208 du 06/09/2017 (texte 8, arrêté du 14/08/2017) **dans la prochaine session** ; #566 reste dans B63 ; la session s'est arrêtée sur sa demande, après ce handoff.

Première action de la prochaine session : récupérer la pièce déposée par le mainteneur (lui demander où, si elle n'est ni dans le dépôt ni dans le conteneur). Puis, dans l'ordre du § 1.66 de `docs/feuille-de-route.md` :
- (3) #566 (circuit 4) : la session verse l'extrait sous `docs/sources/` (format de l'ADR 0018, extraction `pypdf` sans recompression, SHA-256 de la pièce et de l'extrait dans `docs/sources/README.md` ; l'extrait de 5 p. a pour SHA-256 attendu `6585706a…0f5b`, #13, commentaire 6665896298) ; `regulatory-approfondi` lit le texte en image (décompte des alinéas, convention M219 ; septième alinéa cité aux Limites de `tests/controles/table_unique_construite.R` ; réserve d'E2.24 et exception 3 du classement de #549) ;
- consignation par `architect` (routine) de M1016 (#566, pièce déposée par le mainteneur) et M1017 (création de #572 et #573), § 3 aligné ;
- **annotation de l'ADR 0025** par `architect` (relevée par `actuary-approfondi` et `audit`, non faite) : décompte des constructions de référence à table finale 11 → **15** (R10, R13, R15 à R27 ; points 5.6, 5.8, 6.6 et mesures « 11 sur 11 ») ; `avertissement_unite` non `NA` sur R13 et R17 ; texte N3 corrigé au visa (six chemins, `CHEMINS_HORS_EXPORT`, `integrite_1`/`integrite_2`) ; chemins `export/…` décrits par le texte `export` (C3) ; point 3.1 : le sens « export écrit ⇒ rapport écrit » est un **constat** (test Q8 (ii)), non une garantie ; bloc de `tests/test_reproductibilite.R` prévu au point 14 non écrit (tous les tests dans `tests/unitaires/test_export.R`) ;
- (5) passage unique de `docwriter`, un commit `docs:` par issue, dans l'ordre #563, #565 (`README.md:46` compris), #566 (si la documentation cite le septième alinéa), #437 ; surfaces d'impact dans les messages de `c211a8e`, `cda4ac9`, `c50343b` ; retirer les 13 lignes #437 de `tests/concordance_attente.csv` ; `actuary-approfondi` valide le diff de la documentation (retouches comprises) ;
- (6) revue finale complète (règle 10) : `audit` (effort `high`) et `/code-review` en même temps, sur copie `git archive` ; `regulatory-approfondi` (l'en-tête de l'export cite des textes qui font foi : M3, M6, M7, M8 ; T11) ;
- (7) consignation de fin par `architect-approfondi` (M974) ; bilan du journal après la dernière consultation (M1010) ; handoff de fin de branche.

## 2. En cours, et pourquoi

Rien de non commité : `git status --short` vide avant ce commit.

Ce que les messages de commit ne disent pas :
- **#565** : choix de `coder` acceptés par `regulatory-approfondi` : écart dès qu'une liaison de `stop` ou `refuser` existe, plutôt que les Limites ou une résolution par portée ; toute la classe `\p{Cf}` lue comme une espace ; « table-unique » laissée aux Limites ; règle de préfixe étendue à `hors()` et aux relais. Le point 5 de #565 (`README.md:46`, `doc_outil_tables.tex:5760-5762`) n'est pas fait : il attend `docwriter`. **#565 ne doit pas être fermée sans lui.**
- **#437** : le correctif ciblé après la reprise sort du schéma « au plus une reprise » des workflows (règle des workflows ; ici, circuit mené par la session, constat majeur renvoyé à la réalisation). Il est noté au corps de la PR #567.
- **Limite des batteries** (mesurée par `audit` et `coder-approfondi`) : `installer_tablexp()` (`tests/harnais.R:432-454`) installe toujours le package sous UTF-8, même quand la batterie est lancée sous `LC_ALL=C`. Un littéral non ASCII non échappé dans `R/` ne se voit donc qu'avec une installation sous C (seul `tests/controles/locale_c.R` le fait). Deux défauts de ce genre ont été trouvés à la main dans #437 (C1, puis la l. 1105) ; aucun contrôle ne peut les faire échouer aujourd'hui. D'où #572.

## 3. En attente du mainteneur

- **Dépôt du fac-similé du JO n° 208 du 06/09/2017** (#566), annoncé par le mainteneur pour la prochaine session : depuis le conteneur, Légifrance répond 403 (`curl`, deux adresses, 16/12/2026).
- Aucune issue proposée en attente : les deux issues proposées par `audit` ont été créées le 16/12/2026 sur accord du mainteneur — **#572** (contrôle sous locale C des messages `objet_modifie` et des gabarits mêlant littéraux non ASCII et échappements) et **#573** (liaison écrite `"stop" <- …` non lue par le contrôle de la règle A2), `needs-triage`, hors B63 (rattachement au point d'étape après B63).
- Issues créées le 16/12/2026 sur décision du mainteneur (M1015), hors B63 : #568, #569, #570, #571.

## 4. Renvois

- **PR** : #567 (B63, brouillon) ; corps : escalades et reprises ; commentaire du bilan du journal : https://github.com/Gerard-Garey/outil_tables/pull/567#issuecomment-7769152334.
- **Plan et décisions** : `docs/feuille-de-route.md`, § 1.66 (plan de B63), § 4 (M1000 à M1015 ; prochain numéro libre **M1016**).
- **ADR** : 0025 (accepté le 16/12/2026) ; annotations du 16/12/2026 des ADR 0007, 0011, 0012, 0020, 0024.
- **Commits de B63** :

  | Étape | Commit(s) |
  |---|---|
  | (0) point d'étape, D1 à D8 (M1003 à M1010) | `5cc1ab8` |
  | (0″) ADR 0025 proposé (Fable 1/3), révisé, accepté (M1011 à M1015) | `0d4b5c1`, `c5dd96e`, `b66486b` |
  | point J (M1014) | `d6f266f` (`claude:`), `d3075f8` (`docs:`) |
  | (1) #563 | `c211a8e` |
  | (2) #565 | `cda4ac9` |
  | (4) #437 | `c50343b` |

- **Issues** : périmètre #563, #565, #566, #437 ; hors plan #562 (M1004), #568 à #571 (M1015), #570 (note de lecture d'E3.8, au point d'étape après B63), #572 et #573 (créées le 16/12/2026, à consigner).

## 5. Skills, agents et workflows suggérés

- `architect` (annotation de l'ADR 0025 et, si D-n, consignation) ; `regulatory-approfondi` pour #566 si la pièce est déposée.
- `docwriter` (étape (5)), une consultation par issue ; `actuary-approfondi` pour la validation du diff de la documentation.
- Revue finale : `audit` (`effort: "high"`) et `/code-review` lancés ensemble ; `regulatory-approfondi`.
- Fable : 1/3 consommé pour B63 (ADR 0025).
- Mesurer les littéraux non ASCII de tout diff de `R/` avec un package installé sous `LANG=C LC_ALL=C`, tant que #572 n'est pas traitée.
