# Handoff — claude/suivi-experience (31/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `512b982`. Batteries sur `c7d0897` (dernier commit de code et de documentation LaTeX), machine de session, R 4.3.3 : unitaires, 8 980 tests, 0 échec ; concordance `--strict`, 1 003, 0 échec ; reproductibilité, 1 204, 0 échec et 2 échecs attendus (R37 et R38, pas encore créées). CI : sept contrôles verts sur `d202e51` ; sur `a431a9d`, batteries `C.UTF-8` vertes, job « locale C » annulé par une poussée ; la CI du présent commit fait foi pour #661.

## 1. Suite prévue

B78 (PR brouillon #665) : #661 est codée, auditée et commitée. #662 attend la fin et la lecture de sa simulation.

1. Se placer sur `claude/suivi-experience`, vérifier la CI de la tête.
2. **Lire le passage de #662** (rubrique 2) : tableau des cinq cas. Un seul `ECART` : arrêt, le tableau va à `actuary` tel quel. Sinon, appliquer la conduite sur la dernière phrase d'`intervalle_table_exacte` (avis du X², § 5.4 : signes ou suites du cas `disjointe` au-dessus de 5,46 %), consigner les `ECART ADMIS`, et verser les cinq journaux comme relevé, lus par `actuary-approfondi`.
3. **(R)** R37 et R38 : double production par le workflow `references.yml` (mode `creation`, plans `R37,R38`), comparaison, **visa du mainteneur**, puis commit de création avec le correctif prêt (rubrique 2). La faire après 2 : si une phrase du code change, les références citent alors le code final.
4. **(6)** documentation, une consultation de `docwriter` par issue (#658 à #662) ; **(7)** revue finale ; **(8)** consignation, handoff, sortie du brouillon.

Le détail de (R) et de (6) est à la feuille de route, § 1.81, « À prévoir aux étapes suivantes ».

## 2. En cours, et pourquoi

**Simulation de #662, en cours dans ce conteneur, hors dépôt.**
- Lancée le 31/12/2026 à 13:14 UTC, processus détaché ; à 14:07 UTC, cas `vraie` fini, `facteur` en cours (17 lots sur 200), trois cas à venir. Durée estimée avant lancement : environ 5 h pour les cinq cas sur le seul cœur de la machine, plus si d'autres calculs tournent.
- **Cas `vraie`, 20 000 jeux : les six grandeurs sont `conforme`.** Mesure (attendue) : couverture globale 95,63 % (95,46) ; intervalles excluant 1, 0,7985 (0,7955 ; plafond 1,05) ; X² 6,36 % (5,97) ; signes 3,48 % (3,38) ; suites 3,40 % (3,51) ; O − A, +0,117 (0). Copié ici parce que le journal est hors dépôt.
- Dossier `/tmp/claude-0/s/222830057241/scratchpad/passage_662` : `lancer.sh` (saute un cas fini, reprend au lot suivant), `clone/` (clone propre de `a431a9d`), `sortie/` (lots, `<cas>.log`, `<cas>.fini`). Ne rien modifier dans `clone/` : l'identité des lots en dépend.
- Si le processus s'est arrêté : relancer `lancer.sh`. Si le conteneur a disparu : suivre la commande de l'en-tête de `tests/mesures/constat_suivi_portefeuilles.R`, depuis un clone propre de `a431a9d`, dossier de sortie créé d'avance, mêmes graines. C'est le même passage, non une relance sous d'autres graines. La règle de lecture ne se retouche plus.
- Le moteur mesuré est celui d'avant #661. Les calculs du suivi n'ont pas changé depuis ; seuls l'ont fait des textes, la fiche et le rapport.
- Réserves de l'audit à reprendre dans la lecture : pour les trois tests, un `ECART ADMIS` n'est plus une distance entre loi de Poisson et modèle de survie, l'attendu étant déjà sous ce modèle ; pour le X² sous une table vraie, la valeur à retenir est 5,98 % et non 6,60 %, cité comme trace.

**X² du suivi et de la validation (M1316, #667).** L'audit a trouvé avant le passage qu'il rejette trop souvent une table vraie quand des cellules ont très peu de décès attendus. Le mainteneur a choisi de le garder dans B78, limite écrite, et de corriger la méthode dans la seconde branche. Avis, mesures et options : `docs/recherche/2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md`. R37 et R38 seront donc régénérées avec #667.

**Correctif de création de R37 et R38** : `docs/recherche/2026-12-31-suivi-experience-creation-r37-r38.patch`, essayé avec des références d'essai (1 204 tests, 0 échec) et audité, **non appliqué**. À compléter par le numéro d'exécution de la CI et le SHA ; à supprimer du dépôt une fois appliqué.

**À savoir**
- L'ADR 0029 se lit par la fin : seconde annotation, (a) à (ai). (y) à (ai) couvrent la fiche, le rejeu, le rapport et les références du suivi.
- Un objet `suivi` produit avant `56dd77e` est refusé au rendu (drapeaux absents) : voulu.
- La ligne de `graines_admises.csv` qui déclare le réemploi du mode `b78` est partie dans `a431a9d`, commit de #662.
- `docwriter` a listé les passages LaTeX à reprendre en (6), dont une phrase devenue fausse sur le module `rendu` ; `architect` a préparé la phrase de remplacement et conclu que l'ADR 0012 n'a pas à être annoté. Elle est ci-dessous, faute d'être ailleurs :
  > un module `rendu` ne serait rouvert que pour un rendu qui ne lirait pas un objet par ce contrôle, ou pour un rendu xlsx dans le package (ADR 0012, point 1.4, et ses annotations du 16/12/2026 et du 30/12/2026 ; ADR 0025, point 2.4 ; ADR 0029, point 11.2 ; note de lecture d'E4.1 du 16/12/2026, décision M1014). Le rapport figé du suivi, construit sur un autre objet, passe par ce contrôle et vit dans le même module.
- **Contextes longs** : les agents de cette session ont atteint 450 000 à 600 000 tokens (bilan de la PR). Partir d'agents neufs.
- **CI** : une poussée annule la CI du commit précédent, et l'agrégateur « Tests » passe alors en échec ; chercher `cancelled` avant de conclure.
- **Machine** : un seul cœur ; `survival` 3.5.8 y a été installé par `apt`, à refaire dans un conteneur neuf. `absence_java.R` n'y tourne pas (hôte refusé) ; la CI le couvre.

## 3. En attente du mainteneur

- Rien ne bloque la reprise.
- **À l'étape (R)** : visa de R37 et R38, et acceptation de l'annotation proposée de l'ADR 0009 (31/12/2026).
- **Au plan de la seconde branche du suivi** : six issues pour un maximum de cinq (#663, #667, #650, #640, #459, #664 ; M1301 fait sortir #640 la première) ; #666, sans branche, change R8, R9 et R10 comme #667.
- **À revoir avec un lecteur** : le résultat principal du rapport de suivi n'arrive qu'à la 12e section (ordre fixé par l'ADR 0029, (ab)).
- **Article de Richards** (2016) : toujours non lu, à déposer ou hôte à autoriser avant la livraison.
- Prochain numéro de décision libre : M1317.

## 4. Renvois

- **PR #665** : avancement, consultations, bilan du journal. Fable : 1/3.
- **Feuille de route** : § 1.81 (avancement, à prévoir), § 3, § 4 (M1313 à M1316).
- **ADR 0029**, (y) à (ai) ; **ADR 0009**, annotation proposée.
- **Notes** (`docs/recherche/`, préfixe `2026-12-31-suivi-experience-`) : `rapport-textes-regulatory`, `rapport-avis-actuary`, `khi2-niveau-reel-actuary` et ses scripts, `creation-r37-r38.patch`.
- **Commits** : (4) `b063ebc`, `da55ca1`, `a431a9d` ; (5) `56dd77e`, `645bb66`, `c7d0897` ; documentation `4990690`, `6c85891`, `d0fb4c1`, `d202e51`, `512b982`.
- **Issues** : #667 créée, #661 et #664 modifiées, sur accord du mainteneur.
- **Handoff précédent** : `f8e0eb3`.

## 5. Skills, agents et workflows suggérés

- Lecture de #662 : `actuary-approfondi`, avec les cinq journaux, l'en-tête du script et l'avis du X² ; `coder-approfondi` si la phrase change, puis `regulatory-approfondi` pour le texte.
- (R) : session seule, workflow GitHub `references.yml`, puis `audit` sur le commit de création.
- (6) : `docwriter`, une consultation neuve par issue, puis `actuary-approfondi`, et `regulatory-approfondi` pour les textes cités.
- (7) : `audit` en effort `high` et `/code-review` ; (8) : `architect-approfondi`.
