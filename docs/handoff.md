# Handoff — claude/ponderation-montants (23/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `98d6a2e`, arbre propre, tout est poussé avec le présent commit. Batteries mesurées par la CI à `c928b29` (dernier code : `46dfa9d`) : unitaires 7970/0 sous C.UTF-8 et sous C ; concordance `--strict` 910/0, 14 échecs attendus (#626) ; reproductibilité 1043 et 1042 tests, **30 échecs attendus** sous chaque locale ; les quatre autres contrôles verts. Depuis, documentation seule : concordance `--strict` 910/0, 14 échecs attendus, sur `98d6a2e`. **La CI reste rouge jusqu'à l'étape (R)**, sur R1 à R29 et R31 seulement ; tout autre échec est une régression.

## 1. Suite prévue

B72, PR brouillon #629. #622 et #626 sont faites. Suite : **#627**, commit (3a), puis (3b), par `coder-approfondi` (circuit 1).

Première action : lancer (3a) avec, dans l'ordre d'autorité, l'ADR 0027 (points 8, 10 et 12), le corps de #627, et les textes exacts de `docs/recherche/2026-12-23-ponderation-montants-textes.md`. (3a) **commence** par l'extension de `ponderation_hors_plage` aux expositions pondérées infimes (même fichier, section « Complément ») ; la phrase d'`actuary` pour l'ADR 0027, point 7.2, reste à y porter par `architect`.

Ensuite, § 1.75 de `docs/feuille-de-route.md` : constat de couverture (4), régénération (R), documentation (5), revue finale (6), consignation et handoff de fin (7).

## 2. En cours, et pourquoi

Rien d'engagé. À savoir :

- **Étape (R)**. Le visa d'`actuary` tient à une condition : 141 lignes modifiées et elles seules, contrôlées par le script versé en annexe de `…-montants-textes.md` (attendu : « total 138 » et trois chemins ajoutés). Une CI verte ne la prouve pas : le mode `regeneration` admet tout écart d'un plan visé. Régénérer d'abord les 30 plans, **puis** ajouter et créer R32. Y porter aussi `paliers` dans `RESUMES_PAR_EMPREINTE`, les tolérances à 1e-12 et l'annotation de l'ADR 0009 (ADR 0027, point 11.2) ; montants de R32 entiers.
- **Coût**. Avec des montants, `donnees` et `exposition` prennent +73 % à 10⁶ lignes et +107 % à 5 × 10⁶ (un passage par cas, hors plateforme de référence), contre +45 % estimés. Répartition par étape non mesurée ; aucune issue d'optimisation proposée.
- **Documentation**. Quatorze entrées en attente dans `tests/concordance_attente.csv`, à retirer après `docwriter`. La surface d'impact est dans les messages de `f992a71`, `62013ec`, `6c75df7`, `caf09cc` et `46dfa9d`. D'ici là, la documentation dit encore `montant` sans recette.
- **Méthode de travail qui a servi** : figer chaque commit dans l'index, l'auditer sur une copie (`git archive $(git write-tree)`), pendant que `coder-approfondi` code le suivant dans l'arbre. Pousser annule la CI en cours : attendre la fin d'un passage utile.
- Les scripts d'agents non versés disparaissent avec le conteneur, sauf ceux mis en annexe des deux rapports `…-complements.md` et `…-textes.md`.

## 3. En attente du mainteneur

- **Aucune décision ne bloque #627.**
- **Relevé `asht`** (étape (4)) : à produire sur son ordre (M1194). Absence de Java contrôlée ; `codetools`, dans sa chaîne, demande un R récent (*rapporté*).
- **Article de Fay et Feuer (1997)** : à déposer si possible (site du CDC refusé par le réseau de la session) ; sinon, citation d'après Nonomiya (2026) et `asht`.
- **Au prochain point d'étape** : #630 (tête exposée après son décès, taux sous-estimé sans alerte ; `architect` la propose requise en v1), #631, et le coût ci-dessus.
- **Pièces à fournir si possible** : notice ACPR du 01/12/2023 ; orientation 25 révisée de l'EIOPA.
- Prochain numéro de décision libre : M1203.

## 4. Renvois

- **PR #629** : changements de références, consultations, bilan du journal en cours de branche.
- **Plan et avancement** : `docs/feuille-de-route.md`, § 1.75 ; décisions de la session, § 4, M1181 à M1202.
- **ADR 0027** (accepté), et annotations des ADR 0002, 0003, 0007, 0011, 0012, 0016, 0017, 0019 et 0020.
- **Avis d'`actuary`** : `docs/recherche/2026-12-23-ponderation-montants-complements.md`, `-examen-adr-0027.md`, `-textes.md`.
- **Commits de code** : `f992a71` (#622) ; `62013ec`, `6c75df7`, `caf09cc`, `46dfa9d` (#626).
- **Issues créées** : #626, #627, #628 (B73), #630, #631. Corps de #626 et #627 amendés après l'ADR.
- **Handoff précédent** : `5466670`.

## 5. Skills, agents et workflows suggérés

- #627 : `coder-approfondi`, puis `audit`, puis `actuary-approfondi` (statuts et valeurs).
- (4) : `coder-approfondi`, lecture d'`actuary-approfondi`. (5) : `docwriter`, une consultation par issue ; validation par `actuary-approfondi`, et `regulatory` pour les Lignes directrices.
- (6) : `audit` en effort `high` et `/code-review`. (7) : `architect-approfondi`.
- Fable : **2/3** pour B72 ; aucune consultation prévue.
- La session était abonnée à la PR #629 ; une nouvelle session doit se réabonner si le mainteneur le veut.
