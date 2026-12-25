# Corrections de la spécification de B73 après la relecture sous Fable (étape (0″))

> *Rapport de l'agent `actuary-approfondi` (IA), 24 décembre 2026, pour #632, #633 et #628. Lecture seule sur `2e0a381` ; moteur à `eb10c2a`, R 4.3.3, hors plateforme de référence.*
>
> **Prime** sur `2026-12-24-b73-specification-actuary.md` (« la spécification ») et `2026-12-24-b73-textes-visa-actuary.md` (« le visa ») là où il s'y substitue. Remplacés : spécification, § 1.3, § 1.5 (états), § 2 (colonnes et statuts), § 3 (plan du constat), § 4 (colonnes), § 5 (garde), § 7.1 à 7.4 (statuts, sauf `HYPOTHESE_VALIDATION_PONDEREE`, `suffixe`, `positionnement_modele_pondere` et `validation_ponderee_sans_tirage`, inchangés), § 7.5 (`positionnement_pondere`, `validation_ponderee`) ; visa : `orientation_refus` et une phrase de `table_du_moment`. Noms : ceux de l'ADR 0027 (c).

**[V]** mesuré ; **[D]** démontré ; **[H]** hypothèse. EMC : √(c (100 − c) / R), en points. FF : Fay-Feuer. LN : log-normal.

## 0. Sort des constats

| N° | Sort | Raison |
|---|---|---|
| C1 | **accepté, un point amendé** | trois `NaN` reproduits. Amendement : un groupe de fermeture sans âge exposé reste `attendus_nuls`, il n'est pas refusé |
| C2 | **accepté** | § 2 |
| C3 | **accepté** | § 3 |
| C4 | **accepté** | c_réf exacts recalculés, identiques aux siens |
| C5 | **accepté** | § 6 |
| C6 | **accepté** | borne d'arrondi exacte ; § 6 |
| C7 | **amendé** | définition et mention élargies ; les statistiques restent retirées, § 6 |
| C8 | **accepté** | valeur calculée, non posée |
| C9 | **accepté** | complément posé dans `table_finale()`, à la formation de `avant` |
| C10 | **accepté** | fourchette « de 80 à 87 % », appuyée par une formule, § 6 |
| C11 | **accepté** | § 6 |
| C12 | **accepté** | § 6 |
| C13 | **amendé** | le sens est mesuré et démontré pour l'effet de survie : le texte le dit au lieu de « en général » |
| C14 | **accepté** | limite écrite, huit scénarios ajoutés |

Aucun refus de fond. Je conserve ma recommandation (a) sur Q-M1.

## 1. C1 : bornes et gardes

### 1.1 Constat vérifié [V]

| Cas | Ancienne garde | Ancienne forme |
|---|---|---|
| b sans décès, montant 1e-165 | passe | FF sup. `NaN` |
| r sans décès, montant 1e-165 | passe | FF inf. `NaN` |
| b : 10 décès de 1e153 ; r : 1 décès de 1e-153 | passe | FF sup. `NaN` |

### 1.2 Formules finales

Notations : y = D^w, v = V, w = w_M. Indices b (sous-groupe) et r (reste du segment). π = `part_attendus`. α = 1 − niveau.

```r
# Module brut ; appelée par taux_poisson_pondere() et par la formule du sous-groupe.
# w NULL : loi de mêmes moyenne et variance estimées ; sinon, augmentée du plus grand montant.
loi_gamma_montants <- function(y, v, w = NULL) {
  if (is.null(w)) return(list(forme = y^2 / v, echelle = v / y))
  f <- (y + w)^2 / (v + w^2); e <- (v + w^2) / (y + w)
  nul <- y == 0; f[nul] <- 1; e[nul] <- w[nul]        # sans passer par w^2
  list(forme = f, echelle = e)
}
# Module validation ; variante (a) de Q-M1 seulement. Vecteurs ; yb + yr > 0.
bornes_sous_groupe <- function(yb, vb, wb, yr, vr, wr, pi_b, niveau) {
  n <- length(yb); alpha <- 1 - niveau; z <- stats::qnorm(alpha / 2, lower.tail = FALSE)
  fi <- fs <- li <- ls <- rep(NA_real_, n); kb <- yb > 0; kr <- yr > 0
  part <- function(q, qc, eb, er) eb * q / (eb * q + er * qc)
  fi[!kb] <- 0
  g <- loi_gamma_montants(yb[kb], vb[kb]); h <- loi_gamma_montants(yr[kb], vr[kb], wr[kb])
  fi[kb] <- part(stats::qbeta(alpha / 2, g$forme, h$forme),
                 stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE), g$echelle, h$echelle)
  fs[!kr] <- 1
  h <- loi_gamma_montants(yb[kr], vb[kr], wb[kr]); g <- loi_gamma_montants(yr[kr], vr[kr])
  fs[kr] <- part(stats::qbeta(alpha / 2, h$forme, g$forme, lower.tail = FALSE),
                 stats::qbeta(alpha / 2, g$forme, h$forme), h$echelle, g$echelle)
  k <- kb & kr
  s <- z * sqrt((sqrt(vb[k]) / yb[k])^2 + (sqrt(vr[k]) / yr[k])^2); u <- yr[k] / yb[k]
  li[k] <- 1 / (1 + exp(s) * u); ls[k] <- 1 / (1 + exp(-s) * u)
  list(fi = fi / pi_b, fs = fs / pi_b, li = li / pi_b, ls = ls / pi_b)
}
```

