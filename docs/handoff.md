# Handoff — claude/marge-suites (13/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1151cbc` (parent de ce commit), égale à `origin/claude/marge-suites` ; PR brouillon #548.
>
> **Batteries** (conteneur, `LC_ALL=C.UTF-8`, session, sur `1151cbc`) : unitaires 7232 / 0 / 0 ; reproductibilité 921 / 0 / 5 attendus (R23 à R27, transition #543) ; concordance `--strict` 794 / 0 / 0 ; codes de sortie 0.
>
> **CI** :
> - `9655805` et `90b2847` : sept contrôles `success` ;
> - `380bdc5` : « Tests » en `failure`, seulement parce que ses deux jobs de batteries ont été annulés (`cancelled`) à la poussée suivante ; l'arbre de `90b2847` contient `380bdc5` et il est vert ;
> - `1151cbc` : Documentation, Contrôles du dépôt, Locales et écritures, Absence de Java en `success` ; les deux jobs de batteries encore en cours à la rédaction. La CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Objet de la prochaine session : continuer B60 (plan au § 1.63 de `docs/feuille-de-route.md`, décisions M949 à M966). Première action : **étape (3), #541**, en circuit 2, avec `coder-approfondi` d'office. Le brief de `coder` part des sources suivantes, déjà écrites ailleurs :
- **Texte** de la mention : commentaire 7679286036 sur #541 (texte final, visé par `regulatory`, avec les corrections d'`actuary` intégrées).
- **Forme** (B8 (a), M965) :
  - drapeau `mention_best_estimate_zone_fermee`, évalué dans `fiche_validite_usage()` (`R/rapport.R:1372`), égal à `usage_comprend_best_estimate(usage du plan) && zone fermée présente` ;
  - la zone fermée présente est passée à `assembler_fiche()` par l'orchestration ;
  - le rendu de `corps_table_finale()` lit le drapeau, sans rien évaluer ;
  - la mention figure une seule fois par section, après les mentions de zone fermée, avant `table_apres_marge`.

  Avis de forme d'`architect` : commentaire 7679273325 de la PR #548.
- **Contrat** :
  - `VERSION_FICHE` passe de 7 à 8 ; une fiche 7 est refusée au rejeu ;
  - **R1 à R27** changent sur leurs lignes de fiche : transition à déclarer dans `TRANSITIONS_EN_COURS`, une par issue et par plan (ADR 0009, point 9.5), sur le modèle de `transition_543()` ;
  - la transition #543 couvre déjà R23 à R27. `valider_transitions()` (`tests/test_reproductibilite.R:781`) ne refuse que deux transitions **d'une même issue** sur un même plan, ce qui est *vérifié* par lecture. Qu'une transition #541 et la transition #543 sur un même plan soient bien combinées par la comparaison est *supposé* : à mesurer au commit de #541 ; à défaut, regrouper sous une transition unique.
- **Tests** :
  - le drapeau dans ses quatre cas, plus le cas sans table finale ;
  - l'usage vide, qui doit donner `FALSE` ;
  - la table unique ;
  - la mention présente une seule fois ;
  - les citations C1 à C3 comparées en sous-chaînes au relevé `tests/contre_verification/releve_couche_texte_joue.csv` (#544), après normalisation (U+2019 → U+0027 ; toute suite de blancs → une espace). Le test vérifie aussi que l'art. 22, § 1, est complet (`introduction`, `point_a` à `point_e`, `alinea_final`), selon l'avis de `regulatory`. Ne pas ajouter de ligne « entier » au relevé.
- **M2** (M952) : la ligne de commentaire va au-dessus de `R/fermeture.R:3687` si le commit de #541 touche ce fichier, sinon dans celui de #540. Son texte est au commentaire 7677276582 de la PR #548.

Ensuite :
1. **(4) #540** : spécification d'`actuary` (commentaire 7677419103 sur #540), avis de forme (7679273325), décisions B1 et B2 (a).
2. **(A)** : audit structurel borné.
3. **(R)** : une seule étape de références sur la CI, R1 à R27, qui ferme les transitions #543, #541 et #540.
4. **(5) #542** : décision B3 (a), avis d'`actuary` (7677419694).
5. **(6)** : `docwriter`.
6. **(7)** : revue finale ; `audit` (`high`) et `/code-review` lancés ensemble (M956).
7. **(8)** : consignation de fin, après la dernière correction, puis handoff.

## 2. En cours, et pourquoi

Rien de non commité. Points qui ne sont écrits nulle part ailleurs :
- **Décompte de reproductibilité.** La session et `coder` mesurent 921 tests ; `audit` en mesure 920 sur sa copie, deux tests étant sautés selon l'environnement (hôte, session hors UTF-8). Ce n'est pas un défaut.
- **Écarts sous tolérance sur l'hôte.** R4, R5, R12 et R26 montrent des écarts de 1e-16 à 1,4e-15 (verdict OK), déjà présents sur `b9efcb8`. Ils viennent du LAPACK 3.12.0 du conteneur, différent de la plateforme de référence 3.10.0.
- **Surface documentaire à transmettre à `docwriter`** (règle 9), au-delà des messages de commit : `docs/latex/doc_outil_tables.tex`
  - l. 23523 : paraphrase de `qx_avant` ;
  - l. 23786-23791 : « Limite connue » #543/M948, désormais levée ;
  - l. 30377-30385 : statuts de la comparaison.

  S'y ajoutent `docs/sources/README.md:72-73`, pour un renvoi au relevé de #544.
- **Réserve d'`actuary` sur #540, non vérifiée.** La colonne `autres` est un libellé : une modalité contenant « ; » ou « = » pourrait créer une collision de clé. Elle est à tester par un témoin adverse en (4).
- **Remarque d'`audit` sur #540, hypothèse non mesurée.** Avec une exposition proche de `LIMITE_SOMMES_DOUBLE` et q proche de 1, `rapport_attendus` pourrait valoir `NaN`. Aucune issue n'est proposée sans mesure qui le reproduise.
- **Agents relancés dans cette session** : `architect` (consignation, limite de tours, une relance ciblée) ; `coder` (une reprise pour #543 et une pour #544, après audit).

## 3. En attente du mainteneur

- **#549** (créée) : portée de la règle A2, lecture large ou étroite, et textes du rapport figé. Hors plan, aucune action dans B60.
- **Option de repli de M950** : sortir #540, puis #542, si la branche doit être réduite. Non demandé à ce jour.
- Toujours ouverts, sans changement : #545 (G et Q2) et #546 (CK) sur `claude/comparaison-suites` ; #547 (S) hors plan.

## 4. Renvois

- **PR #548**. Commentaires :
  - 7677276582 : M2 ;
  - 7679101678 : B1 à B7 ;
  - 7679273325 : B8, A2, avis de forme, textes de statut ;
  - 7680826484 : bilan du journal.
- **Commits de la session** :
  - `b9efcb8` : point d'étape ;
  - `9655805` : #543 ;
  - `380bdc5` : #544 ;
  - `90b2847` : consignation ;
  - `1151cbc` : #543, suite A2.

  Les messages portent les tableaux avant / après et les surfaces d'impact.
- **Commentaires d'issues** :
  - #541 : 7677320539 (`regulatory`), 7677419481 (`actuary`), 7679286036 (texte final) ;
  - #540 : 7677419103 ;
  - #542 : 7677419694 ;
  - #543 : 7677419283 ;
  - #544 : 7677324195.
- **Issues créées** : #544 à #547 (M951) ; #549 (A2).
- **Décisions** : M949 à M966, au § 4 de `docs/feuille-de-route.md` ; prochain numéro libre : M967.
- **ADR annotés le 13/12/2026** : 0009, 0011, 0012, 0020, 0023, 0024.

## 5. Skills, agents et workflows suggérés

- **(3) #541**, circuit 2 :
  1. `coder-approfondi` d'office ;
  2. `audit` léger ;
  3. contrôle de conformité de `regulatory` (texte et citations) ;
  4. visa d'`actuary` (lignes de fiche de R1 à R27, sans table finale ni verdict).
- **(4) #540** : `coder-approfondi` → `audit` → `actuary`.
- **(R)** : par la session seule, sur la CI (workflow de régénération), après les visas.
- **Fable** : 0/3 consommé pour B60.
