# Suivi d'expérience : issues proposées et questions tranchées (amont de `claude/suivi-experience`)

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (2) de B77.* **Décisions du mainteneur du 30/12/2026** : Q1 à Q5, option (a) partout ; issues S1 à S7 **non créées**, à créer au point d'étape après B77.

## Issues proposées (non créées)

Cinq issues pour la première branche, puis une suite. Chaque corps commence par `> *Rédigé par l'agent actuary (IA).*` et renvoie à la note. Libellés communs : `enhancement`, `needs-triage`. **Effet sur R1 à R36 : aucun**, sauf mention.

**Première branche : `claude/suivi-experience`**

**S1. moteur : suivi d'expérience, entrée de la table suivie, recouvrement et couverture (E2.18)**
- *Corps* : point d'entrée fixé par l'ADR ; table du moment ou objet `construction` ; déclaration du recouvrement ; décompte des âges non comparés par motif (§ 5, 6.1, 8, 10).
- *Critères* : identité comparés + non comparés exacte ; q = 1 exposé compté et non refusé ; recouvrement contredit refusé ; chaque refus testé ; `construire_table()` inchangé.
- *Dépend de* : ADR.

**S2. moteur : suivi d'expérience, O, A, exposition, écart, rapport et intervalles, global puis ventilés (E2.18)**
- *Corps* : § 2, 4.3, 5, 6.1, 6.3, 9.1, 9.2.
- *Critères* : global en premier ; années et cumul, cumul égal à la somme ; exposition sur chaque ligne ; bornes égales à `poisson.test()` à 1e-12 ; valeurs `identical()` à celles de `validation` dans le cas commun ; après marge, aucun test ; décès des lignes exclues restitués.
- *Dépend de* : S1.

**S3. moteur : suivi d'expérience, signes, suites et X² par Monte-Carlo sur le cumul (E2.18)**
- *Corps* : § 3, 4.2, 4.4. Réemploi de `statistiques_validation()` sans la modifier.
- *Critères* : cellules âge × segment, années réunies ; p de Monte-Carlo seules ; sur « 40 cellules à 25 + 20 infimes », au plus 5 % de rejets à l'erreur Monte-Carlo près ; statuts et limite du § 4.2 écrits ; nombre d'intervalles excluant 1 et plafond attendu.
- *Dépend de* : S2.

**S4. moteur : rapport figé du suivi d'expérience et rejeu (E3.5)**
- *Corps* : mentions du § 10 ; dates déclarées reportées ; limites ; textes proscrits.
- *Critères* : aucun mot proscrit (test) ; rejeu identique ; aucune phrase sur l'orientation 87 avant lecture de la notice ; textes visés par `regulatory`.
- *Dépend de* : S2, S3, ADR ; relecture de la notice pour LS1.

**S5. tests : constat de simulation et contre-vérification externe du suivi (E2.18)**
- *Libellés* : communs.
- *Corps* : § 11, hors CI, règle de lecture écrite avant le passage.
- *Critères* : tableau du § 11 ; relevé versé avec versions ; graines déclarées.
- *Dépend de* : S2, S3.

**Suite : `claude/suivi-experience-suites`** (nom indicatif)

**S6. moteur : suivi d'expérience, tables par génération et table unique 2024 (E2.18)**
- *Corps* : § 6.2, 6.3 ; une table par sexe ; attendus par âge et année de naissance.
- *Critères* : attendus égaux au calcul individuel à 1e-12 ; portefeuille mixte sous TGH05 et TGF05 ; cellules sans valeur comptées ; `agregats` refusée ; table par année refusée.
- *Dépend de* : S1, S2 ; à prévoir dans l'ADR dès le départ. À remonter dans la première branche si le mainteneur y tient ; S5 passe alors dans la suite.

**S7. docs : note de lecture d'E2.18**
- *Libellés* : `documentation` s'il existe, sinon communs.
- *Corps* : SMR et O/A sont la même grandeur ; ventilation par sous-groupes seulement ; TF 00-02 ; « écart total entre sinistres » limité aux nombres de décès **[LS1]**.
- *Critères* : texte accepté par le mainteneur.
- *Dépend de* : relecture de la notice.

**Issues existantes, à compléter par commentaire**

- **#650**
  - *Constat étendu* : les suites ont le même défaut que les signes.
  - *Règle proposée* : remplacer « une chance sur deux » par la loi du nombre de signes positifs calculée avec les attendus, P(D > A) par cellule. Sans seuil. Restituer aussi `esperance_positifs_h0`.
  - *Mesure* (s8, 4 000 jeux, ajustement GLM à deux paramètres) : de 85 à 0,03 % de rejets avec 40 cellules normales et 20 infimes ; de 99,8 à 0 % avec 20 et 20.
  - *Contrepartie* : test très conservateur, 0 % de rejets même sans cellule infime, car les attendus sont ajustés sur les mêmes décès. Statut : approximation, niveau non établi.
  - *Reste à faire* : équivalent pour les suites, non simulé.
  - *Effet* : grandeurs nouvelles et p remplacées dans les références qui valident sous `brass` ou `glm_reference` (R28 et R29 d'après l'issue), donc tableau avant / après et visa. Non bloquante pour le suivi.
- **#640** : règle du § 9.3 ; reportable. Critères de l'issue, plus : cas inverse traité ; même résultat quel que soit l'ensemble d'exclusions ; effet sur R1 à R36 mesuré.
- **#459** : tableau du § 9.2 ; documentation seule ; sans dépendance.

## Questions pour le mainteneur

**Q1. Que produire quand on ignore si la table a été construite avec les mêmes décès ?** Des décès comptés deux fois font paraître la table meilleure qu'elle n'est.
- (a) Rapport O/A seul, sans intervalle ni test, tant que l'utilisateur ne déclare pas l'absence de recouvrement. **Recommandé** : l'outil ne devine pas.
- (b) Tout produire, avec une mention.

**Q2. Les tables de rentes par génération (TGH05, TGF05, table unique 2024) entrent-elles dans le suivi en v1 ?** Elles sont refusées aujourd'hui, alors qu'E2.18 dit « n'importe quelle table ».
- (a) Oui, dans une seconde branche, l'objet étant prévu pour dès l'ADR. **Recommandé** : ce sont les tables de référence des rentes, et le calcul est exact.
- (b) Oui, dès la première branche, plus longue.
- (c) Après la v1, avec une note à E2.18.

**Q3. Suivre aussi les montants assurés, en plus du nombre de décès ?**
- (a) Après la v1. **Recommandé** : E2.18 ne le demande pas, et `construire_table()` donne déjà ce rapport pour une table du moment.
- (b) En v1, en dernière issue.

**Q4. Quelle table comparer quand une marge a été appliquée ?** Avec une marge de 10 %, un rapport différent de 1 est normal.
- (a) La table employée, après marge, en premier ; la table avant marge à côté ; tests sur cette dernière seulement. **Recommandé**.
- (b) La table avant marge seule.

**Q5. Corriger #650 en v1 ?** Le test des signes peut rejeter une bonne table positionnée quand beaucoup d'âges ont presque aucun décès attendu.
- (a) Oui, dans la seconde branche, avec votre visa. **Recommandé** : c'est un faux signal dans un rapport de validation.
- (b) Après la v1, avec un avertissement dans la documentation.