- **`taux_poisson_pondere()`** : seules les expressions de forme et d'échelle sont remplacées, par `loi_gamma_montants(y, v)` et `loi_gamma_montants(y, v, w)`. La borne à D = 0 garde sa ligne actuelle, −ln(α/2) w_M / E^w.
- **`rapport_oa`** = `evenements_ponderes / attendus_ponderes`, toujours **calculé**, jamais posé à 1 (C8).

### 1.3 Garde d'entrée

Refus `ponderation_hors_plage`, module de l'étape appelante. Dans cet ordre, `details = list(grandeur, valeur)` :

| Condition de refus | Grandeur citée |
|---|---|
| A^w non fini (`NaN` compris) ou < `.Machine$double.xmin` | `attendus_ponderes` |
| (D^w + w_M)² non fini | `evenements_ponderes` |
| ((D^w + w_M) / A^w)² non fini | `attendus_ponderes` |
| D ≥ 1, et V < `.Machine$double.xmin` ou w_M² / V non fini | `somme_carres_montants` |
| sous `positionnee`, partie d'un seul segment : 1/π non fini | `part_attendus` |

**Champ**
- `positionnement` : chaque segment.
- `validation` : l'ensemble ; chaque sous-groupe ayant au moins une cellule retenue, **par décompte**, jamais par A^w > 0 ; le reste du segment, quand l'intervalle du sous-groupe est calculé.
- `fermeture` : groupes `remplacee` et `extrapolee` ayant au moins un âge exposé (E^w > 0) ; chaque ligne par âge exposée hors ω. Sans âge exposé, le groupe est `attendus_nuls` (ou `ensemble_vide`), sans garde.
- Groupe `au_dela_fin_table` : aucun attendu ; seulement des sommes finies.

### 1.4 Garde de sortie

