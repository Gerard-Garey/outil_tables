# Handoff — claude/export-table-finale (16/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `c50343b` (parent de ce commit).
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
> - **CI** de `c50343b` (relevé `gh api …/commits/c50343b/check-runs`) : cinq contrôles `success` (Contrôles du dépôt, Batteries locale C, Documentation, Absence de Java, Locales et écritures) ; « Batteries (R 4.3.3, C.UTF-8) » en cours, donc « Tests (R 4.3.3) » non conclu. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

B63 (PR brouillon #567) : (1) #563, (2) #565 et (4) #437 sont faites et commitées ; reste (3) #566, bloquée (rubrique 3), puis la fin de branche.

Première action de la prochaine session : obtenir la décision du mainteneur sur #566. Puis, dans l'ordre du § 1.66 de `docs/feuille-de-route.md` :
- (3) #566 si la pièce est déposée (circuit 4 : la session verse la pièce, `regulatory-approfondi` lit le texte en image) ;
- **annotation de l'ADR 0025** par `architect` (relevée par `actuary-approfondi` et `audit`, non faite) : décompte des constructions de référence à table finale 11 → **15** (R10, R13, R15 à R27 ; points 5.6, 5.8, 6.6 et mesures « 11 sur 11 ») ; `avertissement_unite` non `NA` sur R13 et R17 ; texte N3 corrigé au visa (six chemins, `CHEMINS_HORS_EXPORT`, `integrite_1`/`integrite_2`) ; chemins `export/…` décrits par le texte `export` (C3) ; point 3.1 : le sens « export écrit ⇒ rapport écrit » est un **constat** (test Q8 (ii)), non une garantie ; bloc de `tests/test_reproductibilite.R` prévu au point 14 non écrit (tous les tests dans `tests/unitaires/test_export.R`) ;
- (5) passage unique de `docwriter`, un commit `docs:` par issue, dans l'ordre #563, #565 (`README.md:46` compris), #566 (si la documentation cite le septième alinéa), #437 ; surfaces d'impact dans les messages de `c211a8e`, `cda4ac9`, `c50343b` ; retirer les 13 lignes #437 de `tests/concordance_attente.csv` ; `actuary-approfondi` valide le diff de la documentation (retouches comprises) ;
- (6) revue finale complète (règle 10) : `audit` (effort `high`) et `/code-review` en même temps, sur copie `git archive` ; `regulatory-approfondi` (l'en-tête de l'export cite des textes qui font foi : M3, M6, M7, M8 ; T11) ;
- (7) consignation de fin par `architect-approfondi` (M974) ; bilan du journal après la dernière consultation (M1010) ; handoff de fin de branche.

## 2. En cours, et pourquoi

Rien de non commité : `git status --short` vide avant ce commit.

Ce que les messages de commit ne disent pas :
- **#565** : choix de `coder` acceptés par `regulatory-approfondi` : écart dès qu'une liaison de `stop` ou `refuser` existe, plutôt que les Limites ou une résolution par portée ; toute la classe `\p{Cf}` lue comme une espace ; « table-unique » laissée aux Limites ; règle de préfixe étendue à `hors()` et aux relais. Le point 5 de #565 (`README.md:46`, `doc_outil_tables.tex:5760-5762`) n'est pas fait : il attend `docwriter`. **#565 ne doit pas être fermée sans lui.**
- **#437** : le correctif ciblé après la reprise sort du schéma « au plus une reprise » des workflows (règle des workflows ; ici, circuit mené par la session, constat majeur renvoyé à la réalisation). Il est noté au corps de la PR #567.
- **Limite des batteries** (mesurée par `audit` et `coder-approfondi`) : `installer_tablexp()` (`tests/harnais.R:432-454`) installe toujours le package sous UTF-8, même quand la batterie est lancée sous `LC_ALL=C`. Un littéral non ASCII non échappé dans `R/` ne se voit donc qu'avec une installation sous C (seul `tests/controles/locale_c.R` le fait). Deux défauts de ce genre ont été trouvés à la main dans #437 (C1, puis la l. 1105) ; aucun contrôle ne peut les faire échouer aujourd'hui. D'où l'issue proposée (rubrique 3).

## 3. En attente du mainteneur

- **#566 (décision demandée le 16/12/2026, sans réponse)** : le fac-similé du JO n° 208 du 06/09/2017 (texte 8, arrêté du 14/08/2017 ; SHA-256 de l'extrait de 5 p. consigné sur #13, commentaire 6665896298 : `6585706a…0f5b`) n'est pas récupérable depuis le conteneur : Légifrance répond 403 (`curl`, deux adresses, 16/12/2026). Options : (a) le mainteneur dépose la pièce (numéro complet ou texte 8) ; (b) repli prévu au plan (risque (iii) du § 1.66) : #566 sort de B63 vers `claude/citations-textes`, et la ligne `Closes #566` est retirée de la PR #567.
- **Issues proposées, non créées** (création sur accord) :
  1. *tests : contrôle sous C des messages `objet_modifie` d'`ecrire_rapport()` et d'`ecrire_table_finale()`, et des gabarits mêlant littéraux non ASCII et échappements* — `needs-triage` ; corps commençant par `> *Rédigé par l'agent audit (IA).*` : étendre `tests/controles/locale_c.R` à la comparaison C / UTF-8 de ces refus (`lignes_conservees` absente, liste, lignes tronquées, colonne retirée), ou un contrôle statique qui refuse un `paste()` / `formuler()` mêlant littéral non ASCII et `\u` (script de l'audit : `/tmp/…/aud2/lit.R`, perdu avec le conteneur ; à réécrire). Les blocs mixtes antérieurs de `R/rapport.R` (`corps_section()`, l. ~3522-3557) en relèvent.
  2. *tests : contrôle table unique, une liaison écrite `"stop" <- …` (nom entre guillemets, jeton `STR_CONST`) n'est pas lue* — `needs-triage` ; faux négatif antérieur à #565 (`definitions()`, `tests/controles/table_unique_construite.R:215-226`), non documenté aux Limites ; corriger ou inscrire aux Limites à côté de `->`, `<<-`, `assign()`.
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

- **Issues** : périmètre #563, #565, #566, #437 ; hors plan #562 (M1004), #568 à #571 (M1015), #570 (note de lecture d'E3.8, au point d'étape après B63).

## 5. Skills, agents et workflows suggérés

- `architect` (annotation de l'ADR 0025 et, si D-n, consignation) ; `regulatory-approfondi` pour #566 si la pièce est déposée.
- `docwriter` (étape (5)), une consultation par issue ; `actuary-approfondi` pour la validation du diff de la documentation.
- Revue finale : `audit` (`effort: "high"`) et `/code-review` lancés ensemble ; `regulatory-approfondi`.
- Fable : 1/3 consommé pour B63 (ADR 0025).
- Mesurer les littéraux non ASCII de tout diff de `R/` avec un package installé sous `LANG=C LC_ALL=C`, tant que l'issue proposée n° 1 n'est pas traitée.
