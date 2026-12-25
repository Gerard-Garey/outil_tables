# Textes du positionnement pondéré et de l'étape (3) : réponses à `coder-approfondi` (#632)

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026. Lecture seule de l'arbre de travail (code de l'étape (2), non commité, sur `2856b86`). Textes nouveaux évalués sous les deux porteurs, hors plateforme de référence.*

## 1. Mentions du positionnement : remplacer

Sous le rôle, `positionnement_methode` est **fausse** pour la table produite. `positionnement_forme` l'est en partie : elle dit que l'étape validation « mesure » l'écart de forme. Mon texte de `positionnement_pondere` supposait θ déjà défini : il est repris pour se suffire.

**Règle sous le rôle** : rendre `positionnement_pondere`, puis `positionnement_forme_ponderee` (clé nouvelle), puis `positionnement_ecart_note`, inchangée. Ne rendre ni `positionnement_methode` ni `positionnement_forme`. Sans le rôle, rien ne change.

```r
positionnement_pondere = paste(
  "Positionnement par SMR pondéré par les montants (etapes/positionnement/parametres/methode) : pour chaque segment, theta^w =",
  "D^w / A^w (etapes/positionnement/resultat/smr_pondere), où D^w est la somme des montants des", vt("pluriel"), "observés et A^w =",
  "somme des E^w_x (-ln(1 - q~_x)) le montant attendu sous la table de référence, sur les montants exposés des cellules de la",
  "plage d'âges déclarée (etapes/positionnement/parametres/plage_ages). La table positionnée vaut q_x = 1 - (1 - q~_x)^theta^w aux",
  "seuls âges de cette plage : elle multiplie par theta^w", vt("force"), "de la référence, supposée constante sur chaque année",
  "d'âge. Hors de la plage, rien n'est produit. Le facteur non pondéré theta = O / A, O et A étant les nombres", vt("de_pluriel"),
  "observés et attendus (etapes/positionnement/resultat/smr), est restitué à côté et n'entre pas dans la table. Les deux facteurs",
  "n'estiment pas la même grandeur si", vt("mortalite"), "dépend du montant ; leur écart peut aussi ne tenir qu'au hasard, et",
  "l'outil ne le teste pas."),
positionnement_forme_ponderee = paste(
  "La méthode suppose que", vt("mortalite"), "du segment, pondérée par les montants, a, sur la plage, la forme de la table de",
  "référence à un facteur près. Les deux intervalles de theta^w et de la table positionnée ne couvrent que l'incertitude sur ce",
  "facteur, non l'écart de forme. Ils se lisent comme ceux des taux pondérés de l'étape brut : lire concentration_montant avant les",
  "bornes. Aucun verdict ni seuil. L'écart à la note de méthode, décrit ci-après pour theta et E^c, vaut de même pour theta^w et",
  "E^w."),
```
Les deux clés diffèrent entre `tete` et `contrat` : les ajouter aux entrées visées de `test_vocabulaire_rapport.R`. **ADR 0012, annotation (a)** : `architect` y note ce remplacement, qui ne concernait que la validation.

**Autres mentions rendues sous le rôle**

| Mention | Verdict |
|---|---|
| `positionnement_ecart_note` | juste ; renvoi donné par `positionnement_forme_ponderee` |
| `validation_unite_contrat` | juste pour les décomptes ; le cas des montants est dans les statuts (`SANS_TETE`) |
| Titre de l'étape, `table_non_fermee`, `zone_*`, `hypothese_*`, `zone_fermee_best_estimate`, `table_apres_marge` | aucune fausse |
| Zone fermée : « les tests de fidélité […] ne couvrent pas ces âges » | non fausse, mais **trompeuse** : laisse croire à des tests ailleurs, notamment dans un CSV lu seul |

Pour ce dernier point, une phrase de plus dans `table_ponderee_4` :
```r
table_ponderee_4 = paste(
  " de réassurance. La table dépend de la répartition des montants entre les assurés du portefeuille observé : elle",
  "ne se transpose pas, sans justification, à une autre définition du montant, à un portefeuille dont les montants",
  "sont répartis autrement, ni à un calcul en nombre de têtes. Sous cette pondération, aucun test de fidélité aux observations",
  "n'est calculé. Le moteur ne vérifie pas la définition déclarée."),
```
La phrase est vraie avant comme après #633. `regulatory` est à informer, sans attendre : aucun texte juridique n'est touché.

## 2. Critère 10 : exception confirmée, à resserrer

« q = q~ exactement » vise les âges où q~ vaut 0 ou 1. L'image par θ^w y rend q~ quel que soit θ^w : c'est une identité, non une propriété d'estimation. Écrire l'exception en retirant la chaîne littérale « (q = q~ exactement) » avant la recherche, plutôt qu'en exemptant tout le statut de `qx`.

## 3. Textes ajoutés sans avis

- **« theta^w » dans `qx_arrondi_un` et `positionnement_ages_sans_cellule_retenue` : visé.** C'est le facteur dont la table est l'image. Dans la phrase générale « theta (-ln(1 - q~)) >= 54 ln 2 », theta désigne tout facteur : ne pas la changer.
- **Renvoi de `positionnement_sans_deces` à `validation` : acceptable** jusqu'à #633, dans la même branche. **Condition** : si la branche était fusionnée après l'étape (3) (coupe de secours du plan), supprimer la phrase « L'étape validation […] exposé. » avant la fusion.

