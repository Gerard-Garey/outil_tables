# Spécification amont de B74 : #630, #569, #576 (avec D5) et #634

> *Rédigé par l'agent actuary (IA).*

Étape (0′) de la branche `claude/refus-donnees-suites`, 25/12/2026. Code lu et exécuté : `git archive b9d8d34`, R 4.3.3, `LC_ALL=C.UTF-8`, hors plateforme de référence. Décisions D1 à D5 du 25/12/2026 appliquées, non rouvertes.

Statuts : **vérifié** (mesure exécutée ici ou lecture citée), **hypothèse**, **non vérifié**. Les mesures « après » viennent d'un prototype jetable écrit pour cette spécification, qui n'est pas le code à livrer. Les références `R/…` sont à `b9d8d34`.

## 0. L'essentiel

| Sujet | Règle retenue |
|---|---|
| #630, date du décès | Une date de décès est utilisable si la tête est identifiée, la cause est `deces`, la date de sortie est présente et n'est pas antérieure à la date d'entrée. Les autres motifs de la ligne n'y changent rien. |
| #630, portée | Le motif `tete_observee_apres_deces` est levé dès que l'un des deux faits (le décès, l'observation qui le suit) est sur une ligne propre et que l'autre est sur n'importe quelle ligne lisible de la tête. Il reste marqué sur les seules lignes propres. |
| Stocks à deux identifiants | Même règle ; un contrat qui déclare le décès cesse de témoigner après lui. M1159 reste vraie. |
| D3 | Avertissement `deces_sans_date_utilisable`, compté en têtes. |
| #569, D5 | `segment_manquant`, `id_tete_manquant` et `id_contrat_manquant` couvrent la chaîne vide ; aucun code nouveau. |
| #576, D4 | Refus `segment_caractere_de_controle`, sans exclusion possible ; avis favorable. |
| #634 | Refus `texte_plan_non_convertible`, règle unique en fin de `valider_plan()` ; dix-neuf champs exposés et non refusés aujourd'hui, et non six ni onze. |
| R1 à R33 | Aucune valeur ne change (**vérifié** sur le prototype complet, § 6). |

Deux questions pour le mainteneur (§ 7), toutes deux avec une recommandation ; la spécification est écrite selon ces recommandations.

## 1. #630, recette des lignes

### 1.1 Lignes propres et lignes relues

- **Lignes propres** : inchangées (lignes sans motif de ligne, hors `MOTIFS_MONTANT`).
- **Lignes relues** : toutes les autres lignes dont l'identifiant de tête est valide et dont la tête a au moins une ligne propre.
- Seul `tete_observee_apres_deces` emploie les lignes relues. Les trois autres motifs de tête (naissance, sexe, segment) restent évalués sur les seules lignes propres : une naissance discordante portée par une ligne exclue ne perd aucun décès. C'est une limite, à documenter.
- Sous `lignes_tete` non `NULL` (garde de réintégration), aucune ligne n'est relue : comportement inchangé.

### 1.2 Ce que témoigne une ligne relue

Notations : `ent`, `sor`, `cause` de la ligne ; `fin`, fin de la période ; `B`, la borne (`p$borne`, lendemain de la fin effective).

**Décès** `dec` :

- `dec = sor` si `cause` vaut `deces`, `sor` est présente et `sor < ent` n'est pas vrai (une date d'entrée absente ne disqualifie pas) ;
- `dec = +Inf` sinon.

**Dernière date certaine d'observation** `f`, première règle applicable :

