# Visa de l'annotation du 24/12/2026 de l'ADR 0027 (B73, étape (0″))

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026. Lecture seule sur `d5216e3`. Porte sur les points (b), (g) et (h), les points (d) à (f), (i) et (j), et « Non calculé sous pondération » de `CONTEXT.md`.*

## 1. Fidélité : oui, avec quatre corrections

Les formules, champs, états, noms, lieux et ordres de mes corrections y sont. Le lieu des statuts retenu me convient, comme le nom `statuts_sommes_montants()`. La définition de `CONTEXT.md` est fidèle et visée sans changement.

| N° | Lieu | Texte actuel | Texte à écrire |
|---|---|---|---|
| V1 | (b), champ de la garde d'entrée | « `validation` : l'ensemble, et tout sous-groupe qui a au moins une cellule retenue, **par décompte**, jamais par A^w > 0. » | « `validation` : l'ensemble, tout sous-groupe qui a au moins une cellule retenue, **par décompte**, jamais par A^w > 0, **et le reste du segment quand l'intervalle du sous-groupe est calculé**. » |
| V2 | (b), identité des montants | « **Identité des montants** (validation) : » | « **Identité des montants** (`positionnement` et `validation`, comme l'identité des décomptes) : ». Ajouter en fin : « Trois diagnostics sous le rôle : `evenements_ponderes_sans_attendu`, `evenements_ponderes_hors_plage`, `evenements_ponderes_total` (spécification B73, § 5). » |
| V3 | (e), statuts de la fermeture | « les lignes en montants s'y ajoutent en fin, sous des noms de grandeur distincts. » | « sous le rôle, les lignes `attendus` et `intervalle` prennent le texte « non calculé », `au_dela_fin_table` est inchangée, et les lignes en montants s'ajoutent en fin, sous des noms de grandeur distincts (corrections B73, § 2.2). » |
| V4 | (b), (g), (h) | « Réponse : en attente » ; mentions des deux variantes | voir ci-dessous |

**Pourquoi V1 et V2 comptent**
- V1 : sans la garde du reste, ses sommes entrent non contrôlées dans la formule. La garde de sortie rattraperait le défaut, mais citerait la mauvaise grandeur.
- V2 : `coder` omettrait le contrôle au positionnement, l'étape qui forme la table.

**V4, réponses du mainteneur du 24/12/2026 (numéros M à attribuer par `architect`)**
- **(g), partie d'un seul segment** : « Réponse du mainteneur : **(a), les deux intervalles côte à côte**. La variante (b) n'est pas codée ; elle reste le repli de la règle R2 du constat (6), sur décision du mainteneur. »
- **(h), `table_ponderee_certification`** : « Réponse du mainteneur : **(a), l'outil ne prend pas parti**. Le texte confirmé par `regulatory` est codé tel quel. »
- **(h), dernière puce** : « La fin de `validation_ponderee` est celle de la variante (a). »
- **(b)** : « sous la variante (a) de Q-M1 » et « variante (a) seulement » deviennent sans condition. Retirer « Sous (b), rien n'est extrait. »

## 2. Chiffres dans les statuts : les retirer dès l'étape (4)

**Retenu : une formulation sans chiffre.** Mes corrections, § 2.3 et § 3, sont amendées sur ce point.

- **Ils ne valent que pour leurs scénarios.** « 3 % » vient d'un scénario de la relecture que le constat (6) ne rejoue pas ; « 80 à 87 % », de têtes à un à trois contrats de même montant. Un statut n'a pas la place de le dire.
- **« De 95 à 100 % » se lirait comme une garantie**, ce que nous interdisons.
- **Ils seraient figés deux fois.** Les statuts sont dans l'objet, donc dans R33. Un écart à l'étape (6) obligerait à reprendre le code pour un texte.
- Les statuts du taux pondéré de B72 n'en portent pas non plus.

**Les chiffres vont dans la documentation**, à l'étape (7), avec scénario, réplications et erreur de Monte-Carlo, tirés du constat (6). Pour le cas sans identifiant de tête, y joindre la formule 2Φ(z √(Σk / Σk²)) − 1. L'ordre de grandeur demandé par la relecture (C10) y est donc bien écrit.

**Textes retenus** (évalués ; aucun chiffre de couverture, aucun « exact ») :

```r
# SANS_TETE["bornes"]
paste("; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats ; la couverture de",
  "l'intervalle peut alors être nettement inférieure au niveau (constat de simulation), d'autant plus que les contrats d'une",
  "même tête sont nombreux")

SOUS_GROUPE_A <- c(
  fay_feuer = paste(REGIME_SOUS_GROUPE, ": partie d'un seul segment ; intervalle du rapport du sous-groupe au segment entier, qui tient",
    "compte de l'estimation de theta^w sur les mêmes montants : quantiles de la part p = G_b / (G_b + G_r), G_b et G_r lois",
    "gamma de mêmes moyenne et variance que les montants d'événements du sous-groupe et du reste du segment, l'une augmentée du",
    "plus grand montant selon la borne, divisés par part_attendus ; à montants par unité d'observation tous égaux, intervalle",
    "binomial conditionnel des décomptes ; hors de ce régime, couverture non garantie, le plus souvent supérieure au niveau",
    "(constat de simulation) ; il porte sur l'écart de forme, non sur le niveau de la table ; aucune correction de multiplicité",
    NON_PRODUITES_SOUS_GROUPE, INDEP_MONTANTS),
  asymptotique = paste(REGIME_SOUS_GROUPE, ": partie d'un seul segment ; même rapport, quotient des montants d'événements du",
    "sous-groupe et du reste du segment de loi approchée log-normale ; hors de ce régime, l'intervalle peut être beaucoup trop",
    "étroit quand les montants sont dispersés (constat de simulation) ; non défini sans événement dans le sous-groupe ou dans le",
    "reste ; il porte sur l'écart de forme, non sur le niveau de la table ; aucune correction de multiplicité",
    NON_PRODUITES_SOUS_GROUPE, INDEP_MONTANTS))
```

Les autres textes des corrections, § 2.3 et § 6, sont inchangés. L'étape (6) ne peut modifier ces statuts que si ses règles d'arrêt se déclenchent.

## 3. Visa

**Accordé sous corrections** : V1 à V4, et les deux textes du § 2. Aucune ne change une formule ni un résultat. Une fois qu'elles sont portées, l'étape (1) peut commencer, sans nouvelle consultation de ma part.

## Retour

- **Statut** : `complet`.
- **Résultat** : visa sous corrections ; définition de `CONTEXT.md` visée ; chiffres de simulation retirés des statuts et renvoyés à la documentation.
- **Preuves**
  - *Vérifiées* : lecture de l'annotation contre mes corrections, §§ 1.3, 1.4, 2.1 à 2.3, 3 et 6, et contre la spécification, § 5 ; textes du § 2 évalués.
  - *Rapportées par la session* : les deux réponses du mainteneur.
  - *Non vérifiées* : les annotations des autres ADR (0012, 0015, 0020, 0023, 0024, 0025) et les corps modifiés de #632 et #633, non relus ici.
- **Informations manquantes** : articles de Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou, toujours non lus ; sans effet sur le code.
- **Décisions non résolues** : aucune sur Q-M1 ni Q-R1. L'acceptation de l'annotation elle-même revient au mainteneur, si elle n'est pas déjà donnée ; les visas de (R1) et de (R2) restent à demander.
- **Critères déclenchés** : aucun.
- **Prochaine action recommandée** : `architect` porte V1 à V4 et amende le renvoi aux textes (ordre de priorité : le présent visa, puis les corrections) ; la session publie #632 et #633 dans la variante (a) ; puis l'étape (1).

Aucune écriture dans le dépôt ni sur GitHub.
