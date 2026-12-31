# Validation de la documentation du suivi d'expérience : avis de fond (B78, étape (6), #658 à #662)

> *Rédigé par l'agent actuary-approfondi (IA).*

31/12/2026. Diff validé : `git diff c7d0897 32bb19d -- docs/latex/doc_outil_tables.tex`. Scripts : `2026-12-31-suivi-experience-documentation-validation-scripts-actuary.md`.

**Statuts.** **[V]** vérifié par calcul ou exécution ce jour ; **[S]** constat de simulation de ce jour ; **[D]** déduction ; **[L]** lu. Les ± sont des erreurs de Monte-Carlo (un écart type), dues au nombre de jeux.

## 1. Verdict

**Validé avec corrections.** Aucune formule fausse, aucun résultat changé. Neuf corrections de texte (C1 à C9), appliquées ensuite par `docwriter`. Un seul statut mal employé : le « niveau exact » de la p de Monte-Carlo de Wilcoxon, écrit sans la condition « à exposition fixe ».

## 2. Réponses aux quatorze points de `docwriter`

| Point | Réponse | Correction |
|---|---|---|
| 1. Origine d'`evenement_sans_exposition` | Il naît aussi sous une recette en lignes (§ 4) ; effet très faible ; pas d'issue. L'ADR 0029, 7.3 et (e), était faux sur ce point | C1 |
| 2. `sortie_manquante` sur un décès | Biais à la baisse et condition validés [D] | — |
| 3. Délai de déclaration, facteur au plus égal à 1 − π | Exact, pour les recettes en lignes [D] | — |
| 4. Var(O − A) = a₁(1 + a₁/a₀) | Exact pour un seul coefficient et des expositions fixes ; tableau retrouvé [V] | — |
| 5. Plafond, table qui ne distingue pas les sexes | Condition à poser à chaque âge et dans chaque ligne comptée | C5 |
| 6. Phrase sur l'incertitude de la table | Juste, à rendre lisible | C4 |
| 7. Espérance du X² infinie | Exact en temps continu. Au jour, comme dans l'outil, elle est finie : environ 6 au lieu de 1 pour une cellule d'une seule tête (forces de 0,1 à 0,6) [V] | C6 |
| 8. Limite étendue au G² | Justifiée par l'avis du même jour sur le X² ; compléter #667 (§ 6) | — |
| 9. Wilcoxon | Mesuré : touché chez les rentiers, bien moins que le X² (§ 3) | C2 |
| 10. Puissance du X² chez les rentiers | Les 54 % se comparent aux 13,8 % d'une table juste | C7 |
| 11. Mentions du rapport, recouvrement, écarts du suivi | Conformes au code [L] ; un mot à corriger | C9 |
| 12. « Les ventilations sont nécessaires » | Trop fort : l'intervalle du segment touché n'exclut 1 que dans 39 % des cas (loi de Poisson, 75 attendus) [V] | C3 |
| 13. Dispersion des écarts du X² | Réserve gardée : p = 0,3 % ; ajouter 8 % sans `chevauchement` [V] | C8 |
| 14. Exception à E3.4 pour les taux simulés | Avis favorable ; décision au mainteneur (ci-dessous) | mention à poser |

**Point 14.** Pour lire les p sans se tromper, un certificateur a besoin de deux tableaux : `tab:khi2-niveau-suivi`, sans lequel une petite p du X² passe pour un écart, et `tab:puissance-suivi`, sans lequel une grande p passe pour une preuve. `tab:constat-suivi` montre que l'outil respecte ses niveaux : utile. `tab:lois-usuelles-suivi` justifie un choix de méthode : c'est le seul à sacrifier s'il faut réduire. Les chiffres qui les reprennent, le « 3,2 à 5,8 % » des vérifications et les p de l'exemple à 99 réplications relèvent de la même décision. #667 changera les colonnes du X².

## 3. Wilcoxon : niveau réel sous une table juste

**Pourquoi il peut être touché [L].** Dans la validation, il classe les cellules par la différence D/E − μ. Un décès qui interrompt l'exposition E d'une petite cellule augmente cette différence, donc son rang. Le rang est borné, contrairement au terme du X² : l'effet doit être plus faible.

**Mesure [S].** Rejets au seuil de 5 % d'une table juste, 3 000 jeux par portefeuille.

| Portefeuille | Décès attendus | Wilcoxon, âge × année × segment | Wilcoxon, cumul par âge | Wilcoxon, témoin | X², âge × année × segment |
|---|---|---|---|---|---|
| rentiers | 147 | **7,5 ± 0,5 %** | 6,1 ± 0,4 % | 4,2 ± 0,4 % | 31,0 ± 0,8 % |
| ordinaire | 153 | 5,8 ± 0,4 % | 5,5 ± 0,4 % | 4,6 ± 0,4 % | 9,5 ± 0,5 % |

**Lecture.**
- *Rentiers* : le seuil est dépassé sur les cellules fines (plus de cinq erreurs types). Sur le cumul, le dépassement est plus faible (deux erreurs types et demie).
- *Ordinaire* : la mesure ne permet pas de conclure.
- *Témoin* : mêmes cellules et mêmes expositions, décès tirés dans la loi de Poisson. Le niveau y est respecté, ce qui désigne l'exposition interrompue comme cause.
- Le suivi ne rend pas ce test : seule la validation est concernée.