Mêmes motif et module, grandeur citée `rapport_oa` (`smr` à l'étape `positionnement`). Pour chaque ligne à rapport produit, tolérance relative t = 1e-12 :
1. rapport et bornes produites finis ;
2. 0 ≤ borne inf. ≤ rapport (1 + t), et rapport ≤ borne sup. (1 + t), pour FF puis LN ;
3. sous `positionnee`, partie d'un seul segment : borne sup. ≤ (1 + t) / π.

Une ligne par âge n'est contrôlée que sur son rapport.

**[V]** Sur 100 000 entrées aléatoires (montants de 1e-160 à 1e160, quatre niveaux de 1e-6 à 0,999999), 4 299 refusées, 95 701 admises, **aucune** sortie non finie ou hors d'ordre.

### 1.5 Cas de test

r ordinaire : D = 3, D^w = 300, V = 30 000, w_M = 100, A^w = 400. Niveau 95 %. Triplets : D^w ; V ; w_M.

| Cas | Entrées | Attendu |
|---|---|---|
| T1 | b : D = 24 ; 2,4e154 ; 2,4e307 ; 1e153 ; A^w 1e154 | refus, `evenements_ponderes` |
| T2 | b : D = 0, w_M = 1e-165, A^w = 1e-163 | rapport 0 ; FF [0 ; 0,0967980757341] ; LN `NA` |
| T3 | b ordinaire ; r : D = 0, w_M = 1e-165, A^w = 1e-163 | rapport 1 ; FF [1 ; 1] ; LN `NA` |
| T4 | b : D = 10 ; 1e154 ; 1e307 ; 1e153 ; A^w 1e154. r : D = 1 ; 1e-153 ; 1e-306 ; 1e-153 ; A^w 1e-152 | rapport 1 ; FF [1 ; 1] ; LN [1 ; 1] |
| T5 | b : cellule retenue, A^w = 0 | refus, `attendus_ponderes` |
| T6 | b : A^w = `NaN` | refus, `attendus_ponderes` |
| T7 | b : D = 0, w_M = A^w = 1e-300 ; r : A^w = 1e10 | refus, `part_attendus` |
| T8 | ligne par âge : D = 1, D^w = w_M = 1e150, A^w = 1e-200 | refus, `attendus_ponderes` |
| T9 | b : D = 0, w_M = 50, A^w = 100 | rapport 0 ; FF [0 ; 2,73753193671] |
| T10 | b : D = 1 ; 1 000 ; 1e6 ; 1 000 ; A^w 800 | rapport 1,15384615385 ; FF [0,0895564689324 ; 1,46471784322] ; LN [0,38619393129 ; 1,4546074904] |

### 1.6 Rien d'autre ne bouge [V]

| Contrôle | Résultat |
|---|---|
| Jeu du § 6, quatre configurations, avec et sans segmentation | écart relatif ≤ 2,6e-16 |
| R33, six tranches | écart relatif ≤ 3,2e-16 |
| `taux_poisson_pondere()` après extraction, 149 cellules de R32 | `identical()` |
| Montants égaux, contre les bornes binomiales du moteur | écart relatif ≤ 1,3e-15 |
| Entrées perturbées de 2e-14 | bornes déplacées de 2,0e-13 au plus : la classe 1e-10 est maintenue |

Les valeurs du § 6 et du § 8 de la spécification restent donc valables, configuration d comprise.

## 2. C2 : colonnes et statuts

### 2.1 Colonnes, dans l'ordre

Règle unique : décompte, montants, exposition, attendus, carrés, maximum, rapport, bornes, descriptifs, état.

| Table | Colonnes |
|---|---|
| `positionnement`, `smr_pondere` | clés de segmentation, `evenements`, `evenements_ponderes`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `smr`, `borne_inf_fay_feuer`, `borne_sup_fay_feuer`, `borne_inf_asymptotique`, `borne_sup_asymptotique`, `concentration_montant`, `deces_effectifs`, `etat` |
| `positionnement`, `cellules_montants` | clés, `age`, `annee` (si `par_annee`), `evenements`, `evenements_ponderes`, `exposition_centrale_ponderee`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `etat` |
| `validation`, `cellules_montants` | idem, `tranche_age` avant `etat` |
| `validation`, `rapport_oa_pondere` | colonnes de `smr_pondere` sans les clés, `rapport_oa` à la place de `smr` |
| `validation`, `sous_groupes_ponderes` | clés de `sous_groupes` : `regroupement`, clés de segmentation, `tranche_debut`, `tranche_fin`, `annee` (si `par_annee`), `cellules_retenues` ; puis `evenements`, `evenements_ponderes`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `part_attendus`, `rapport_oa`, quatre bornes, `concentration_montant`, `concentration_montant_reste` (**(a) seulement**), `deces_effectifs`, `etat` |
| `fermeture`, `observations_ages_ponderees` | clés, `age`, `etat`, `evenements`, `evenements_ponderes`, `exposition_centrale_ponderee`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `rapport_oa`, `etat_observation` |
| `fermeture`, `observations_groupes_ponderees` | clés, `groupe`, `ages`, `age_min`, `age_max`, `evenements`, `evenements_ponderes`, `exposition_centrale_ponderee`, `attendus_ponderes`, `somme_carres_montants`, `montant_maximal`, `rapport_oa`, quatre bornes, `concentration_montant`, `deces_effectifs`, `etat` |

- `evenements`, `ages`, `age_*` et `cellules_retenues` : `integer`. Montants et rapports : `double`.
- `part_attendus` : renseignée pour une partie d'un seul segment, sous `positionnee` ; `NA` ailleurs. `concentration_montant_reste` : de même, et `NA` sans événement dans le reste.
- Groupe `au_dela_fin_table` : `ages` compte les âges > ω qui ont une exposition ou un événement. Attendus, rapport, bornes, concentration et décès effectifs `NA`.
- `ensemble_vide` : `ages` à 0, le reste `NA`, comme aujourd'hui.

### 2.2 Lieu des statuts (proposition, `architect` l'arrête)

| Étape | Lieu | Règle |
|---|---|---|
| `positionnement` | `parametres$statuts` (`table`, `grandeur`, `statut`) | une ligne **par colonne** ; lignes `smr_pondere` après celles de `smr` ; lignes `table_positionnee` remplacées, sauf `qx_reference` |
| `validation`, tables nouvelles | **`parametres$statuts_montants`**, sous le rôle seulement (`table`, `grandeur`, `statut`), pour `rapport_oa_pondere` et `sous_groupes_ponderes` | une ligne par colonne, texte selon la relation |
| `validation`, tables en décomptes | `statistiques$statut` et `parametres$statuts_sous_groupes` | texte `NON_CALCULE` pour chaque grandeur à l'état (a) du § 2 de la spécification, et pour les p-valeurs de sous-groupe sous `independante` ; sinon inchangé |
| `fermeture` | `parametres$statuts` (`grandeur`, `statut`) | lignes `attendus` et `intervalle` : `NON_CALCULE` ; `au_dela_fin_table` inchangée ; lignes de `STATUTS_FERMETURE_MONTANTS`, puis celles de `sommes_montants()`, ajoutées en fin |

- **Pourquoi pas `statuts_ponderes`** : ce nom est celui d'une fonction de `R/brut.R`.
- **`cellules_montants`** : aucune ligne propre. Colonnes recopiées de l'exposition, sauf `attendus_ponderes`, décrite par la ligne de même nom.
- **`sans_tete`** (sans `id_tete`) : `SANS_TETE` s'ajoute, par `paste(statut, ajout)`, aux lignes suivantes des trois étapes :
  - `bornes` : toute borne pondérée **produite**, FF et LN, y compris celles de `table_positionnee` ;
  - `somme_carres_montants`, `concentration_montant` (et `_reste`), `deces_effectifs`.
  - Jamais sur `evenements_ponderes`, `montant_maximal`, `attendus_ponderes`, `smr`, `rapport_oa` ni une borne `NA`. Les textes de `STATUTS_BRUT` ne changent pas.

### 2.3 Textes

**[V]** Textes évalués : aucun « exact », aucun « $ » ; sous `contrat`, aucune mention ne porte « décès » ni « mortalit ».

```r
REGIME_MONTANTS <- "asymptotique (plus grand montant au carré négligeable devant la variance de D^w)"
INDEP_MONTANTS <- "unités d'observation indépendantes (les têtes ; les contrats, sans identifiant de tête)"
HORS_REGIME_FF <- paste("hors de ce régime, couverture non garantie, le plus souvent supérieure au niveau (constat de simulation), des",
  "cas de couverture inférieure étant connus ;")
HORS_REGIME_LN <- paste("hors de ce régime, l'intervalle peut être beaucoup trop étroit quand les montants sont dispersés (constat de",
  "simulation) ; non défini à D = 0 ;")
SANS_TETE <- c(
  bornes = paste("; carrés sommés par contrat : variance sous-estimée et intervalle trop étroit si une tête a plusieurs contrats",
    "(constats de simulation, têtes à un à trois contrats de même montant : couverture de 80 à 87 % pour un niveau de 95 %)"),
  somme_carres_montants = "; carrés sommés par contrat : variance sous-estimée si une tête a plusieurs contrats",
  concentration_montant = paste("; carrés et plus grand montant pris par contrat : si une tête a plusieurs contrats, valeur",
    "différente de celle par tête, dans un sens non établi en général"),
  deces_effectifs = "; carrés sommés par contrat : valeur surestimée si une tête a plusieurs contrats")
# ou : "des cellules retenues du segment" (positionnement), "des cellules retenues" (validation),
#      "des âges du groupe" (fermeture)
sommes_montants <- function(ou) c(
  evenements = paste0("descriptif : D, nombre d'événements ", ou, ", non pondéré"),
  evenements_ponderes = paste("descriptif : D^w, somme des montants des événements", ou),
  somme_carres_montants = paste("descriptif : V, somme des carrés des montants des événements", ou, "; estime la variance de D^w"),
  montant_maximal = paste("descriptif : w_M, plus grand montant", ou, "(maximum des cellules, jamais leur somme)"),
  concentration_montant = "descriptif : w_M^2 / V ; d'autant plus petit que le régime asymptotique est proche ; aucun seuil ; NA à D = 0",
  deces_effectifs = paste("descriptif : (D^w)^2 / V, nombre d'événements de même montant qui donnerait à D^w le même coefficient de",
    "variation estimé ; trompeur tant qu'aucun des plus grands montants exposés n'est celui d'un événement ; aucun seuil ; NA à D = 0"))
# --- positionnement
STATUTS_SMR_PONDERE <- c(sommes_montants("des cellules retenues du segment"),
  attendus_ponderes = "descriptif : A^w = somme sur les cellules retenues de E^w mu~, mu~ = -ln(1 - q~) (log1p)",
  smr = paste("estimateur des moments (équation d'estimation) : theta^w = D^w / A^w ; convergent pour le rapport des montants",
    "d'événements espérés à ceux qu'attend la table de référence sur les mêmes montants exposés ; ce n'est pas un maximum de",
    "vraisemblance"),
  bornes_fay_feuer = paste(REGIME_MONTANTS, ": quantiles gamma de mêmes moyenne et variance estimées, borne supérieure augmentée du",
    "plus grand montant, divisés par A^w ;", HORS_REGIME_FF, INDEP_MONTANTS),
  bornes_asymptotiques = paste(REGIME_MONTANTS, ": theta^w exp(-+ z sqrt(V) / D^w), normal sur l'échelle de ln theta ;",
    HORS_REGIME_LN, INDEP_MONTANTS))
IMAGE_MONTANTS <- paste("image par q = 1 - (1 - q~)^theta, fonction croissante de theta : même couverture, même régime, mêmes réserves ;",
  "sous l'hypothèse de forme (force proportionnelle à celle de la référence) ; ne couvre pas l'écart de forme ;")
STATUTS_TABLE_POSITIONNEE_PONDEREE <- c(
  qx = paste("image de theta^w (etapes/positionnement/resultat/smr_pondere) par q = 1 - (1 - q~)^theta^w ; force de la référence",
    "multipliée par un facteur estimé en montants ; vaut 1 par arrondi si theta^w mu~ >= 54 ln 2 (état qx_arrondi_un)"),
  # qx : suivi de CLAUSE_ETENDUE_QX_POSITIONNEMENT
  bornes_exactes = "non produites sous le rôle « montant » : ces colonnes portent un intervalle établi sur des décomptes ; NA",
  bornes_asymptotiques = paste("bornes log-normales de theta^w,", IMAGE_MONTANTS, INDEP_MONTANTS),
  bornes_fay_feuer = paste("bornes de Fay-Feuer de theta^w,", IMAGE_MONTANTS, INDEP_MONTANTS))
# --- validation
RAPPORT_OA_MONTANTS <- c(
  independante = "descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée",
  ajustee_hors_outil = "descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table validée",
  positionnee = paste("descriptif : D^w / A^w, montants des événements observés sur montants attendus sous la table positionnée ; valeur",
    "calculée, égale à 1 par construction, à l'arrondi près, pour un segment entier et pour l'ensemble"))
BORNES_OA_MONTANTS <- list(
  independante = c(            # ensemble et sous-groupes
    fay_feuer = paste(REGIME_MONTANTS, ": table prise telle quelle ; quantiles gamma de mêmes moyenne et variance estimées, borne",
      "supérieure augmentée du plus grand montant, divisés par A^w ;", HORS_REGIME_FF, INDEP_MONTANTS),
    asymptotique = paste(REGIME_MONTANTS, ": table prise telle quelle ; (D^w / A^w) exp(-+ z sqrt(V) / D^w) ;", HORS_REGIME_LN,
      INDEP_MONTANTS)),
  ajustee_hors_outil = c(      # ensemble et sous-groupes
    fay_feuer = "non produites : nombre de paramètres estimés sur ces données non établi (ddl_non_etabli) ; NA",
    asymptotique = "non produites : nombre de paramètres estimés sur ces données non établi (ddl_non_etabli) ; NA"),
  positionnee_ensemble = c(    # rapport_oa_pondere seul
    fay_feuer = "non produites : rapport égal à 1 par construction (contraint_par_positionnement) ; NA",
    asymptotique = "non produites : rapport égal à 1 par construction (contraint_par_positionnement) ; NA"))
AUTRES_SOUS_GROUPES <- c(
  part_attendus = "descriptif : pi, part du sous-groupe dans les attendus pondérés de son segment ; NA hors d'une partie d'un seul segment",
  concentration_montant_reste = paste("descriptif : w_M^2 / V du reste du segment ; aucun seuil ; NA hors d'une partie d'un seul segment,",
    "ou sans événement dans le reste"))
NON_CALCULE <- paste("non calculé : construction pondérée par les montants ; grandeur établie sur des décomptes, à lire dans une",
  "construction sans le rôle « montant »")
# --- fermeture ; bornes_* : statut commun aux deux bornes, une ligne par grandeur ci-dessous
STATUTS_FERMETURE_MONTANTS <- c(
  attendus_ponderes = paste("A^w_x = E^w_x m_x, m_x = -ln(1 - q_x) de la table finale, tenue pour fixe ; montants des décès et montants exposés",
    "sommés sur les années sous une table par année"),
  rapport_oa_pondere = "descriptif : D^w / A^w, à table fixée ; non défini si A^w = 0",
  bornes_fay_feuer_ponderees = paste(REGIME_MONTANTS, ": intervalle gamma de Fay-Feuer de D^w / A^w, à table fixée ;", HORS_REGIME_FF,
    "il porte sur D^w / A^w, non sur la loi de fermeture, et néglige l'incertitude de la table ; non calibré aux âges remplacés de",
    "la plage d'ajustement, où la loi a été ajustée sur ces mêmes observations (à travers la table construite) ; aux âges",
    "extrapolés, contrôle hors échantillon, de faible puissance ; aucun verdict ;", INDEP_MONTANTS),
  bornes_asymptotiques_ponderees = paste(REGIME_MONTANTS, ": intervalle log-normal de D^w / A^w, à table fixée ;", HORS_REGIME_LN,
    "mêmes limites que l'intervalle de Fay-Feuer aux âges remplacés et extrapolés ; aucun verdict ;", INDEP_MONTANTS),
  au_dela_fin_table_pondere = paste("montants des décès et montants exposés aux âges supérieurs à ω, restitués sans attendu ni verdict : un",
    "montant exposé au-delà de ω contredit q_ω = 1"))
```
Dans `rapport_oa_pondere` et `sous_groupes_ponderes`, `attendus_ponderes` a pour statut, sous `independante` et `ajustee_hors_outil`, celui de `STATUTS_SMR_PONDERE` ; sous `positionnee` : « descriptif : A^w = somme sur les cellules retenues de E^w theta^w mu~, attendus de la table positionnée ». `R/fermeture.R` est évalué avant `R/outils.R` : ses littéraux accentués suivent la règle existante du fichier (échappements `\u`).

## 3. C3 : Q-M1, deux variantes complètes

**Commun aux deux** : ensemble et segments entiers, rapport calculé, bornes `NA`, `contraint_par_positionnement` ; sous-groupe de plusieurs segments dont un partiel, `bornes_non_definies` ; aucune cellule retenue, `aucune_cellule_retenue`. `positionnement`, `fermeture`, table finale et relations `independante` et `ajustee_hors_outil` identiques.

| Élément | (a) deux intervalles | (b) rapport seul |
|---|---|---|
| Partie d'un seul segment, bornes | FF et LN, § 1.2 | quatre `NA` |
| État de cette ligne | `produite` | `bornes_non_definies` |
| `part_attendus` | produite | produite |
| `concentration_montant_reste` | colonne présente | **colonne absente** |
| Fonction `bornes_sous_groupe()` ; garde du reste du segment | codées | non codées ; la garde sur 1/π demeure |
| `loi_gamma_montants()` | extraite | non extraite, `taux_poisson_pondere()` inchangée |
| Statut des bornes de `sous_groupes_ponderes` | `SOUS_GROUPE_A` | `SOUS_GROUPE_B`, pour les quatre colonnes |
| Mention `validation_ponderee` | fin (a), § 6 | fin (b), § 6 |
| Tolérances de `sous_groupes_ponderes` | 1e-12 ; **1e-10** pour les quatre bornes | 1e-12 partout ; aucune clé à 1e-10 |
| R33 | rapports et bornes de la spécification, § 8 | mêmes rapports ; bornes `NA`, état `bornes_non_definies` ; le reste identique |
| Cas de test du § 1.5 | tous | T1, T5 à T8 ; rapports seuls de T2 à T4, T9 et T10 |
| Critère « montants 1 : bornes FF égales aux bornes binomiales » (spécification, § 10, point 9) | maintenu, 1e-12 | retiré |
| Critère 3 de #633 | « sous-groupes conformes : FF et LN pour une partie d'un segment » | « sous-groupes conformes : rapport, bornes `NA`, `bornes_non_definies` » |
| Constat (6) | parties I, A, A+, B, B+ | parties B et B+, SMR agrégé seul |

```r
REGIME_SOUS_GROUPE <- paste("asymptotique (plus grand montant au carré négligeable devant la variance des montants d'événements, dans le",
  "sous-groupe et dans le reste du segment)")
NON_PRODUITES_SOUS_GROUPE <- paste("; non produites pour un segment entier ou une réunion de segments entiers",
  "(contraint_par_positionnement), ni pour un sous-groupe de plusieurs segments dont un partiel (bornes_non_definies) ; NA ;")
SOUS_GROUPE_A <- c(
  fay_feuer = paste(REGIME_SOUS_GROUPE, ": partie d'un seul segment ; intervalle du rapport du sous-groupe au segment entier, qui tient",
    "compte de l'estimation de theta^w sur les mêmes montants : quantiles de la part p = G_b / (G_b + G_r), G_b et G_r lois",
    "gamma de mêmes moyenne et variance que les montants d'événements du sous-groupe et du reste du segment, l'une augmentée du",
    "plus grand montant selon la borne, divisés par part_attendus ; à montants par unité d'observation tous égaux, intervalle",
    "binomial conditionnel des décomptes ; hors de ce régime, couverture non garantie (constats de simulation pour un niveau de",
    "95 % : de 95 à 100 %) ; il porte sur l'écart de forme, non sur le niveau de la table ; aucune correction de multiplicité",
    NON_PRODUITES_SOUS_GROUPE, INDEP_MONTANTS),
  asymptotique = paste(REGIME_SOUS_GROUPE, ": partie d'un seul segment ; même rapport, quotient des montants d'événements du",
    "sous-groupe et du reste du segment de loi approchée log-normale ; hors de ce régime, l'intervalle peut être beaucoup trop",
    "étroit (constats de simulation pour un niveau de 95 % : couverture de 3 à 96 % selon la dispersion des montants) ; non",
    "défini sans événement dans le sous-groupe ou dans le reste ; il porte sur l'écart de forme ; aucune correction de multiplicité",
    NON_PRODUITES_SOUS_GROUPE, INDEP_MONTANTS))
SOUS_GROUPE_B <- paste("non produites sous la relation positionnee : theta^w est estimé sur les mêmes montants, et cette version ne donne pas",
  "d'intervalle au rapport d'un sous-groupe à son segment (bornes_non_definies ; contraint_par_positionnement pour un segment",
  "entier ou une réunion de segments entiers) ; NA")
```

## 4. C4 et C14 : plan définitif du constat (6)

**Limite ajoutée (C14).** L'identité de structure tient encore, à exposition fixe, quand le montant d'une tête change : chaque palier est un terme de la somme [D]. Sous le modèle de survie, elle suppose que B72 ait simulé des montants variables dans une cellule ; sa partie B les prend constants. La partie B+ couvre ce cas.

**Script** : `tests/mesures/constat_couverture_rapport_pondere.R`, sur les fonctions du moteur, jamais une copie. Niveau 95 %. Montants, force cumulée, g : comme la spécification, § 3.

| Partie | Contenu | R | Graines |
|---|---|---|---|
| I | sans aléa : montants égaux (1, 100, 1/3), FF contre bornes binomiales ; couvertures exactes ci-dessous | – | – |
| A | exposition fixe, 78 scénarios | 20 000 | 22 521 001 à 22 521 078 |
| A+ | montants géants rares : 50 décès ordinaires de montant 1 dans b et dans r, plus un nombre de Poisson (1 ou 4) de décès de montant 100, dans b ou dans r ; w_M = 100 du côté qui les porte, 1 de l'autre ; π = part vraie | 20 000 | 22 521 101 à 22 521 104 |
| B | survie, une tête, un montant constant, 36 scénarios | 10 000 | 22 521 201 à 22 521 236 |
| B+ | survie, têtes à plusieurs contrats et paliers, 8 scénarios | 10 000 | 22 521 301 à 22 521 308 |

**B+** : 500 ou 3 000 têtes ; montants log-normaux (σ = 1) ou 1 % à 100, tirés par contrat ; deux profils :
- entrée uniforme à 60-70 ans, coupure à 70 ;
- entrée uniforme à 75-90 ans, coupure à 88.

Force 0,02 e^(0,1 (x − 70)), dix ans d'observation. 1, 2 ou 3 contrats (0,6 ; 0,3 ; 0,1). Le premier court dix ans ; les autres commencent à une date uniforme et finissent, avec la probabilité 0,3, à une date uniforme avant le terme. Portefeuille tiré une fois sous la graine du scénario. Montant au décès et carrés par tête ; w_M : plus grand palier du portefeuille.
- **Hors règle d'arrêt** : les mêmes jeux avec carrés par contrat (sans `id_tete`).

Essai court : graines + 500, R / 100, sans règle d'arrêt.

**Définitions.** Dénominateur : réplications où D^w du segment > 0. LN non défini : non couvrant, nombre imprimé. Imprimer aussi les deux queues de FF et la largeur médiane de chaque intervalle.

**Couvertures exactes à montants égaux** (sommation, approximation numérique ; masse omise < 5e-13) **[V]** :

| Décès ; π | FF | LN |
|---|---|---|
| 100 ; 0,1 | 96,677 | 95,677 |
| 100 ; 0,5 | 96,055 | 95,174 |
| 1 000 ; 0,1 | 95,572 | 95,042 |
| 1 000 ; 0,5 | 95,353 | 95,017 |

**Autres c_réf LN**, simulés, R_réf = 20 000 :

| Montants | 100 ; 0,1 | 100 ; 0,5 | 1 000 ; 0,1 | 1 000 ; 0,5 |
|---|---|---|---|---|
| log-normaux σ = 1 | 90,17 | 93,53 | 94,17 | 94,65 |
| σ = 2 | 73,75 | 84,85 | 85,70 | 91,62 |
| Pareto 1,2 | 80,50 | 86,09 | 82,35 | 90,78 |
| 1 % à 100 | 77,45 | 83,88 | 63,47 | 92,86 |

**Règles d'arrêt et replis séparés**

| Règle | Déclenchement | Suite |
|---|---|---|
| R0, partie I | écart relatif > 1e-12, ou couverture exacte à plus de 0,002 point du tableau | erreur de code : `coder` |
| R1, partie A, LN, 20 scénarios à g = 0 | \|c − c_réf\| > 3 √(c_réf (100 − c_réf) (1/R + 1/R_réf)), avec 1/R_réf = 0 pour les quatre valeurs exactes | arrêt ; tableau entier à `actuary` ; fausse alarme : 5,4 % au plus environ |
| R2, FF du **rapport de sous-groupe** (A, A+, B, B+ par tête) | c + 3 EMC < 94,5 | variante (b) proposée au mainteneur ; le SMR agrégé et la table finale ne sont pas touchés |
| R3, FF du **SMR agrégé** (B, B+ par tête) | c + 3 EMC < 94,5 | **arrêt de la branche**, retour au mainteneur (M1183) ; R33 n'est pas créée |

- 94,5 est une tolérance de principe, fixée avant le passage et non révisable ensuite. R fixé, aucune relance sous une autre graine.
- **Phrase de conclusion permise** : « aucune couverture de Fay-Feuer inférieure à 94,5 % n'est établie dans ces scénarios ». Jamais « au moins égale au niveau ».

**Valeurs du prototype, pour repère** **[V]** (R = 2 000 pour B+, EMC 0,5 à 95 % ; R = 20 000 pour A+) :

| | FF du rapport | LN du rapport | FF du SMR | LN du SMR |
|---|---|---|---|---|
| A+ | 97,1 à 99,2 | 60,4 à 94,8 | – | – |
| B+, par tête | 97,9 à 100 | 82,4 à 95,3 | 96,9 à 99,3 | 62,5 à 94,8 |
| B+, par contrat | 96,0 à 100 | 80,4 à 93,8 | 95,2 à 99,3 | 62,4 à 94,7 |

**Graines déjà prises, à ne pas employer** : 22 527 001, 22 527 002, 22 527 101 à 22 527 108, 22 527 201 à 22 527 214 ; 22 528 001 à 22 528 180, 22 528 201 à 22 528 224, 22 528 301 à 22 528 303, 22 528 401 à 22 528 408, 22 528 900, 22 528 950 ; 22 529 001 à 22 529 078, 22 529 201 à 22 529 236, 22 529 900 à 22 529 904. Le constat, R33 (22 520 001) et les tests (22 520 100 à 22 520 999) n'en recoupent aucune.

## 5. C9 : lieu du complément de `sorties`

Le suffixe (spécification, § 7.3) est posé dans `table_finale()`, à la formation de `avant`, sur toutes les lignes de `sorties`. Test : sans marge, sous marge neutre et sous marge non neutre, il apparaît **une fois** dans chaque statut.

## 6. C5 à C8 et C10 à C13 : textes et règles

**C6, identité des montants.** D^w retenu + sans attendu + hors plage d'âges = total, à une tolérance relative de `max(1e-12, 8 * n * .Machine$double.eps)`, n nombre de lignes de la table d'exposition ; au-delà, erreur de programmation. Tous les termes sont positifs : l'erreur relative d'une somme est au plus de l'ordre de n ε [D].

**C7, statistiques en nombres sous `independante` : retirées.** Sont visés les résidus, X² et G², signes, suites, Wilcoxon, `mape`, `r2`, la distance et la fluctuation.
- Elles seraient justes, la table validée étant la référence. Mais M1185 borne la v1 au ratio O/A, et une statistique X² sans sa p-valeur invite à une lecture fausse.
- La même règle vaut alors sous les trois relations.
- Rien n'est perdu : une construction sans le rôle les donne, à lignes égales, identiques.
- Le SMR en nombres reste, parce que les Lignes directrices le conseillent « systématiquement » (citation reprise de `regulatory`).

**La question ne mérite pas le mainteneur** : elle applique M1185 et M1205. À lui signaler d'une ligne au point P.

Définition pour `CONTEXT.md` : « **Non calculé sous pondération** : état d'une grandeur établie sur des décomptes que l'étape `validation` ou `fermeture` ne restitue pas sous le rôle `montant` : elle rapporterait des décomptes à une table pondérée, relève d'un test, ou est une statistique d'ajustement en nombres que la v1 laisse à une construction sans ce rôle ; valeur `NA`. »

**C10.** Texte : `SANS_TETE["bornes"]`, § 2.3. Appui [D] : si tous les contrats d'une tête, de même montant, finissent ensemble, la couverture tend vers 2Φ(z √(Σk / Σk²)) − 1, k nombre de contrats de la tête, sommes sur les têtes décédées. Cela donne 85,6 % pour des fréquences 0,6 ; 0,3 ; 0,1, et 80,1 % à fréquences égales. Au-delà de trois contrats, c'est plus bas.

**C11, refus `positionnement_sans_deces`.** Un seul refus, même motif, même place. Sous le rôle, le texte pondéré remplace le texte en décomptes ; les montants étant strictement positifs, D^w = 0 équivaut à D = 0. La liste des segments cite « (A^w = …) » et `details$attendus` porte A^w. `positionnement_sans_attendu` est inchangé.
```r
SANS_DECES <- paste("Positionnement pondéré par les montants : %d segment(s) sans %s observé sur les cellules retenues de la plage d'âges %d à",
  "%d : %s. theta^w = D^w / A^w = 0 donnerait une table à %s : le positionnement est refusé. L'étape validation (relation",
  "independante) donne, sur ces données, le rapport en montants, nul, et sa borne supérieure de Fay-Feuer, -ln(alpha/2) w_M / A^w,",
  "w_M plus grand montant exposé.")
HORS_PLAGE <- paste("%s : « %s », agrégé sur un groupe de cellules, hors de la plage de calcul du moteur ; vérifier la colonne du rôle",
  "« montant » et son unité ; la construction est refusée.")
```

**C12, `table_du_moment`.** La phrase « Dans une construction sans étape lissage […] sans la remplacer. » devient :
```r
paste("Dans une construction sans étape lissage (cette étape refuse le découpage par année), le paramètre par_annee de l'étape",
  "exposition donne les taux bruts par âge et par année et, si l'étape validation est au plan, un rapport observé / attendu par année,",
  "tous segments réunis : ces éléments aident à la vérification sans la remplacer.")
```

**C13, compléments du refus `ligne_invalide`.** Le sens est établi : l'effet de survie est toujours à la hausse (documentation, section de l'unité d'observation), et le SMR moyen mesuré vaut 1,1561 sous exclusion (`tab:biais-segment`, constat de simulation).
```r
# tete_segment_incoherent
paste(" Si le segment est une caractéristique du contrat (produit, réseau) et non de la personne, exclure ces lignes biaise la",
  "table : l'effet de survie surestime la mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Former avant",
  "l'outil un identifiant de tête par couple tête et segment, le déclarer dans la provenance, ou renoncer à cette segmentation",
  "(documentation, section de l'unité d'observation).")
# unite_segment_incoherent
paste(" Si le segment a changé pendant l'observation, exclure ces lignes biaise la table : l'effet de survie surestime la",
  "mortalité, et un effet de composition, de sens inconnu, peut s'y ajouter. Renoncer à cette segmentation (documentation, section",
  "de l'unité d'observation).")
```
Les avertissements `exclusion_segments_multiples` du visa sont inchangés.

**C5 et C7, mentions d'étape** (`vt()` : fonction locale du jeu ; `variante` : réponse à Q-M1, une seule branche est codée) :
```r
positionnement_pondere = paste("Pondération par les montants : la table positionnée emploie theta^w = D^w / A^w",
  "(etapes/positionnement/resultat/smr_pondere), D^w somme des montants des", vt("pluriel"), "et A^w = somme des E^w (-ln(1 - q~)),",
  "à la place de theta. Le facteur non pondéré (etapes/positionnement/resultat/smr) est restitué à côté et n'entre pas dans la",
  "table. Les deux facteurs n'estiment pas la même grandeur si", vt("mortalite"), "dépend du montant ; leur écart peut aussi ne",
  "tenir qu'au hasard, et l'outil ne le teste pas. Les intervalles se lisent comme ceux des taux pondérés de l'étape brut : lire",
  "concentration_montant avant les bornes."),
validation_ponderee = paste("Pondération par les montants : cette étape restitue le rapport des montants des", vt("pluriel"),
  "observés aux montants attendus (etapes/validation/resultat/rapport_oa_pondere et sous_groupes_ponderes), sans aucun test. Une",
  "table pondérée n'est donc pas testée par cette construction. Les tests et les autres statistiques en nombres (résidus, écarts",
  "moyens, intervalles de fluctuation) se lisent dans une construction sans le rôle « montant » ; sous la relation",
  "« positionnee », ils y portent sur la table positionnée non pondérée. Sous les relations « independante » et",
  "« ajustee_hors_outil », le rapport en nombres reste donné ici (etapes/validation/resultat/statistiques, statistique smr, et",
  "sous_groupes). Aucun tirage n'est effectué : replications et graine sont sans effet. Un rapport en montants est souvent plus",
  "variable qu'un rapport en nombres.",
  # fin, variante (a)
  paste("Là où des intervalles sont donnés, ils sont deux, côte à côte : celui de Fay-Feuer est le plus souvent trop",
    "large, le log-normal peut être beaucoup trop étroit ; plus ils diffèrent, plus l'incertitude tient à quelques montants. Lire",
    "concentration_montant, et concentration_montant_reste sous la relation « positionnee », avant les bornes. Sous cette relation,",
    "ils comparent un sous-groupe à son segment : ils portent sur l'écart de forme, non sur le niveau de la table.")
  # fin, variante (b), à la place
  # paste("Là où des intervalles sont donnés, ils sont deux, côte à côte ; lire concentration_montant avant les bornes. Sous la",
  #   "relation « positionnee », aucun intervalle n'est donné : le rapport d'un sous-groupe à son segment est descriptif, et son",
  #   "écart à 1 peut ne tenir qu'au hasard.")
  ),
```
Ces deux clés s'ajoutent aux quatre du visa, § 5, qui diffèrent entre `tete` et `contrat`. `fermeture_ponderee` est inchangée.

**Critères à ajouter à #632 et #633** : cas du § 1.5 ; ordre des colonnes du § 2.1 ; `sans_tete` présent sur les lignes du § 2.2 et sur elles seules ; rapport par année sous le rôle, avec `par_annee` ; `positionnement_sans_deces` pondéré ; test de C9.

## Retour

- **Statut** : `complet` pour les corrections demandées ; le constat (6) reste à exécuter sur le code du moteur.
- **Résultat** : douze constats acceptés, dont C1 avec un point amendé ; C7 et C13 amendés ; aucun refusé. Les deux variantes de Q-M1 sont écrites.
- **Preuves**
  - *Vérifiées* : trois `NaN` de C1 ; cas T1 à T10 ; 95 701 entrées admises sans défaut ; R32 `identical()` ; jeu du § 6 et tranches de R33 inchangés ; couvertures exactes ; A+ et B+ sur prototype ; textes évalués.
  - *Démontrées* : borne d'arrondi de C6 ; formule de C10 ; paliers à exposition fixe.
  - *Hypothèses* : normalité asymptotique sous le modèle de survie ; lieu des statuts, à arrêter par `architect`.
  - *Non vérifiées* : rendu au rapport figé et au CSV ; plateforme de référence.
- **Informations manquantes** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou, toujours non lus.
- **Décisions non résolues** : Q-M1 et Q-R1 (mainteneur, point P). C7 : simple information. Aucune question nouvelle.
- **Critères déclenchés** : aucun désaccord avec la relecture ni avec un ADR ; aucun résultat existant ne change.
- **Prochaine action recommandée** : `architect` porte dans l'ADR 0027 (b), (g) et (h) les §§ 1.3, 1.4, 2 et 6, et remplace, si (b) est retenue, la conséquence écrite au (g) par le tableau du § 3 ; puis le point P.

**Scripts**, dans `/tmp/claude-0/s/023583675791/scratchpad/actuary_b73_0prime/s/` : `final.R` (formules et gardes), `c1.R`, `exact.R`, `paliers.R`, `stab.R`, `textes3.R`, `ctrl3.R`. À verser : au moins `final.R`, `c1.R`, `exact.R` et `paliers.R`. Aucune écriture dans le dépôt ni sur GitHub.
