# Fin de B73 : validation de la documentation

> *Deux rapports rendus le 25 décembre 2026 à la session de B73 (`claude/ponderation-positionnement`, PR #636), à la tête `844ef16`, versés tels quels par la session, niveaux de titres et chemins du bloc-notes exceptés : `actuary-approfondi` (IA), partie A ; `regulatory-approfondi` (IA), partie B. Les scripts cités, sous le bloc-notes de la session, ne sont pas versés. Suites : retouches portées par `c45442c` ; issue proposée en B créée, #637.*

## A. Validation de la documentation de fin de branche (B73, `a8e0cdc..844ef16`)

### Verdicts

| Objet | Verdict |
|---|---|
| #632 (`5c81d9d`) | **validé avec réserves** : D2, D3, D4, D7, mineurs |
| #633 (`3164512`) | **validé avec réserves** : D1, D5, D6, D8, mineurs |
| #628 (`936c3f1`) | **validé** |
| Exigences E2.8 et E2.23 (`cdab1d4`) | **validé** |

- Aucun constat bloquant ni majeur. Aucun résultat, statut du moteur, verdict ni référence n'est touché.
- **D1 est à corriger avant la sortie du brouillon** : la conclusion est juste, mais l'argument écrit est faux. Les sept autres tiennent dans le même commit `docs:`.

### Les sept points signalés

1. **Cible θ^w : juste.** Σ wEμ / Σ wEμ̃ est bien la moyenne des μ/μ̃ de poids wEμ̃. La phrase qui suit est incomplète (D2).
2. **« Réunir les âges… rapproche du régime » : à remplacer** (D3). Tel quel, c'est faux en général. Un énoncé exact existe.
3. **« Pourquoi ces étapes » : validé.** J'ai confronté le texte à `ADMISSION_PONDERATION` (12 refus) et au tableau. K1 est un ajustement par moindres carrés ordinaires sur la table, donc déterministe.
4. **Indépendance de D^w_b et D^w_r : conclusion juste, raison fausse** (D1).
5. **Montants égaux : juste à exposition fixe, pour des unités indépendantes.** La condition « par unité d'observation » manque (D5).
6. **R33 : le désaccord est exact, son explication est déformée** (D6). Lu dans `R33.tsv` pour les hommes de 86 à 90 ans :
   - rapport 0,503 ; Fay-Feuer [0,264 ; 1,040] ; log-normal [0,289 ; 0,876] ;
   - concentration 0,72 à ces âges, 14,9 aux âges extrapolés.
7. **#628 : les deux paragraphes sont validés.** Ils sont conformes à `R/donnees.R` (l. 3176-3181, 3339-3346, 3420-3444) et aux tests #628.

### Constats (tous mineurs ; lignes de `docs/latex/doc_outil_tables.tex`)

**D1, l. 32910-32912 (#633).** Le décès unique d'une tête ne rend pas les deux sommes indépendantes : il exclut qu'elle compte dans les deux. *Mesuré* sur une tête observée dans b puis dans r :
- covariance des indicatrices : −0,0497, soit −p_b p_r ;
- covariance des martingales : 0,0002, erreur Monte-Carlo 0,0003.

L'indépendance vient du modèle de Poisson sur des cellules disjointes. Remplacer « Une tête n'ayant qu'un décès, dans une seule cellule, $D^{w}_b$ et $D^{w}_r$ sont indépendantes pour des événements de Poisson indépendants. » par :

> `Pour des événements de Poisson indépendants, à exposition fixe, $D^{w}_b$ et $D^{w}_r$, sommes sur des cellules disjointes, sont indépendantes, même si des têtes sont exposées dans les deux groupes. Le décès d'une tête n'étant compté que dans une cellule, $\hat V_b$ et $\hat V_r$ n'ont pas de terme commun.`

Et l. 32919-32921, remplacer « Sous le modèle de survie, où l'exposition est aléatoire, la normalité reste une \emph{hypothèse}, examinée par simulation (parties~B et~B+ ci-dessous). » par :

> `Sous le modèle de survie, où l'exposition est aléatoire, les deux sommes, centrées de leur compensateur, sont seulement non corrélées~; leur normalité et leur indépendance à la limite restent une \emph{hypothèse}, examinée par simulation (parties~B et~B+ ci-dessous).`

**D2, l. 23733-23734 (#632).** Si la référence n'a pas la bonne forme et si les montants varient avec l'âge, θ^w et θ diffèrent même sans effet du montant. Remplacer « \textbf{Les deux n'estiment donc pas la même grandeur} si la mortalité dépend du montant. » par :

> `\textbf{Les deux n'estiment donc pas la même grandeur} si la mortalité dépend du montant, ou si le rapport $\mu/\tilde\mu$ varie avec l'âge et la répartition des montants aussi~: leur écart ne mesure pas à lui seul l'effet du montant.`

La mention du moteur reste vraie et ne change pas.

**D3, l. 23771-23773 (#632).** *Démontré* : si c* est la cellule du plus grand montant, V_s ≥ V_c*, donc w²_M,s / V_s ≤ w²_M,c* / V_c*. *Contre-exemple* à « rapproche » : une cellule à 0,01 réunie à une cellule à 1 donne 0,99. Remplacer « Réunir les âges d'un segment rapproche du régime sans l'assurer~: quelques montants peuvent dominer un segment entier. » par :

> `Le rapport $w_{M,s}^2 / V_s$ d'un segment ne dépasse jamais le plus grand de ceux de ses cellules (\emph{résultat exact}), mais il peut dépasser celui de certaines d'entre elles~: réunir les âges n'assure pas le régime, et quelques montants peuvent dominer un segment entier.`

**D4, l. 23749-23750 (#632).** Le biais à effectif fini n'est pas dit pour θ^w, dont la table finale est pourtant l'image. *Mesuré* (500 têtes, 1 % à 100, force cumulée 1,31, R = 20 000) : +3,7 %, erreur Monte-Carlo 0,2 point ; +0,1 % à montants égaux. La spécification (§ 3) donne jusqu'à +7,2 %. Ajouter après « contrairement à $\hat\theta_s$. » :

> `Il est convergent, mais, comme le taux pondéré, il n'est pas sans biais à effectif fini~: le biais, positif au premier ordre, croît avec la concentration des montants exposés (section~\ref{sec:brut-pondere}, «~Biais à effectif fini~»)~; la table positionnée en hérite.`

**D5, l. 32922 et 32925-32926 (#633).** Une tête à plusieurs contrats de même montant ne remplit pas la condition.
- Remplacer `\textbf{Montants tous égaux}. Les bornes` par `\textbf{Montants par unité d'observation tous égaux}, et constants. Les bornes`.
- Remplacer « À exposition fixe, leur couverture est alors au moins égale au niveau. » par `À exposition fixe, et pour des unités d'observation indépendantes, leur couverture est alors au moins égale au niveau.`

**D6, l. 3113-3115 (#633).** Mon avis ne parle pas d'« un petit nombre de décès » : 89 décès, pour 112 attendus sous la loi vraie. Il attribue cela au **rapport**, non au désaccord des intervalles. Remplacer « L'avis d'\code{actuary} l'attribue […] non à une erreur de calcul. » par :

> `L'avis d'\code{actuary} tient le rapport de ce groupe, nettement inférieur à~1, pour un effet du jeu simulé, non pour une erreur de calcul~: moins de décès à ces âges que n'en attend la loi vraie, et quelques gros montants qui dominent~; la fermeture, qui y relève les taux, l'accentue.`

**D7, l. 17912 (#632).** `controler_rapports_montants()` ne compare au plafond que la borne supérieure. La session corrige déjà le commentaire du code (`R/exposition.R`, arbre de travail). Remplacer « n'est pas fini, dans l'ordre, ou au plus égal au plafond » par :

> `n'est pas fini ou est hors d'ordre, ou si une borne supérieure produite dépasse le plafond`

Même point l. 32970-32971 (#633) : remplacer « à chaque rapport, avec le plafond $1/\pi$ pour une partie de segment » par `à chaque rapport, la borne supérieure ne pouvant dépasser $1/\pi$ pour une partie de segment`.

**D8, l. 33059-33060 (#633).** « deux profils d'âge, dont une répartition de montants » mêle deux facteurs. La sortie du script donne 2 effectifs × 2 profils × (5 répartitions à g = 0 + 4 à g = 0,3) = 36. Remplacer « deux profils d'âge, dont une répartition de montants croissant avec l'âge » par :

> `deux profils d'âge~; montants égaux ($g = 0$ seulement), log-normaux, «~1~\% à 100~» et croissant avec l'âge, $g = 0$ ou $0{,}3$`

### Retour

- **Statut** : `complet`.

- **Vérifié** (R 4.3.3, copie de `HEAD`, hors plateforme de référence)
  - *Concordance* : `concordance_doc_moteur.R --strict` donne 900 tests, 0 échec, code 0.
  - *Couverture* : constat rejoué en entier (4 min). Les quatre MD5 et toutes les lignes sont identiques au relevé, et aucune règle n'est déclenchée. J'ai recompté 77 scénarios sur 126 à 99,5 % ou plus et le minimum de 95,16. Le tableau a été comparé à la lecture au § 4 de l'avis du 25/12.
  - *Formules* : elles ont été lues contre `bornes_sous_groupe()`, `loi_gamma_montants()`, `rapports_montants()` et les gardes. L'exemple à la main (51 et 52 ans, SMR) est recalculé par le moteur, valeurs égales.
  - *Fay-Feuer* : « du côté qui élargit l'intervalle » n'a aucun contre-exemple sur 91 412 cas, à trois niveaux (constat, non démontré).
  - *Décomptes* : 560 tolérances (161, 41, 240, 33, 85) ; 196 mentions, dont 24 différentes ; 880 grandeurs de R33.
  - *Lignes directrices* (SHA-256 identique) : p. 5/40 et 39/40, citations exactes.
  - *Règlement délégué* : art. 19, § 1, b), et art. 30, d), lus au JO de 2015 ; E2.23 est exact.

- **Hypothèse** : normalité asymptotique sous le modèle de survie. Elle est correctement nommée dans le texte.

- **Non vérifié par moi**
  - Rapporté d'autres sources : les fourchettes « 80,9 à 83,5 % » et « 79,8 à 82,4 % » (relecture sous Fable, correctement attribuées), et les marges de mesure de l'ADR 0009.
  - Consolidations du 14/11/2024 et du 30/01/2027 : l'identité vient de `regulatory`, mon téléchargement a échoué.

- **Informations manquantes** : Fay et Feuer (1997), toujours non lu. Le texte le dit.

- **Décisions non résolues** : aucune.

- **Critères déclenchés** : aucun.

- **Prochaine action recommandée** : un commit `docs:` pour D1 à D8, puis concordance `--strict` et recompilation du PDF. Appliqués mot pour mot, ces textes ne demandent pas de nouvelle consultation. L'arbre de travail contient deux fichiers modifiés non commités, qui ne viennent pas de moi : `R/exposition.R` et `tests/unitaires/test_fermeture_ponderee.R`. S'ils sont commités, le nouveau test de la garde de sortie pourra être cité au paragraphe « Fermeture d'une table pondérée par les montants ».

Scripts et sorties : `<bloc-notes>/actuary_doc_b73/` (`m.R`, `biais.R`, `cote.R`, `couv.log`, `conc.log`). Aucune écriture dans le dépôt.

## B. Contrôle de conformité de la documentation de fin de branche (B73, PR #636)

*Agent `regulatory` (IA), 25/12/2026, sur `844ef16`, `git diff a8e0cdc HEAD` limité à `docs/latex/doc_outil_tables.tex` et `docs/exigences.md`. Aucune écriture dans le dépôt.*

### Verdict

**Conforme, avec cinq retouches mineures, toutes dans `doc_outil_tables.tex`. Aucun constat bloquant ou majeur.**
- **Citations** : toutes sont exactes au mot près.
- **`table_du_moment`** : reste conforme après la réécriture. Il n'y a rien à changer dans `R/rapport.R` ni dans la citation du document.
- **`docs/exigences.md`** : E2.23 et la note d'E2.8 sont conformes telles quelles.
- **Proposition de `docwriter`** : la ligne E2.23 et le versement des extraits vont dans une issue. Seule la ligne E2.25 du tableau est à compléter maintenant (constat 4).

### Matrice

| Élément | Emplacement | Source relue | Verdict |
|---|---|---|---|
| A132-18, 2°, b), et sixième alinéa | tex 13323-13327 | JO n° 301 du 29/12/2015, texte 35, p. 5 | conforme, au mot près |
| A223-8 et A932-3-11, muets sur la pondération | tex 13327-13330 | deux extraits DILA versés : ni « pondér » ni « montant » | conforme ; constat 2 |
| Deux lectures, neutralité (M1210) | tex 13330-13346 | A132-18, A132-19 ; Lignes directrices, p. 5/40 | **interprétation**, bien laissée ouverte ; constat 3 |
| Règle des rentes viagères | tex 13349-13354 | A132-18, neuvième alinéa ; A223-8 ; A932-3-11 | conforme, incomplet ; constat 2 |
| Arrêté du 01/08/2006, art. 2 | tex 13352-13354 | lecture sur l'image du 24/12/2026, non refaite | conforme |
| C3 (taux technique, inflation, réassurance) | tex 13125-13134 | Lignes directrices, chap. 1, I et II.1, p. 5/40 | conforme ; constat 5 |
| E2.23, art. 29 et 30, d) | exigences 49 | JO L 12, p. L 12/35 (image) ; consolidations du 14/11/2024 et du 30/01/2027 | conforme |
| Note de lecture d'E2.8 | exigences 24 | `ADMISSION_PONDERATION` (`R/donnees.R`) ; tex 32937-32942 | conforme (code lu, non exécuté) |
| Homogénéité d'un groupe réuni | tex 12414-12416 | règlement délégué, art. 19, § 1, b), p. L 12/31 | **écart mineur** ; constat 1 |
| `table_du_moment`, et le paragraphe qui la suit | tex 42274-42307 ; `R/rapport.R` 2429-2441 | JO, art. 29 ; Lignes directrices, p. 4/40 | conforme |
| Ratio en montants | tex 32846-32851 | Lignes directrices, chap. 4, III.2.b, p. 39/40 | conforme, au mot près |

### `table_du_moment` après réécriture : conforme

- Les Lignes directrices demandent la vérification sans imposer de méthode. « Aident à la vérification sans la remplacer » ne promet donc rien de trop.
- Dire les trois conditions du découpage rend la mention plus exacte que la version que j'avais confirmée. Le lecteur sait qu'une table lissée demande une construction séparée.
- La partie sur l'art. 29 n'a pas changé. Elle vaut toujours que la table doive porter l'évolution elle-même (T1) ou que le calcul l'ajoute (T2).
- Les conditions techniques s'appuient sur la lecture et la mesure d'`actuary`. Je ne les ai pas rejouées.

### Constats (tous mineurs)

#### 1. `doc_outil_tables.tex:12415-12416` : l'art. 19 ne demande pas de justifier l'homogénéité

- **Texte** (art. 19, § 1, b)) : « des données sont disponibles pour chacun des groupes de risques homogènes utilisés […], et aucune donnée pertinente n'est exclue de ce calcul sans justification ». La justification porte sur l'exclusion de données. L'homogénéité des groupes est supposée.
- **Origine** : ma remarque du 24/12/2026 reliait déjà les deux trop directement.
- **Remplacer** « l'homogénéité du groupe ainsi formé est à justifier par l'utilisateur (règlement délégué (UE) 2015/35, art.~19, §~1, b)~; E2.9). » **par** :

```latex
l'homogénéité du groupe ainsi formé est à apprécier et à justifier par
l'utilisateur (E2.9). Pour les provisions techniques, le règlement délégué (UE) 2015/35,
art.~19, §~1, b), raisonne par «~groupes de risques homogènes~», sans dire comment
l'homogénéité s'établit.
```

#### 2. `doc_outil_tables.tex:13327-13330` et `13349-13350` : provisions omises, renvoi ambigu

- A223-8 et A932-3-11 fixent un plancher sur « les tarifs **et les provisions techniques** ». A132-18 ne vise que le tarif. Le document les dit « de même structure », puis ne parle que du tarif.
- La mention `comparaison_rente_ponderee` couvre pourtant le domaine des provisions.
- « Même article » arrive après la citation de trois articles et des Lignes directrices.
- **Remplacer** « (lecture de \code{regulatory-approfondi}, 24/12/2026) » **par** :

```latex
(extraits DILA versés sous \code{docs/sources/}, relus par \code{regulatory} le 25/12/2026)
```

- **Remplacer** « La règle des rentes viagères (neuvième alinéa du même article) […] sans distinguer selon la pondération. » **par** :

```latex
La règle des rentes viagères (A132-18, neuvième alinéa) compare le tarif tiré des
tables du~b) à celui des tables homologuées, sans distinguer selon la pondération~;
A223-8 et A932-3-11 font de même pour «~les tarifs et les provisions techniques~».
```

#### 3. `doc_outil_tables.tex:13335-13336` : la lecture exigeante est donnée sans son appui

- La lecture littérale reçoit l'appui des Lignes directrices (l. 13344). La lecture exigeante n'en reçoit aucun. Pour rester neutre (M1210), il faut montrer l'appui de chacune.
- **Remplacer** « ces textes visent la mortalité de personnes, ce qu'une moyenne pondérée par les montants n'est pas par elle-même~; » **par** :

```latex
les mots «~démographiquement équivalentes~» et «~taux de mortalité annuel à un
âge donné~» (A132-19, à propos des décalages d'âge) viseraient la mortalité de
personnes, ce qu'une moyenne pondérée par les montants n'est pas par elle-même~;
```

- **Source** : JO n° 301 du 29/12/2015, texte 35, p. 5 (A132-18, sixième alinéa ; A132-19).

#### 4. `doc_outil_tables.tex:46994` (ligne E2.25) : liste des textes non versés devenue incomplète

- La branche cite les art. 19 et 29 du règlement délégué sans les verser. Le document le dit à la l. 42306 pour l'art. 29, mais pas dans cette liste.
- **Remplacer** « du 21/12/2006 et du 30/12/2015 (versions électroniques), \#13, \#268~; » **par** :

```latex
du 21/12/2006 et du 30/12/2015 (versions électroniques), \#13, \#268, et règlement
délégué (UE) 2015/35, art.~19 et~29 (JO L~12 du 17/01/2015, p.~L~12/31 et~L~12/35)~;
```

#### 5. `doc_outil_tables.tex:47080` (références, Lignes directrices) : passages du complément C3 absents

- **Insérer** après « sections~\ref{sec:rapport-fige} et~\ref{sec:unite-observation}~; » :

```latex
chap.~1, I et II.1 (p.~5/40), relus par \code{regulatory} le 25/12/2026 sur le texte
extrait du même PDF (SHA-256 remesuré)~; section~\ref{sec:ponderation-montants}~;
```

Ces cinq retouches ne changent ni code, ni résultat, ni mention du rapport. Après application, il faut recompiler le PDF et relancer la batterie de concordance.

### Proposition de `docwriter` : une issue, pas maintenant

- **Ligne E2.23** : le manque précède la branche. Les mentions fondées sur les art. 77 et 22 datent de B59 et B60, et E2.24 est absente aussi. Les deux lignes sont à traiter ensemble.
- **Versement** : aucune règle ne l'impose. E2.25 vise les textes de Légifrance, et l'art. 29 est cité avec page et empreinte.
- **Précédent** : le projet a versé puis relevé les passages européens cités mot à mot par le code (M922, M964). L'art. 29 est maintenant dans ce cas : il figure dans chaque table finale de mortalité, sans test contre un relevé de la source. Une issue est donc justifiée.
- **Pourquoi pas ici** : le versement touche `docs/sources/`, un script, un relevé et un test, hors du périmètre de B73.

**Issue proposée** (à créer sur accord du mainteneur ; libellé `needs-triage`, sans `bug` puisqu'aucun texte cité n'est faux)

Titre : `docs, tests : verser les art. 19, 29 et 30 du règlement délégué (UE) 2015/35, étendre le relevé figé, compléter la traçabilité (E2.23, E2.24)`

> *Rédigé par l'agent regulatory (IA).*
>
> Depuis #628, la mention `table_du_moment` cite au mot près l'art. 29 du règlement délégué (UE) 2015/35. L'art. 19, § 1, b), est cité par la documentation et l'art. 30, d), par E2.23. Aucun des trois n'est versé. Les passages de l'art. 22 et de la directive le sont, avec un relevé figé et un test (M922, M964, #544).
>
> À faire :
> 1. verser sous `docs/sources/` les p. L 12/31 et L 12/35 du JO L 12 du 17/01/2015 (PDF source, SHA-256 `bdd6c697f1c73da9e44f68152f3efde0d92f44c3b3b8db66e2ae9b8603d77aac`), avec leur provenance ;
> 2. étendre `releve_couche_texte_joue.R` et son CSV à l'art. 19, § 1, b), à l'art. 29 et à l'art. 30, d) ;
> 3. comparer la citation de `table_du_moment` au relevé, comme le test M25 ;
> 4. ajouter E2.23 et E2.24 au tableau `tab:tracabilite`, dont l'introduction dit qu'une exigence absente « n'est pas encore mise en œuvre » ; retirer alors les art. 19 et 29 des « textes cités non versés » de la ligne E2.25.
>
> Aucun résultat ne change.

### Retour

- **Statut** : `complet`.
- **Résultat** : conforme ; cinq retouches mineures, textes ci-dessus ; `table_du_moment` et `docs/exigences.md` inchangés.
- **Preuves** :
  - *Vérifié sur la source aujourd'hui* :
    - par script, douze passages cités (JO de 2015, JO L 12, Lignes directrices), tous retrouvés au mot près ;
    - texte entier de A223-8 et A932-3-11 ;
    - image de la p. L 12/35 ;
    - art. 19, 22, 29, 30, 35, 137, 138, 152, 153 et 218 identiques entre les deux consolidations ; art. 29 et 30 identiques au JO ;
    - empreintes des quatre fichiers téléchargés, égales à celles déjà consignées.
  - *Vérifié par lecture du code, non par exécution* : admissions et refus de la note d'E2.8.
  - *Non refait* : mesures d'`actuary` sur `par_annee` ; arrêté du 01/08/2006 (lu le 24/12/2026) ; batteries et compilation.
- **Informations manquantes** : version consolidée d'A132-18 et notice ACPR du 01/12/2023, toujours non lues. Sans effet sur ce diff.
- **Décisions non résolues** : création de l'issue ci-dessus (accord du mainteneur).
- **Critères déclenchés** : A132-18 admet deux lectures, déjà tranché par M1210 (neutralité). Aucun désaccord avec `actuary` ni avec un ADR.
- **Prochaine action recommandée** : `docwriter` applique les constats 1 à 5 en un commit `docs:`, puis PDF et batterie de concordance ; aucune nouvelle revue de ma part si les textes sont repris tels quels.
- **Bloc-notes** : `<bloc-notes>/regulatory_doc_b73/cit.py` (citations) et `<bloc-notes>/regulatory_doc_b73/cmp.py` (consolidations).