**Protocole.**
- Simulateur `surv.R` de l'avis `2026-12-31-suivi-experience-khi2-niveau-reel-actuary.md` : têtes en temps continu, force constante par année d'âge, suivi de deux ans, deux segments. Rentiers : population stationnaire de 60 ans et plus, 1 700 têtes par jeu. Ordinaire : entrées de 40 à 80 ans, rachats, 4 500 têtes par jeu.
- Tests par `statistiques_validation()` de `tablexp`, relation `independante`, 199 réplications.
- Graines : 71 300 011 (portefeuilles), 71 300 012 (jeux), 71 320 001 à 71 321 000 (réplications).
- R 4.3.3, machine de session, hors plateforme de référence et hors CI ; code installé identique à `32bb19d`.

**Limites.**
- Une loi de mortalité, deux portefeuilles, une taille. La relation `positionnee` n'a pas été mesurée pour ce test.
- Les graines des réplications sont reprises d'un lot de 1 000 jeux à l'autre, et d'un test à l'autre d'un même jeu : l'erreur de Monte-Carlo indiquée suppose des jeux indépendants, ce qui n'est qu'approché.
- Mesure exploratoire, sans règle de lecture écrite d'avance.

## 4. Décès sans exposition sous une recette en lignes

**Quand [V].** `suivre_experience()`, recette `lignes_dates_completes`, une tête seule à son âge :

| Jour du décès | Sans année | Par année |
|---|---|---|
| anniversaire | sans exposition | sans exposition |
| entrée, ou premier jour de la période | sans exposition | sans exposition |
| 1er janvier | comparé | sans exposition |
| veille d'anniversaire, deuxième jour de la période | comparé | comparé |

**Ordre de grandeur [D].** Un anniversaire tombe un jour sur 365. Environ 0,3 % des décès au plus peuvent donc être touchés, et 0,55 % avec le découpage par année. Il faut en plus que la cellule n'ait aucune autre exposition.

**Mesure [S].** Part des décès classés `evenement_sans_exposition`, environ 264 000 décès par ligne.

| Têtes par portefeuille | Décès par portefeuille | Sans année | Par année |
|---|---|---|---|
| 50 | 6,6 | 0,09 % (230 décès) | 0,24 % (639) |
| 200 | 26 | 0,03 % (73) | 0,07 % (180) |
| 1 000 | 132 | 0,005 % (13) | 0,01 % (30) |

**Protocole.** Rentiers de 60 ans et plus, tous présents au début, deux segments, suivi de trois ans, dates au jour, années de 365 jours. Calcul hors du moteur ; graine 71 330 001 ; R 4.3.3.

**Limites.** Une loi, un type de portefeuille. Des dates conventionnelles, naissances ou décès mis au 1er janvier, peuvent augmenter cette part : non mesuré.

**Conséquence.** Le rapport est abaissé, de façon négligeable devant un intervalle de ± 16 % à 150 décès. Ces décès restent comptés dans `non_compares` et cités par un avertissement.

## 5. `lignes_issue_inconnue` : définition élargie

Un agrégat déjà exclu par le plan, qui porte plus de 2 147 483 647 décès, compte désormais parmi les lignes « dont on ne sait pas si elles portent un décès, ou combien », au lieu de faire refuser le suivi. **Définition validée** : un nombre aberrant sur une ligne écartée n'est pas une information. La somme de plusieurs nombres admissibles au-delà de cette limite reste un refus nommé. Aucun rapport, intervalle ni test n'en dépend [L].

- **Mention du rapport et `sec:suivi-observations`** : complétées, pour que le lecteur sache que ce nombre n'est dans aucune colonne de décès.
- **Statut `lignes_exclues`** : inchangé ici, car R37 et R38 le figent ; à compléter avec #667.
- **Avertissements** : aucun ne lit cette colonne.

## 6. Compléments proposés pour #667 (accord du mainteneur)

1. **Titre** : « la p de Monte-Carlo du X², et plus faiblement du G² et de Wilcoxon, rejette trop une table vraie quand des cellules ont très peu de décès attendus ».
2. **Contexte, G²** : 6,3 % (ordinaire) et 12,7 % (rentiers) sur des cellules par âge, année et segment (avis sur le X², mesure 2).
3. **Contexte, Wilcoxon** : 7,5 ± 0,5 % chez les rentiers sur ces cellules, 4,2 ± 0,4 % à exposition fixe ; ordinaire, 5,8 ± 0,4 %, sans conclusion possible (§ 3). Ces deux tests ne sont rendus que par la validation.
4. **Critère d'acceptation** : même critère de niveau pour le G² et Wilcoxon, ou limite écrite dans leurs statuts si leur statistique n'est pas corrigée.
5. **Statut `lignes_exclues`**, à la régénération de R37 et R38, remplacer « un agrégat pour ses événements. » par : « un agrégat pour ses événements, sauf si leur nombre est illisible ou hors de la plage des entiers : la ligne est alors d'issue inconnue. »

## 7. Non vérifié

- `tab:lois-usuelles-suivi`, `tab:khi2-niveau-suivi` et `tab:puissance-suivi` n'ont pas été rejoués ; les deux derniers ont été relus contre l'avis sur le X².
- PDF non recompilé. Textes réglementaires des mentions : du ressort de `regulatory`.