## 4. Étape (3)

**À changer sous le rôle**

| Lieu | Défaut | Texte |
|---|---|---|
| Statuts `attendus` et `intervalle` de Denuit-Goderniaux, Kannisto K1 et Coale-Kisker | décomptes et « intervalle exact de Poisson » | `NON_CALCULE`, déjà prévu |
| **Statuts pondérés des bornes sous `coale_kisker`** | **erreur de mes corrections, § 2.3** : elles parlent d'une « plage d'ajustement » que cette procédure n'a pas | ci-dessous |
| Mention `fermeture_portee` | trompeuse, comme la zone fermée | la garder ; compléter `fermeture_ponderee`, ci-dessous |
| Refus `niveau_fermeture_invalide` (`R/fermeture.R:965`) | « l'intervalle exact de Poisson » ; `valider_plan()` ne connaît pas le rôle | rédaction neutre, ci-dessous |
| Catalogue des paramètres, `fermeture` / `niveau` (`R/construire_table.R:291`) | même cause | ci-dessous |

```r
# STATUTS_FERMETURE_MONTANTS, sous coale_kisker seulement ; les autres méthodes gardent le texte des corrections
bornes_fay_feuer_ponderees = paste(REGIME_MONTANTS, ": intervalle gamma de Fay-Feuer de D^w / A^w, à table fixée ;", HORS_REGIME_FF,
  "il porte sur D^w / A^w, non sur la loi de fermeture, et néglige l'incertitude de la table ; non calibré aux âges de la fenêtre de",
  "pente lus par la procédure (à travers la table construite) ; ailleurs, contrôle de faible puissance ; aucun verdict ;",
  INDEP_MONTANTS),
bornes_asymptotiques_ponderees = paste(REGIME_MONTANTS, ": intervalle log-normal de D^w / A^w, à table fixée ;", HORS_REGIME_LN,
  "mêmes limites que l'intervalle de Fay-Feuer aux âges de la fenêtre de pente et ailleurs ; aucun verdict ;", INDEP_MONTANTS)

fermeture_ponderee = paste(
  "Pondération par les montants : les observations de la zone fermée sont rapprochées de la table en montants",
  "(etapes/fermeture/resultat/observations_ages_ponderees et observations_groupes_ponderees) ; les tables en décomptes ne portent",
  "ni attendu ni rapport, la table étant pondérée. Sous cette pondération, aucun test de fidélité aux observations n'est calculé,",
  "ni dans la zone fermée ni en deçà."),

# niveau_fermeture_invalide : seul le début change, pour toutes les constructions
"Fermeture : le niveau des intervalles sur les observations en zone fermée"
# catalogue, fragment à remplacer
"intervalle des observations en zone fermée (exact de Poisson ; en montants, gamma de Fay-Feuer et log-normal) et, sous kannisto_k2, intervalles"
```
Dans `R/fermeture.R` et ce catalogue, garder les échappements `\u`. Le catalogue est repris dans la documentation : à ajouter à la surface d'impact.

**Lus, à ne pas changer**
- **Fermeture** : autres statuts des trois méthodes, sensibilité, sorties, avertissement `coale_kisker_pente_negative`.
- **Marge** : statuts et mentions. Ils renvoient à `table/sorties`, qui porte le complément de pondération.
- **Cohérence** : statuts et mentions. « Autres critères influant sur le risque » couvre déjà le montant ; « environ theta^2 » vaut pour tout facteur.
- **Comparaison** : statuts et mentions existants ; les deux mentions déjà spécifiées suffisent.

## Retour

- **Statut** : `complet`.
- **Résultat** : deux mentions remplacées sous le rôle ; critère 10 confirmé, resserré ; « theta^w » visé ; renvoi à `validation` admis sous condition ; cinq textes à changer à l'étape (3), dont une erreur de ma spécification sous Coale-Kisker.
- **Preuves**
  - *Vérifiées* : lecture du diff et des mentions et statuts des cinq étapes ; mentions nouvelles évaluées : ni « exact » ni « $ », aucun mot du décès ni de la mortalité sous `contrat`.
  - *Hypothèse* : aucune.
  - *Non vérifiées* : rendu dans `ecrire_rapport()` ; tests qui épinglent les textes modifiés ; code de l'étape (2), qui relève d'`audit`.
- **Informations manquantes** : aucune.
- **Décisions non résolues** : aucune pour le mainteneur.
- **Critères déclenchés** : aucun. Aucun taux, table ni verdict ne change. Par lecture, R1 à R32 ne contiennent pas ces textes : mentions et messages sont hors de l'objet, les statuts nouveaux propres au rôle ; à confirmer par le relevé.
- **Prochaine action recommandée** : `coder` porte les §§ 1 et 2 dans le commit b, le § 4 dans le commit c ; `audit` relit ces retouches ; `architect` met à jour l'annotation de l'ADR 0012.

Aucune écriture dans le dépôt ni sur GitHub.
