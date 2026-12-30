# Handoff — claude/doc-decomptes (30/12/2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `93aa9d6`. Batteries, machine de session, R 4.3.3, 0 échec : reproductibilité, 1 166 tests, sur l'arbre de `171cc9c` ; unitaires, 8 863, sur `c9edc7b` (*rapporté*, `audit`) ; concordance `--strict`, 956, sur `5d7d3d8` (*rapporté*, `architect-approfondi`). Depuis `171cc9c`, seuls des documents ont changé. CI : sur `c9edc7b`, cinq contrôles verts et « Batteries (C.UTF-8) » en cours au dernier relevé ; les commits suivants sont poussés avec le handoff : la CI du présent commit fait foi.

## 1. Suite prévue

B77 (PR #654) est terminée ; la fusion revient au mainteneur (commit de fusion). Après elle :

1. Vérifier que #652, #214, #337, #614 et #653 sont fermées.
2. Créer la branche locale suivante **avant** la consultation du point d'étape (M1064), puis point d'étape et plan par `architect-approfondi`, premier commit de cette branche (M688). Proposée : `claude/suivi-experience`, première branche ; l'autre candidate est `claude/lissage-suite`, débloquée par #214 (`docs/feuille-de-route.md`, § 1.80, « Suite prévue après la fusion »).
3. À ce point d'étape, créer les issues S1 à S7 (M1294), textes dans `docs/recherche/2026-12-30-suivi-experience-issues-proposees-actuary.md`, avec les commentaires proposés à #650, #640 et #459.
4. ADR du suivi avant tout code : Fable d'office (routage, § 4.1, cas 3) ; besoins au § 14 de la spécification.

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre. À savoir :

- **Lot 2 des chiffres d'exécution** (#657) : l'introduction de la documentation annonce ce retrait ; il revient à la seconde partie de `claude/doc-decomptes`. Périmètre précisé en commentaire de l'issue.
- **108 passages admis sans exception** (#653) : non relus un par un en revue finale ; un cas comme celui de M1296 peut rester (*rapporté*, `audit`).
- **Échec intermittent des tests** : corrigé (#652). S'il reparaît, ce n'est plus le cache d'`installed.packages()`.
- **CI** : une poussée annule la CI du commit précédent, et « Tests (R 4.3.3) » s'affiche alors en échec : vérifier `cancelled` d'abord.
- **Clone** : superficiel au départ ; `git fetch --unshallow` est nécessaire pour contrôler l'historique des références.
- **TeX Live** n'est pas dans l'image : à installer pour recompiler le PDF (`docs/latex/CONVENTIONS.md`, section 6).
- **Reproductibilité** : un peu plus de dix minutes ; la lancer en arrière-plan, un `timeout` de 590 s la coupe.

## 3. En attente du mainteneur

- **Fusion de la PR #654**, une fois la CI verte.
- **Notice ACPR du 17/12/2015** : PDF à déposer sous `docs/sources/` (le site a refusé l'accès). Sans elle, les lectures LS1 et LS2 restent ouvertes : textes de S4 sur l'orientation 87 et S7 bloqués ; l'ADR et S1 à S3 ne le sont pas.
- **Article de Richards** (2016) : non lu, à déposer ou hôte à autoriser avant la livraison.
- **Au point d'étape** : branche suivante ; place de #640, #459 et S7 ; rattachement de #655 (lettres D et A, à examiner avant les branches de méthodes) et de #656 (avec #637, proposé).
- Prochain numéro de décision libre : M1297.

## 4. Renvois

- **PR #654** : consultations, bilan du journal. Fable : 0/3.
- **Feuille de route** : § 1.80 (plan, consignation de fin), § 3 (« Fin de B77 »), § 4 (M1277 à M1296).
- **Commits par issue** : `171cc9c` (#652), `2065d8c` (#214), `50d9549` (#337), `dd166a0` (#614), `f4bc7eb`, `c9edc7b` et `5d7d3d8` (#653).
- **Suivi d'expérience** : `docs/recherche/2026-12-30-suivi-experience-*.md` (textes, spécification, issues, scripts).
- **Issues créées** : #653, #655, #656, #657.
- **Handoff précédent** : `2096fd4`.

## 5. Skills, agents et workflows suggérés

- Point d'étape et plan : `architect-approfondi` (Fable seulement proposé au mainteneur, seuil « macro »).
- Notice ACPR, une fois déposée : `regulatory-approfondi`, puis `actuary-approfondi` pour LS1 et LS2.
- S1 à S5 : circuit 1, `coder-approfondi`.