1. `sor < ent` : `-Inf` (aucune des deux dates n'est fiable) ;
2. `cause` vaut `en_cours` et `sor < fin` n'est pas vrai (date absente comprise) : `+Inf`, comme sur une ligne propre ;
3. `sor` présente : `f = sor`, quelle que soit la cause, même manquante ou hors modalités ;
4. `sor` absente, `ent` présente : `f = ent` ;
5. sinon : `-Inf`.

Justification des règles 2 à 4 : le fait retenu reste vrai quelle que soit la valeur que le motif déclare invalide.

- *Cause inconnue, sortie après le décès* : toute cause possible conduit au même constat, car une ligne propre portant cette date serait refusée sous chacune des cinq modalités.
- *`en_cours_avant_fin`* : soit la cause est fausse (la ligne finit à `sor`), soit la date est fausse (la ligne est en cours). Dans les deux cas la personne est observée jusqu'à `sor`, et rien de plus n'est certain.
- *`sortie_manquante`* : la sortie n'est pas antérieure à l'entrée ; un contrat entré après le décès est donc une observation postérieure au décès.

**La date de naissance n'entre pas dans ce jugement.** D3 définit la date inutilisable comme absente ou antérieure à l'entrée, non comme antérieure à la naissance. Une naissance aberrante (1850, ou 2050 pour 1950) est une erreur de naissance dans le cas courant ; si c'est la date de sortie qui est fausse, un refus conduit à la vérifier, un silence non.

### 1.3 Contrat dupliqué

Parmi les lignes relues, on groupe par (tête, `id_contrat` valide). Si un groupe porte au moins un `dec` fini, soit `d` le plus petit :

- les lignes dont `dec = d` gardent `dec = d` et ont `f = d` ;
- les autres lignes du groupe ne témoignent plus (`dec = +Inf`, `f = -Inf`).

Une ligne sans `id_contrat` valide, ou sans rôle `id_contrat`, forme son propre groupe. Seul `contrat_duplique` peut réunir plusieurs lignes sous cette recette.

*Pourquoi.* Un contrat présent deux fois, `en_cours` puis `deces`, ne montre pas la personne vivante après le décès : il se contredit lui-même. Sans cette règle, un décès juste, conservé sur un autre contrat, serait refusé à cause d'une ancienne copie, et l'exclusion de la tête le ferait perdre.

### 1.4 Levée du motif

Par tête, avec `s_p` et `f_p` le premier décès et la dernière observation des **lignes propres** (calcul actuel de `deces_par_tete()`), le motif est levé si l'une de ces conditions est vraie :

- (a) `s_p < B` et `f_p > s_p` (règle actuelle) ;
- (b) une ligne relue a `dec < B` et `f_p > dec` (décès masqué, #630) ;
- (c) `s_p < B` et une ligne relue a `f > s_p` (suite masquée, D1).

Comparaisons strictes : une sortie le jour du décès n'est pas une incohérence.

Si le décès **et** l'observation qui le suit sont tous deux sur des lignes relues, le motif n'est pas levé (question Q1, § 7).

**Sortie égale ou postérieure à la borne** (`s_d >= B`) : rien n'est refusé, et le relevé `observations_apres_deces_hors_periode` reste calculé sur les seules lignes conservées. Inchangé.

### 1.5 Marquage et décompte (question 3)

- Le motif est marqué sur **toutes les lignes propres de la tête, et elles seules**, comme aujourd'hui. La ligne relue garde ses propres motifs et n'entre pas au décompte de `tete_observee_apres_deces`.
- Raisons : la ligne relue est déjà refusée ou exclue à son titre ; la marquer la ferait passer de mesurable à non mesurable dans `importance_exclusions` et changerait `lignes_exclues`.
- `evaluer_motifs()` rend un élément de plus, `lignes_relues` : numéros croissants des lignes relues qui satisfont (b) ou (c), `integer(0)` sinon. Il ne va ni dans `diagnostics`, ni dans le résultat, ni dans la fiche.

### 1.6 Motif par motif (question 1)

| Code | Décès lisible | Observation après le décès lisible | Par rapport à l'hypothèse du brief |
|---|---|---|---|
| `id_contrat_manquant` | oui | oui | confirmée |
| `id_tete_manquant` | **non** (tête inconnue) | non | confirmée |
| `naissance_manquante` | oui | oui | confirmée |
| `entree_manquante` | oui | oui | confirmée |
| `sortie_manquante` | **non** → D3 | seulement si l'entrée est postérieure au décès | précisée |
| `cause_manquante`, `cause_hors_modalites` | **non** | **oui**, si la sortie est postérieure au décès | corrigée |
| `sexe_manquant`, `sexe_hors_modalites`, `segment_manquant` | oui | oui | confirmée |
| `naissance_apres_entree` | oui | oui | tranchée |
| `sortie_avant_entree` | **non** → D3 | **non** | confirmée |
| `en_cours_avant_fin` | sans objet | oui, jusqu'à sa date de sortie | tranchée |
| `annee_naissance_incoherente` | oui | oui | confirmée |
| `age_aberrant` | oui | oui | tranchée |
| `contrat_duplique` | oui | oui, sauf si le contrat déclare le décès (§ 1.3) | tranchée |
| `montant_*` | oui (ligne propre) | oui | inchangé |

**Plusieurs motifs sur une ligne** : la règle porte sur les valeurs, non sur les codes. Un seul motif « non » suffit à rendre la date illisible ; autant de motifs « oui » qu'on veut n'y changent rien. Chaque ligne du tableau est **vérifiée** sur le prototype (§ 5.1).

### 1.7 Refus

Code, module et début du message inchangés (`donnees`, `ligne_invalide`). Quand `tete_observee_apres_deces` est parmi les motifs non déclarés et que `lignes_relues` n'est pas vide, une phrase s'ajoute après les orientations existantes (texte final, une espace en tête) :

> Pour « tete_observee_apres_deces », le décès, ou l'observation qui le suit, est porté aussi par des lignes qui ont un autre motif, ou dont le contrat en a un : %d ligne(s), premières lignes %s%s. Les exclure pour cet autre motif ne lève pas l'incohérence : corriger les données à la source, ou exclure aussi « tete_observee_apres_deces », ce qui écarte les autres lignes de ces têtes ; le décès n'est alors pas compté.

- Arguments : nombre de lignes ; `NB_LIGNES_CITEES` premiers numéros séparés par « , » ; « et suivantes » au-delà, précédé d'une espace.
- `details` gagne `lignes_relues` (integer) dans ce seul cas ; élément absent sinon.
- `LIBELLES_MOTIFS[["tete_observee_apres_deces"]]` : inchangé.

### 1.8 Transition du contrat (question 6)

Même règle. Sous le rachat, l'unité est le contrat, mais `id_tete` sert aux contrôles de cohérence (E2.4), et `tete_observee_apres_deces` est déjà évalué sans condition de porteur (`CONDITIONS_EVALUATION_MOTIFS`). Un décès masqué laisse les autres contrats exposés au rachat. **Vérifié** : aujourd'hui admis à 2 192 jours, refusé par le prototype.

## 2. #630, stocks successifs à deux identifiants (D2)

### 2.1 Lignes propres et lignes relues

- **Lignes retenues** : inchangées (contrats sans motif de ligne ni motif d'unité).
- **Lignes relues** : toutes les autres lignes dont l'`id_tete` est valide et dont la tête a au moins une ligne retenue. Elles comprennent les lignes de propagation et les contrats porteurs d'un motif d'unité.

### 2.2 Ce que témoigne une ligne relue

- **Décès** : `dec = sor` si `cause` vaut `deces` et `sor` est présente, **quel que soit le type de ligne**, même manquant ou hors modalités ; `+Inf` sinon. Les stocks n'ont pas de date d'entrée.
- **Présence** : `pr = dinv` si la ligne est de type `inventaire`, `dinv` présente, `sor` absente et `cause` absente ou `en_cours` ; `-Inf` sinon. Une ligne d'inventaire qui porte une sortie n'atteste pas la présence.
- **Événement** : `ev = sor` si `sor` est présente, quelle que soit la cause ; `-Inf` sinon.
- **Un contrat qui déclare le décès cesse de témoigner après lui** : règle du § 1.3, sur (tête, `id_contrat` valide) ; les lignes du groupe autres que celles du premier décès ont `dec = +Inf`, `pr = ev = -Inf`.

### 2.3 Levée du motif

Le motif est levé par la règle actuelle, ou si :

- (b) une ligne relue a `dec < B`, et une ligne retenue a une date d'inventaire `>= dec` ou un événement `> dec` ;
- (c) le premier décès retenu `s_d` vérifie `s_d < B`, et une ligne relue a `pr >= s_d` ou `ev > s_d`.

Marquage : lignes retenues de la tête, comme aujourd'hui. `lignes_relues` : même définition, même phrase du refus.

### 2.4 Motif par motif (question 2)

Un motif de ligne marque la ligne fautive ; son exclusion écarte tout le contrat. Un motif d'unité marque toutes les lignes du contrat.

| Motif | Décès lisible | Remarque |
|---|---|---|
| `type_ligne_manquant`, `type_ligne_hors_modalites` | oui | la cause et la date déclarent le décès |
| `id_contrat_manquant` | oui | la ligne témoigne seule |
| `id_tete_manquant` | **non** | tête inconnue |
| `naissance_manquante`, `sexe_*`, `segment_manquant`, `annee_naissance_incoherente`, `age_aberrant`, `naissance_apres_inventaire`, `naissance_apres_sortie` | oui | comme sous les lignes |
| `inventaire_sans_date` | oui (ligne d'événement du contrat) | la ligne d'inventaire n'atteste rien |
| `inventaire_hors_grille`, `inventaire_duplique` | oui | la présence reste lisible |
| `inventaire_avec_sortie` | oui, si la ligne porte `deces` et sa date | la présence ne l'est pas |
| `sortie_manquante` | **non** → D3 | |
| `cause_manquante`, `cause_hors_modalites`, `cause_en_cours` | **non** | la date reste lisible comme événement postérieur |
| `evenement_avec_date_inventaire` | oui | |
| `unite_naissance_incoherente`, `unite_sexe_incoherent`, `unite_segment_incoherent` | oui | |
| `evenements_multiples` | oui, le plus ancien décès | |
| `presence_apres_evenement` | oui | la présence qui suit son propre décès ne témoigne pas |
| `presence_interrompue`, `sortie_non_renseignee`, `evenement_apres_absence` | oui, si un décès daté existe | |
| `unite_tete_incoherente` | oui, pour la tête que nomme la ligne du décès | choix prudent : le rattachement est douteux, le refus le fait vérifier |

**Mesurés** (§ 5.2) : `segment_manquant`, `naissance_manquante`, `evenement_avec_date_inventaire`, `naissance_apres_sortie`, `type_ligne_*`, `inventaire_avec_sortie`, `id_contrat_manquant`, `id_tete_manquant`, `sortie_manquante`, `cause_manquante`, `cause_en_cours`, `inventaire_hors_grille`, `inventaire_duplique`, `unite_naissance_incoherente`, `unite_segment_incoherent`, `evenements_multiples`, `presence_apres_evenement`, `presence_interrompue`, `sortie_non_renseignee`, `unite_tete_incoherente`. Les autres suivent de la même règle sur les valeurs (**hypothèse**, à couvrir par test).

### 2.5 Compatibilité avec M1159

Exclure un contrat n'écarte toujours que ce contrat. Les autres contrats de la tête ne sont mis en cause que si l'un d'eux contredit un fait lu sur le contrat exclu ; le motif est alors un motif de tête, à déclarer comme tel. Deux garde-fous évitent qu'un contrat fautif emporte la tête par sa seule incohérence interne (**vérifiés**) :

- contrat B exclu pour `presence_apres_evenement` (décès le 01/03/2021, inventorié ensuite), contrat A clos par un rachat en 2020 : admis ;
- même contrat B, contrat A clos par le décès du même jour : admis, décès compté.

### 2.6 Un seul identifiant

- **`id_tete` seul** : aucun défaut (**vérifié**). L'unité est la tête, la propagation l'écarte entière : 0 décès, 1 096 jours, soit la seule autre tête du jeu.
- **`id_contrat` seul** : l'outil ne sait pas que deux contrats sont de la même personne ; il l'avertit déjà (`unite_contrat`). Hors de #630.

## 3. #630, effets et avertissement D3

### 3.1 `importance_exclusions` (question 4)

L'étape est refusée sous les stocks ; ce paragraphe ne vaut que pour les lignes.

**La garde de réintégration doit changer.** Une fois `tete_observee_apres_deces` exclu, les lignes propres de la tête ne sont plus parmi les lignes conservées, et la ligne masquée, mesurable, est réintégrée seule. Sans changement de la garde, une personne décédée est exposée de nouveau (**vérifié** sur T5 : 456 jours retirés au lieu de 181, dont 275 après le décès).

- **Règle** : dans `retrait_contrefactuel()`, une tête touchée est aussi indéterminée si l'une de ses lignes est exclue par `tete_observee_apres_deces` (`ctx$lignes_exclues`). Elle sort entièrement des deux passages.
- **Portée** : ce seul motif. Les trois autres motifs de tête gardent leur comportement.
- **Texte de statut** `retraits/tetes_indeterminees` : il est écrit dans R8, R9, R10, R28 et R29 (**vérifié**, `grep`). Ne pas le modifier. **Ajouter en fin**, seulement si la règle `tete_observee_apres_deces` est déclarée et écarte au moins une ligne : « ` ; compte aussi les têtes touchées écartées par la règle d'exclusion « tete_observee_apres_deces », dont la trajectoire est indéterminée` ». Aucune référence ne déclare cette règle (**vérifié**), donc aucune ne change.
- **Invariant** : aucune ligne non mesurable n'entre dans `lignes_tete` (inchangé). Ensemble `tete_observee_apres_deces` : état `aucune_ligne_mesurable` dès qu'il a une ligne.
- `ctx$id_tete` doit être lu avec la règle des identifiants vides (§ 4.1).

**Tests T5** (`tests/unitaires/test_importance_exclusions.R:477-484`). Sous `sexe_manquant` seul, le jeu devient refusé (ligne 1, D1). Ajouter `tete_observee_apres_deces` aux exclusions ; **toutes les valeurs attendues restent les mêmes** (**vérifié**) : 4 têtes touchées, 2 indéterminées, 2 lignes, 1 décès et 181 jours retirés ; sur le sous-jeu, 2 têtes indéterminées et `tete_indeterminee_apres_reintegration`. Ajouter un test du refus sous `sexe_manquant` seul.

### 3.2 L'exclusion de la tête dépend-elle de l'issue ?

Oui, par construction : le motif n'est jamais levé sans un décès enregistré avant la borne. La documentation classe déjà ce motif en (F↓) (#400, tableau `tab:selection-issue`) : biais à la baisse si le décès est vrai et la fraction de têtes frappées constante (*résultat exact* sous ces conditions) ; sens non établi si le décès est enregistré à tort. #630 ne change pas ce classement, il étend les cas atteints. `docwriter` le dit en une phrase, avec le renvoi à #459 pour `sortie_manquante` et `cause_*`.

### 3.3 Avertissement D3 (question 5)

- **Code** : `deces_sans_date_utilisable`, étape `donnees`.
- **Condition d'évaluation** : rôle `id_tete` déclaré ; recettes des lignes et des stocks ; toute transition.
- **Décompte** (`nombre`), en **têtes distinctes** qui remplissent les trois conditions :
  1. au moins une ligne reçue de cause `deces` dont la date de sortie est absente, ou antérieure à la date d'entrée (rôle `date_entree` déclaré, date présente) ;
  2. aucune ligne reçue de cause `deces` à date utilisable, conservée ou non ;
  3. au moins une ligne conservée.
- Les lignes de la condition 1 portent toujours un motif : si la construction passe, elles sont exclues.
- La condition 2 évite un avertissement faux : un décès daté est compté, ou le contrôle du § 1.4 s'est déjà appliqué.
- **Cause manquante ou hors modalités** : non comptée. Rien ne dit que la personne est décédée ; l'avertissement `exclusion` compte déjà ces lignes, et #459 en porte la limite.
- **Place** : juste après `unites_exclues_par_propagation`, avant les relevés de la recette.
- **Structure** : aucune colonne, aucun relevé, aucun élément de fiche. La ligne n'existe que si le décompte est positif, donc rien ne change ailleurs (**vérifié** : R1 à R33 identiques).

Texte final :

> Relevé : %d tête(s) dont une ligne écartée déclare le décès sans date utilisable (date de sortie absente, ou antérieure à la date d'entrée), et dont d'autres lignes sont conservées ; premières lignes en cause : %s%s. La date du décès n'étant pas connue, ces autres lignes comptent comme si la personne vivait : le décès n'est pas compté et l'exposition peut être trop longue, si bien que les taux peuvent être sous-estimés. Rechercher la date du décès à la source.

Les numéros cités sont ceux des lignes de la condition 1 des têtes comptées, `NB_LIGNES_CITEES` au plus, « et suivantes » au-delà. « Peuvent » est voulu : si le décès est postérieur à la période, le taux est juste.

## 4. #569, D5 et #576 : segments et identifiants

### 4.1 Chaîne vide (questions 7 et 10)

**Définition unique** : est *vide* une chaîne qui ne contient aucun caractère, ou seulement des espaces U+0020 (l'extension aux espaces fait l'objet de la question Q2, § 7). Elle s'applique au rôle `segment` (character, ou libellé d'un facteur) et aux rôles `id_tete` et `id_contrat` (character). Les types numériques ne sont pas concernés.

**Effet** : pour les contrôles, une valeur vide est lue comme une valeur manquante, par une fonction locale unique. Les données ne sont jamais modifiées, aucune chaîne non vide n'est rognée : `" a"`, `"a "` et `"NA"` restent des modalités ordinaires.

| Rôle | Motif, sans code nouveau | Recettes |
|---|---|---|
| `segment` | `segment_manquant` | lignes, agrégats, stocks |
| `id_tete` | `id_tete_manquant` | lignes, stocks |
| `id_contrat` | `id_contrat_manquant` | lignes, stocks |

La troisième recette, `agregats`, n'admet aucun identifiant (**vérifié**, `CATALOGUE_RECETTES`).

**Lieux à couvrir**, tous nécessaires :

- les trois évaluateurs, où la valeur lue sert à *tous* les contrôles qui suivent : `contrat_duplique` et `inventaire_duplique` ne rapprochent plus deux identifiants vides, `tete_segment_incoherent` ne compte pas `""` comme une modalité, la propagation des stocks n'écarte pas les autres lignes à identifiant vide ;
- la clé `segment` de `cellule_dupliquee` sous `agregats` : aujourd'hui, deux cellules à segment vide sont refusées comme doublons même quand elles devraient être exclues (**vérifié** ; corrigé par le prototype) ;
- `id_tete` lu par `calculer_importance_exclusions()`, sans quoi les lignes à identifiant vide y formeraient une tête.

**Libellés** (`LIBELLES_MOTIFS`) :

- `id_contrat_manquant` : « identifiant de contrat manquant ou vide » ;
- `id_tete_manquant` : « identifiant de tête manquant ou vide » ;
- `segment_manquant` : « segment manquant ou vide (rôle segment déclaré) ».

Aucun texte figé n'en dépend : hors de `R/donnees.R`, la constante n'est lue que par des tests, et aucune référence ne contient ces libellés (**vérifié**, `grep`). Le tableau des motifs de la documentation est à mettre à jour.

**Diagnostics** : aucun code nouveau, donc `diagnostics/motifs` garde ses lignes dans les 33 références.

### 4.2 Caractères refusés (question 8)

**Liste fermée**, 67 points de code : U+0000 à U+001F (tabulation, LF, CR compris), U+007F, U+0080 à U+009F (dont U+0085), U+2028 et U+2029. C'est l'ensemble déjà défini dans `neutraliser_citation()` et lu par `citation_a_neutraliser()` (`R/outils.R`) : **le réutiliser, ne pas écrire une seconde liste**. Il répond aux trois termes de D4, C1 étant des caractères de commande, U+2028 et U+2029 des sauts de ligne.

- Une chaîne latin-1 déclarée est jugée après conversion : l'octet 0x85 y est « … », imprimable, donc admis (**vérifié**).
- Une chaîne non convertible en UTF-8 n'est pas jugée ici : elle garde son refus actuel (`chaine_non_utf8`, `chaine_codage_bytes`, module `rapport`, **vérifié**).
- **Niveaux inutilisés d'un facteur** : non jugés. Ils n'atteignent ni la table d'exposition ni le rapport (**vérifié**).
- **Segment déclaré mais hors de la segmentation** : jugé, comme `segment_manquant` aujourd'hui (**vérifié**).
- **Non refusés, limite à documenter** : espace insécable (U+00A0), espaces en bordure, caractères de format (U+200B, U+FEFF). Deux modalités peuvent donc encore paraître identiques à l'écran. U+200C et U+200D sont légitimes dans certaines écritures ; D4 ne vise pas ces caractères.

### 4.3 D4 : avis et refus (question 9)

**Avis favorable** au refus sans exclusion possible.

- Un caractère de commande signale une lecture de fichier défectueuse (séparateur, guillemets, fin de ligne), qui peut avoir décalé d'autres colonnes. Le défaut est celui du fichier, pas de la ligne.
- L'exclusion écarterait un segment entier, parfois une grande part du portefeuille, pour un défaut d'écriture corrigible à la source.
- `date_hors_domaine` est un précédent : contenu de colonne refusé, sans exclusion.

Cela remplace le critère de #576 « exclusion comptée avec », rédigé avant D4.

**Place** : `controler_roles()`, juste après le refus `date_hors_domaine`. Le refus vaut ainsi pour les trois recettes, pour `construire_table()` et `rejouer_fiche()`, et précède toute étape. Il l'emporte sur `segment_manquant`. Coût négligeable, seules les valeurs distinctes étant examinées.

**Code** : `segment_caractere_de_controle`, module `donnees`. Texte final :

> Rôle « segment », colonne « %s » : %d modalité(s) porte(nt) un caractère invisible (tabulation, saut de ligne ou autre caractère de commande), sur %d ligne(s), premières lignes %s%s : %s%s (chaque caractère invisible est écrit ici <U+XXXX>). La base est refusée et aucune règle d'exclusion ne s'applique : corriger la colonne à la source, ou la lecture du fichier (séparateur, guillemets, fins de ligne).

- Colonne par `citer()`, modalités par `liste_guillemets()`, `NB_LIGNES_CITEES` au plus de chaque, « et suivantes » au-delà. Aucun caractère brut n'est reproduit. Exemple mesuré : « a<U+0009>b ».
- `details` : `role` (« segment »), `colonne`, `modalites` (valeurs exactes, comme les autres refus), `lignes` (toutes).

### 4.4 Effet sur l'export

`export_chaine_vide` et `export_caractere_de_controle` restent, en seconde barrière, mais ne sont plus atteignables par `construire_table()` pour une modalité vide ou à LF ou CR.

- `tests/unitaires/test_export.R` construit de telles tables : la modalité `"i\tj"` d'`ADVERSES` (ligne 135) est à retirer, et le test T8 « modalité vide, à LF, à CR » (ligne 626) est à refaire par appel direct de `champs_csv()`, plus un test du refus en amont.
- La documentation (« admet aujourd'hui une modalité… », vers la ligne 42764) et l'ADR 0025, points 3.1 et 6.6, sont à annoter.

## 5. Cas tests

### 5.1 Lignes

Période du 01/01/2020 au 31/12/2022, délai 0, convention `plus_fine`, segmentation `segment`. Entrées au 01/01/2019, naissance le 05/05/1950 (T2 : 01/01/1960).

| Ligne | Contrat | Tête | Sortie | Cause |
|---|---|---|---|---|
| 1 | A | T1 | 01/03/2021 | `deces` |
| 2 | B | T1 | absente | `en_cours` |
| 3 | C | T2 | absente | `en_cours` |

**Jours, à la main** : période entière 366 + 365 + 365 = 1 096. Du 01/01/2020 au 01/03/2021 exclu : 366 + 31 + 28 = 425. Du 01/01/2020 au 01/07/2020 exclu : 182.

« Refus 2 (1) » : `tete_observee_apres_deces` sur la ligne 2, `lignes_relues` = 1. « D, j » : décès et jours. Exclusion déclarée : celle du motif, seule. Toutes les valeurs « avant » et « attendu » sont **vérifiées**.

| Cas | Modification | Avant | Attendu |
|---|---|---|---|
| L1 à L9 | ligne 1 porte `id_contrat_manquant`, `naissance_manquante`, `entree_manquante`, `sexe_manquant`, `sexe_hors_modalites`, `segment_manquant`, `annee_naissance_incoherente`, `age_aberrant` (1850) ou `naissance_apres_entree` (05/05/2020) | 0, 2 192 | refus 2 (1) |
| L10 | ligne 1 en double, `contrat_duplique` | 0, 2 192 | refus 3 (1, 2) |
| L11 | ligne 1 : `segment_manquant` et `annee_naissance_incoherente`, tous deux exclus | 0, 2 192 | refus 2 (1) |
| L12 | ligne 1 : `segment_manquant` et `sortie_manquante`, tous deux exclus | 0, 2 192 | 0, 2 192 ; D3 = 1 |
| L13 | ligne 1 : `sortie_manquante` | 0, 2 192 | 0, 2 192 ; D3 = 1 |
| L14 | ligne 1 : entrée 01/06/2021, `sortie_avant_entree` | 0, 2 192 | 0, 2 192 ; D3 = 1 |
| L15 | ligne 1 : `cause_manquante` ; ou `"DECES"` ; ou `id_tete_manquant` | 0, 2 192 | inchangé, sans D3 |
| L16 | L6 (`segment_manquant`), `tete_observee_apres_deces` exclu aussi | 0, 2 192 | 0, 1 096 ; exclusions 1 et 1 |
| D1-1 | ligne 2 porte `segment_manquant`, `id_contrat_manquant` ou `entree_manquante` | 1, 1 521 | refus 1 (2) |
| D1-2 | ligne 2 : cause absente ou `"RACHAT"`, sortie 30/06/2022 | 1, 1 521 | refus 1 (2) |
| D1-3 | ligne 2 : cause absente, sortie 01/02/2021 | 1, 1 521 | 1, 1 521 |
| D1-4 | ligne 2 : `en_cours`, sortie 30/06/2022 (`en_cours_avant_fin`) | 1, 1 521 | refus 1 (2) |
| D1-5 | ligne 2 : `en_cours`, sortie 01/02/2021 | 1, 1 521 | 1, 1 521 |
| D1-6 | ligne 2 : `rachat` sans date, entrée 01/01/2019 | 1, 1 521 | 1, 1 521 |
| D1-7 | ligne 2 : `rachat` sans date, entrée 01/06/2021 | 1, 1 521 | refus 1 (2) |
| D1-8 | ligne 2 : `rachat`, sortie 30/06/2018, `sortie_avant_entree` | 1, 1 521 | 1, 1 521 |
| B1 | ligne 1 : segment absent, décès le 31/12/2022 | 0, 2 192 | refus 2 (1) |
| B2 | ligne 1 : segment absent, décès le 01/01/2023 (= borne) | 0, 2 192 | 0, 2 192 |
| B3 | ligne 1 : segment absent ; ligne 2 : `rachat` le 01/03/2021 | 0, 1 521 | 0, 1 521 |
| B4 | idem, `rachat` le 02/03/2021 | 0, 1 522 | refus 2 (1) |
| M1 | lignes 1 et 2 sans segment, plus contrat E de T1, `rachat` le 01/07/2020 | 0, 1 278 | 0, 1 278 |
| M2 | A `deces` 01/03/2021 ; B en double, `en_cours` et `deces` 01/03/2021 ; C de T2 en cours ; `contrat_duplique` exclu | 1, 1 521 | 1, 1 521 |
| R1r | L6 sous `en_cours` → `rachat` | 0, 2 192 | refus 2 (1) ; avec la tête exclue : 0, 1 096 |
| R2r | L13 sous le rachat | 0, 2 192 | 0, 2 192 ; D3 = 1 |
| W1 | L13, sans la ligne 2, plus contrat E de T1, `deces` le 01/03/2021 | 1, 1 521 | 1, 1 521, sans D3 |
| W2 | L13 sans la ligne 2 | 0, 1 096 | 0, 1 096, sans D3 |

### 5.2 Stocks

Inventaires aux 31/12/2019, 2020, 2021 et 2022, entrée `milieu`, même période. Lignes 1 et 2 : contrat A de T1 aux deux premiers inventaires ; ligne 3 : A, `deces` le 01/03/2021 ; lignes 4 à 7 : contrat B de T1 aux quatre inventaires ; lignes 8 à 11 : contrat C de T2 aux quatre inventaires.

| Cas | Modification et exclusion | Avant | Attendu |
|---|---|---|---|
| S0 | aucune | refus 1 à 7 | inchangé |
| S1 | ligne 3 : `segment_manquant`, `naissance_manquante`, `evenement_avec_date_inventaire`, `naissance_apres_sortie`, `type_ligne_manquant` ou `type_ligne_hors_modalites` | 0, 2 192 | refus 4 à 7 (3) |
| S2 | `segment_manquant` sur la ligne 1 (décès sur une ligne de propagation) | 0, 2 192 | refus 4 à 7 (3) |
| S3 | ligne 3 devenue `inventaire` au 31/12/2021, sortie et cause gardées | 0, 2 192 | refus 4 à 7 (3) |
| S4 | ligne 3 sans `id_contrat` ; `id_contrat_manquant` et `sortie_non_renseignee` exclus | 0, 2 192 | refus 4 à 7 (3) |
| S5 | A : segment `b` ou naissance différente à la ligne 2 ; `unite_*` exclu | 0, 2 192 | refus 4 à 7 (3) |
| S6 | A : événement `rachat` en plus le 01/06/2021 (`evenements_multiples`), ou inventaire en plus au 31/12/2021 (`presence_apres_evenement`) | 0, 2 192 | refus 4 à 7 (3) |
| S7 | A aux lignes 1 et 2 rattaché à T9 (`unite_tete_incoherente`) | 0, 2 192 | refus 4 à 7 (3) |
| S8 | ligne 3 : `sortie_manquante` | 0, 2 192 | 0, 2 192 ; D3 = 1 |
| S9 | ligne 3 : `cause_manquante`, `cause_en_cours` ou `id_tete_manquant` | 0, 2 192 | inchangé, sans D3 |
| S10 | S1, `tete_observee_apres_deces` exclu aussi | 0, 2 192 | 0, 1 096 ; exclusions 1 et 4 |
| S11 | ligne 4 : `segment_manquant` (D1) | 1, 1 521 | refus 1 à 3 (6, 7) |
| S12 | ligne 7 : date 30/06/2023, `inventaire_hors_grille` | 1, 1 521 | refus 1 à 3 (6, 7) |
| S13 | B aux deux premiers inventaires seuls, `sortie_non_renseignee` | 1, 1 521 | 1, 1 521 |
| S14 | A comme S0 ; B aux trois premiers inventaires, `deces` le 01/03/2021 ; `presence_apres_evenement` exclu | 1, 1 521 | 1, 1 521 |
| S15 | A au premier inventaire, `rachat` le 01/07/2020 ; B comme en S14 (M1159) | 0, 1 278 | 0, 1 278 |
| S16 | S1 sous le rachat | 0, 2 192 | refus 4 à 7 (3) |
| S17 | `id_tete` seul, sans B, ligne 3 sans segment | 0, 1 096 | 0, 1 096 |

### 5.3 Segments et identifiants

| Cas | Entrée | Avant | Attendu |
|---|---|---|---|
| V1 | segment `""` ou `"   "`, character et facteur, dans et hors segmentation | admis | refus `segment_manquant` |
| V2 | trois contrats de 1 096 jours, facteur `a`, `b`, `""`, `segment_manquant` exclu | 3 288 jours | 2 192 jours ; segments `a` et `b` |
| V3 | agrégats : deux cellules de même âge à segment `""`, `segment_manquant` exclu | refus (`cellule_dupliquee`) | admis, cellules exclues |
| V4 | `" a"`, `"a "`, `"NA"`, U+00A0, U+FEFF en tête, entier | admis | admis |
| V5 | tabulation, U+0001, U+007F, LF, CR, U+0085, U+2028 ; character et facteur ; `segment_manquant` exclu ou non | admis | refus `segment_caractere_de_controle` |
| V6 | facteur dont un niveau inutilisé vaut `"a\nb"` | admis | admis |
| V7 | `""` et `"a\tb"` dans la même colonne | admis | refus `segment_caractere_de_controle` |
| I1 | lignes 1 et 2 du § 5.1 à `id_tete` `""` | refus `tete_observee_apres_deces` | refus `id_tete_manquant` (1, 2) ; exclu : 0, 1 096 |
| I2 | deux lignes de têtes distinctes à `id_contrat` `""`, une troisième renseignée | refus `contrat_duplique` | refus `id_contrat_manquant` (1, 2) ; exclu : 0, 1 096 |
| I3 | stocks, ligne 3 à `id_contrat` `""`, sans exclusion | refus de deux motifs | trois motifs : `id_contrat_manquant` (3), `sortie_non_renseignee` (1, 2), `tete_observee_apres_deces` (4 à 7) |

## 6. #634 et références

### 6.1 Règle commune (question 11)

En fin de `valider_plan()`, juste avant de rendre le plan, parcourir le plan dans son ordre et appliquer `etat_chaines()` à chaque vecteur character et aux noms de chaque liste ou vecteur. Premier écart : refus.

- **Pourquoi en fin** : les refus propres à chaque champ gardent leur motif et leurs tests ; aucun contrôle antérieur ne lève d'erreur de R sur ces chaînes (**vérifié** sur tous les champs sondés).
- **Code** : `texte_plan_non_convertible`, module `construire_table` (`refus_plan()`). Le nom couvre les trois écarts d'`etat_chaines()`, non le seul UTF-8 invalide.
- **`details`** : `champ`, chemin comme `etapes/marge/provenance_facteur` ; `elements`, positions fautives ; `motif_ecriture`.

Texte final :

> Champ « %s » du plan : une chaîne ne se convertit pas en UTF-8 valide sans deviner son encodage (élément(s) %s) : elle n'est pas retenue. Vérifier l'encodage déclaré de la chaîne (fonction Encoding() de R), ou celui du fichier dont elle vient.

Le champ est inséré par `citer()` ; la chaîne fautive n'est jamais citée.

### 6.2 Recensement

**Dix-neuf champs** admettent aujourd'hui une chaîne non convertible dans `valider_plan()` (**vérifié**, un par un) :

| Nature | Champs (sous `etapes/`) |
|---|---|
| Textes libres (8) | `marge/provenance_facteur` ; `fermeture/provenance_age_fin_table`, `fermeture/provenance_force_terminale` ; `table_unique/provenance_poids_hommes`, `table_unique/structure_provenance` ; `comparaison/comparaison`, `comparaison/fermeture_provenance_age_fin_table`, `comparaison/fermeture_provenance_force_terminale` |
| Clés de table (4) | `positionnement/table_reference`, `validation/table_reference`, `coherence_regularite/tables_reference`, `comparaison/table` |
| Désignateurs de segment (7) | `cle_segment` sous `fermeture`, `table_unique`, `marge` et `comparaison` ; `table_unique/structure_cle_segment` ; `coherence_regularite/ordre_superieur` et `ordre_inferieur` (variable `segment`) |

- **Tous entrent dans la règle.** Les onze champs d'`architect` sont confirmés ; huit s'y ajoutent, qu'aucun plan de référence n'exerce.
- `definition_montant/nature` garde son refus propre (`definition_montant_invalide`).
- Champs à valeurs fermées, clés de sexe, `comparaison/fermeture_table` et noms (de champ, d'étape, de paramètre, de transition) : déjà refusés par un motif existant (**vérifié**). La règle les couvre sans les atteindre.
- `roles`, `provenance` et les noms de `tables_reference` sont déjà contrôlés avant toute étape (lecture de `empreintes_construction()` et `controler_forme_tables()`).

### 6.3 Cas tests

| Cas | Avant | Attendu |
|---|---|---|
| P1 : `marge/provenance_facteur` = octets `63 e9 64` marqués UTF-8, `construire_table()` | erreur de programmation à l'empreinte, étapes exécutées | refus, aucune étape exécutée |
| P2 : même chaîne dans la fiche, `rejouer_fiche()` | même erreur | même refus |
| P3 : « étude » en latin-1 déclaré ou en UTF-8 | admis | admis ; rejeu admis |
| P4 : chacun des dix-neuf champs, chaîne marquée UTF-8, sans marque, ou `bytes` | admis (`bytes` : déjà refusé sous `comparaison/comparaison`, `table` et `cle_segment`) | refus ; motif actuel gardé pour ces trois exceptions |

P1 à P3 **vérifiés** ; P4 vérifié sous les trois formes pour les champs des plans de référence et pour quatre désignateurs (`fermeture/cle_segment`, `marge/cle_segment`, `ordre_superieur`, `ordre_inferieur`), sous la seule forme UTF-8 invalide pour `table_unique/cle_segment`, `structure_cle_segment`, `comparaison/cle_segment` (modalité entière) et `comparaison/fermeture_provenance_force_terminale`.

### 6.4 Références et batteries, prototype complet

- **R1 à R33** : 33 comparaisons réussies. Hors date et empreinte du code, les fichiers produits sont **identiques** à ceux du code actuel sur le même poste (**vérifié**, `diff`). Aucune table finale, aucun verdict, aucune structure ne change.
- **Ce qui les changerait** : un code de motif nouveau ; un relevé ajouté aux `releves` ; le texte de statut du § 3.1 modifié sans condition (cinq références).
- **Batterie unitaire** (8 144 tests, 9 échecs), tous expliqués :

| Échecs | Cause | Suite |
|---|---|---|
| 2 | T5 | § 3.1 |
| 1 | `test_importance_exclusions.R`, « evaluer_motifs, défaut » | valeur attendue nouvelle : `tete_observee_apres_deces` = ligne 1 (D1) |
| 1 | `test_export.R` ne se charge plus (modalité à tabulation) ; ses tests ne sont donc pas exécutés | § 4.4 |
| 3 | concordance : trois fonctions du prototype absentes de la documentation | entrées de catalogue, ou liste d'attente, avec le code |
| 2 | `messages_refus.R` : numéros insérés par `%s` | forme admise par le script, à la réalisation |

- **Non vérifié** : `test_export.R` au-delà de son chargement ; plateforme de référence ; durée, mesurée sur un poste chargé (10⁶ lignes, 10⁴ relues : 3,2 à 4,7 s avant, 2,8 à 7,4 s après, trois essais chacun : aucun surcoût net établi).

### 6.5 Documentation et ADR touchés

- `doc_outil_tables.tex` : « motifs de tête » (limite #630 à retirer, vers 10675-10700), tableaux des motifs, « Trois niveaux de motifs » (vers 11048), propagation et oracle C16, dont l'identité ne vaut plus sous deux identifiants quand un motif de tête apparaît (vers 11080), sélection sur l'issue, garde de réintégration (vers 36413), export (vers 42764).
- ADR 0027, point 4.4 (renvoi soldé) ; ADR 0016, annotation du 22/12/2026, (d) : « chaque niveau sur les seuls contrats exempts » ne vaut plus pour `tete_observee_apres_deces` ; ADR 0025, points 3.1 et 6.6.
- `docs/exigences.md` : aucun changement nécessaire ; E2.4 demandait déjà ce refus.

## 7. Questions pour le mainteneur

**Q1. Le décès et l'observation qui le suit sont tous deux sur des lignes exclues ; la personne garde un troisième contrat, terminé avant le décès. Faut-il refuser la base ?**

- (a) **Non (recommandé).** Le contrat gardé n'est contredit par rien et son exposition est juste. Exclure un contrat continue de n'écarter que lui (M1159).
- (b) Oui : toute la personne est mise en cause, même si le calcul n'en dépend pas.

D1 ne vise que le cas où l'un des deux faits est conservé. Cas test : M1.

**Q2. Un segment ou un identifiant fait seulement d'espaces doit-il être traité comme vide ?**

- (a) **Oui (recommandé).** Les fichiers à largeur fixe remplissent un champ vide par des espaces ; un tel segment n'a pas de nom lisible dans la table, et deux personnes sans identifiant seraient confondues.
- (b) Non : seule la chaîne sans aucun caractère est vide, comme l'écrivent D4 et D5.

Aucune des deux réponses ne change R1 à R33.

## 8. Retour

- **Statut** : `complet` pour la spécification ; deux choix de portée à confirmer (Q1, Q2).
- **Résultat** : règles, textes finals et cas tests ci-dessus.
- **Preuves** : § 5 et § 6, marquées au fil du texte. Scripts dans `/tmp/claude-0/s/908872457180/scratchpad/actuary_b74_spec/` : `cas.R` (`avant.txt`, `apres.txt`), `seg.R`, `s634.R`, `s634b.R`, `rejeu.R`, `t5.R`, `perf.R`, `patch.py` (prototype), `relP/`, `unitP.txt`.
- **Hypothèses** : motifs de stocks non mesurés un par un (§ 2.4) ; naissance en cause plutôt que sortie dans `age_aberrant` et `naissance_apres_*`.
- **Non vérifié** : § 6.4, dernier point. L'ajout conditionnel au texte de statut (§ 3.1) et la fin de la phrase du refus (« le décès n'est alors pas compté ») ne sont pas dans le prototype.
- **Informations manquantes** : aucune source externe n'était nécessaire.
- **Décisions non résolues** : Q1 et Q2, au mainteneur ; annotations d'ADR, à `architect`.
- **Critères déclenchés** : changement de résultat au sens où des constructions admises seront refusées (aucune référence touchée). Aucun désaccord entre agents : l'hypothèse sur `cause_*` et le nombre de champs de #634 sont précisés par la mesure.
- **Prochaine action** : poser Q1 et Q2, faire annoter les ADR, puis confier #630 à `coder-approfondi`.

## 9. Annotation du 25/12/2026, étape (1) : ce qui a changé depuis

*Rédigée par la session principale (IA), d'après trois avis d'`actuary-approfondi` du même jour, rendus sur les questions de `coder` et d'`audit`. Le texte ci-dessus n'est pas réécrit ; sur les points suivants, la présente annotation l'emporte.*

- **Q1 et Q2 (§ 7)** : (a) et (a), réponses du mainteneur (M1222, M1223).
- **§ 1.7, fin de la phrase du refus** : « ; si la transition étudiée est le décès, celui-ci n'est alors pas compté. »
- **§ 3.1, texte de statut** : l'ajout ne s'écrit que si l'unité d'observation est la tête ; en unité contrat, les décomptes de têtes valent `NA`.
- **§ 3.1, unité contrat** : aucune garde de réintégration, comme avant #630. Limite à documenter : si la tête est écartée par `tete_observee_apres_deces`, l'exposition retirée peut comprendre du temps postérieur au décès déclaré.
- **§ 3.3, fin de l'avertissement** : « La date du décès n'étant pas connue, ces autres lignes comptent comme si la personne vivait : l'exposition peut être trop longue et, si la transition étudiée est le décès, celui-ci n'est pas compté. Les taux peuvent donc être sous-estimés. Rechercher la date du décès à la source. »
- **§ 4.1, segment porté par un facteur** : la valeur est le libellé de la ligne. Elle est manquante si le code est `NA`, si le libellé est `NA` (niveau `NA` d'un facteur, admis à tort à `b9d8d34`) ou si le libellé est vide. Un niveau inutilisé n'est jamais jugé ; le refus du § 4.3 ignore un libellé `NA`.
- **§ 4.1, portée** : `segment_manquant` est évalué dès que le rôle `segment` est déclaré, employé ou non par la segmentation (M1225).

### Étape (4), 26/12/2026 (#634)

*Rédigé par la session principale (IA), d'après l'avis d'`actuary` et l'audit léger du même jour.*

- **§ 6.1, « aucun contrôle antérieur ne lève d'erreur de R sur ces chaînes »** : inexact. Un désignateur « bytes » de `fermeture/cle_segment`, face à un désignateur non ASCII de `table_unique/cle_segment`, levait `translating strings with "bytes" encoding is not allowed` dans `controler_parametres_table_unique()` ; le § 6.3 ne mentionne pas cette combinaison. Ce désignateur est désormais écarté de la comparaison, et `texte_plan_non_convertible` vient ensuite, sauf si un refus propre à un champ s'applique avant. Mesuré par `actuary` : aucun changement sur 192 combinaisons de désignateurs sans « bytes » ni sur les 33 plans de référence, et aucune erreur de R sur 3 420 plans où les dix-neuf champs sont fautifs, seuls ou par paires.
- **§ 6.1, texte final** : au plus dix positions sont citées, suivies de « et suivants » au-delà ; `details$elements` les porte toutes.
- **§ 6.2, « dix-neuf champs »** : vingt. `comparaison/cle_sexe` admettait aussi une chaîne non convertible, marquée UTF-8 ou sans marque, quand toutes les lignes de la comparaison portent la même chaîne fautive, en particulier une ligne seule (mesuré par `audit` sur le plan de R23, `cle_sexe[8]`, et `cle_sexe[1]` et `[2]` ensemble) ; « bytes » y garde `comparaison_lignes_invalides`. La règle, générique, couvrait déjà ce champ : seul le recensement était incomplet.
