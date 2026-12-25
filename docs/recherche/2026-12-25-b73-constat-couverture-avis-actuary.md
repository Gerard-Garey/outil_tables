# Constat de couverture du rapport et du SMR en montants : avis de clôture de l'étape (6) de B73 (#633)

> *Rapport de l'agent `actuary-approfondi` (IA), 25 décembre 2026. Lecture seule. Porte sur le passage unique au commit `314e565` (relevé : `2026-12-25-b73-constat-couverture-releve.md`, identique ligne à ligne à la sortie d'origine). Les empreintes imprimées du script et de `R/brut.R`, `R/exposition.R` et `R/validation.R` sont celles des fichiers actuels. Aucune simulation relancée.*

FF : Fay-Feuer. LN : log-normal. EMC : erreur de Monte-Carlo, en points. Niveau 95 %. k : numéro du scénario.

**Étape (6) : close, critère 17 satisfait.** Rien, côté couverture, ne s'oppose à la création de R33. Aucun statut du moteur n'est à changer. Une phrase d'une mention est à préciser, sans bloquer (§ 3).

## 1. Conformité au plan et critère 17

| Règle | Résultat lu | Verdict |
|---|---|---|
| R0, montants égaux, sans aléa | écart relatif maximal 1,3e-15 ; huit couvertures égales aux valeurs attendues ; masse omise ≤ 4,1e-13 | non déclenchée |
| R1, LN, partie A, g = 0 | 20 comparaisons, 0 dépassement | non déclenchée |
| R2, FF du rapport de sous-groupe | 126 comparaisons, 0 dépassement ; minimum 95,16 (k = 204 ; c + 3 EMC = 95,80) | non déclenchée |
| R3, FF du SMR agrégé | 44 comparaisons, 0 dépassement ; minimum 95,01 (k = 204 ; c + 3 EMC = 95,66) | non déclenchée |

- **Le plan est respecté** : parties I, A, A+, B et B+ ; 126 scénarios ; R = 20 000 (A, A+) et 10 000 (B, B+) ; graines prévues ; w_M selon la précision du 25/12.
- **C'est bien le code du moteur qui est mesuré.** L'écart est nul avec `construire_table()` et d'au plus 4,3e-16 avec `rapports_montants()`.
- **Conséquences** : la variante (a) (M1209) est maintenue et M1183 n'est pas rouverte.
- **R33 peut être créée**, sur la CI seule et avec le visa du mainteneur (critère 16). Le plan place l'étape (5), #628, avant (R2), et je ne vois pas #628 dans `R/`. L'ordre relève de la session et d'`architect`, non du constat.

## 2. Ce que le constat établit, et n'établit pas

**Fay-Feuer**
- **Établi** : aucune couverture inférieure à 94,5 % n'est établie dans ces scénarios. Toutes les couvertures simulées des règles R2 et R3 sont à 95,0 % ou plus. À montants inégaux, les minimums sont 96,64 pour le rapport (k = 54) et 95,80 pour le SMR (k = 220).
- **Prix à payer** : la couverture atteint 99,5 % ou plus dans 77 scénarios sur 126 pour le rapport. L'intervalle peut ne rien dire : Pareto, 1 000 décès, π = 0,1, largeur médiane 8,53 pour un rapport qui ne peut dépasser 1/π = 10 (k = 23).
- **Non établi** : une couverture au moins égale au niveau. Une grille finie n'en établit pas, et des cas inférieurs sont connus pour l'intervalle de Fay-Feuer d'une somme pondérée.

**Log-normal**
- **Établi** : il peut être beaucoup trop étroit. Les minimums sont 42,79 pour le rapport (k = 51) et 56,71 pour le SMR (k = 305). Il est sous 90 % dans 56 scénarios sur 126 pour le rapport.
- **Établi aussi** : il est proche du niveau, et plus étroit que FF, quand aucun montant ne domine. Exemple : log-normaux σ = 1, 1 000 décès, π = 0,5, couverture 94,70, largeur 0,199 contre 0,296 (k = 12).

**Carrés par contrat (sans `id_tete`)**
- **Mesuré en B+** : FF ne descend pas sous 95,49 (SMR, k = 303). LN perd 1,6 à 2,3 points à montants log-normaux.
- **Cela n'établit pas que FF tient le niveau sans `id_tete`.** B+ met peu ce défaut à l'épreuve, pour deux raisons :
  1. Les contrats d'une tête y ont des montants indépendants et ne sont pas tous en vigueur au décès. La variance par contrat y vaut encore 0,86 à 0,88 fois la variance par tête (σ = 1), et 0,98 à 0,99 fois pour « 1 % à 100 ».
  2. La surlargeur de FF hors du régime asymptotique masque ce qui reste.
- **À la limite**, les deux intervalles couvriraient environ 93,2 à 93,4 % (σ = 1) et 94,8 % (« 1 % à 100 »). C'est la formule du § 4, évaluée sans tirage par intégration numérique, en moyenne sur les portefeuilles. Les 93,19 du LN (SMR, k = 304) s'y accordent.

**Limites communes**
- Niveau 95 % seulement, et au moins 30 décès espérés dans le segment.
- En B+, chaque scénario repose sur un seul portefeuille tiré : sa couverture est conditionnelle à ce portefeuille.
- Sous le modèle de survie, la normalité asymptotique reste une hypothèse, examinée par simulation.
- Le passage n'a pas eu lieu sur la plateforme de référence.

## 3. Textes du moteur

**La règle « aucun statut ne porte de chiffre de simulation » est suivie.** *Mesuré* sur le paquet installé depuis `HEAD` : parmi 8 190 textes du moteur, statuts assemblés de la validation compris, aucun ne porte un nombre suivi de « % ». « 80 à 87 % » n'existe plus que dans trois documents de `docs/recherche/`.

| Texte | Verdict |
|---|---|
| `HORS_REGIME_FF` ; statut FF des sous-groupes (« le plus souvent supérieure au niveau ») | juste |
| `HORS_REGIME_LN` ; statut LN des sous-groupes (« beaucoup trop étroit quand les montants sont dispersés ») | juste |
| `SANS_TETE["bornes"]` (« peut alors être nettement inférieure au niveau (constat de simulation) ») | **juste**, voir ci-dessous |
| Mention `validation_ponderee` | juste |
| Mention `ponderation_intervalles`, dernière phrase | **à préciser** |

- **`SANS_TETE["bornes"]` et B+ ne se contredisent pas.** Le statut dit « peut ». Il s'appuie sur la formule du § 4 et sur la relecture sous Fable : têtes à un, deux ou trois contrats de même montant, clos ensemble, FF de 80,9 à 83,5 et LN de 79,8 à 82,4 (3 scénarios, R = 20 000). La documentation doit citer cet appui, car le constat (6) ne le donne pas.
- **Ne pas reprendre « 80 à 87 % »** : cette fourchette mêle deux plans de simulation.
- **`ponderation_intervalles` (`R/rapport.R`, texte de B72)** dit que, sans identifiant de tête, « les deux intervalles sont trop étroits, même dans ce régime ». C'est vrai dans le régime. Hors de lui, c'est trop général pour FF : en B+, sa couverture par contrat va de 95,49 à 100,00. Remplacer « les deux intervalles sont trop étroits, même dans ce régime. » par :

> « les deux intervalles sont trop étroits dans ce régime, même sur une grande base ; hors de ce régime, la largeur de l'intervalle de Fay-Feuer peut masquer ce défaut sans le corriger. »

Cette correction revient à `coder`, avant l'étape (7), car la documentation cite la mention mot pour mot. Aucun résultat ne change.

## 4. Pour `docwriter` (étape (7))

**Phrases**

> Le script `tests/mesures/constat_couverture_rapport_pondere.R`, hors CI, mesure la couverture des intervalles que rendent `bornes_sous_groupe()` et `taux_poisson_pondere()` elles-mêmes, au niveau 95 %. Quatre règles d'arrêt étaient fixées avant le passage ; aucune ne s'est déclenchée. **Aucune couverture de Fay-Feuer inférieure à 94,5 % n'est établie dans ces scénarios** (126 pour le rapport d'un sous-groupe à son segment, 44 pour le SMR agrégé). Ce n'est pas une garantie : une grille finie n'établit pas de minimum.

> L'intervalle de Fay-Feuer est le plus souvent trop large. L'intervalle log-normal peut être beaucoup trop étroit : sa couverture simulée tombe à 42,79 % (EMC 0,35) pour le rapport et à 56,71 % (EMC 0,50) pour le SMR. Quand aucun montant ne domine, il est proche du niveau et le plus étroit des deux.

> Dans la partie B+, chaque scénario repose sur un seul portefeuille tiré : sa couverture est conditionnelle à ce portefeuille.

**Formule du cas sans `id_tete`** (généralise les 83,4 % déjà écrits) :

> Soit V_t = Σ_j E[D_j] (Σ_c w_jc)² la variance de D^w quand les montants d'une tête j sont sommés, et V_c = Σ_j E[D_j] Σ_c w_jc² ce qu'estiment les carrés sommés par contrat, c parcourant les contrats en vigueur au décès. Dans le régime asymptotique, la couverture des deux intervalles tend vers 2 Φ(z √(V_c / V_t)) − 1. Agrandir la base ne corrige rien. Pour le rapport d'un sous-groupe à son segment, la formule vaut si V_c / V_t est le même dans le sous-groupe et dans le reste. À contrats tous de même montant, clos par le même décès, V_c / V_t = Σk / Σk², k étant le nombre de contrats d'une tête, sommes prises sur les têtes décédées. Pour un niveau de 95 % : 83,4 % si chaque tête a deux contrats ; 85,6 % si 60 %, 30 % et 10 % des têtes en ont un, deux et trois ; 80,1 % si ces trois cas sont également fréquents (*résultat asymptotique*).

> Une simulation du troisième cas, à exposition fixe, donne pour le rapport de 80,9 à 83,5 % avec Fay-Feuer et de 79,8 à 82,4 % avec le log-normal (3 scénarios, R = 20 000, EMC de 0,26 à 0,28 ; *constat de simulation* de `docs/recherche/2026-12-24-b73-relecture-fable.md`, § 1, non rejoué par le script ci-dessus). Dans la partie B+, où les contrats d'une tête ont des montants indépendants et ne sont pas tous en vigueur au décès, la perte est plus faible, et la surlargeur de Fay-Feuer la masque : cela ne montre pas que cet intervalle tient le niveau sans identifiant de tête.

**Tableau**

*Légende* : couverture, en %, au niveau 95 % ; entre parenthèses, EMC en points. Largeurs : médianes, **en valeur du rapport ou du SMR**, non rapportées à la cible, à la différence du tableau du taux pondéré. π : part du sous-groupe dans les attendus pondérés ; le rapport ne dépasse pas 1/π. g : intensité proportionnelle à w^g. Un intervalle log-normal non défini compte comme non couvrant. « 100,00 » est un arrondi. *Constats de simulation*, sauf la partie I, sommée (*approximation numérique*).

| Scénario | R | Fay-Feuer | Log-normal | Largeurs FF / LN |
|---|---|---|---|---|
| **Rapport du sous-groupe au segment** | | | | |
| I, montants égaux, 100 décès, π = 0,1 ; 0,5 | – | 96,677 ; 96,055 | 95,677 ; 95,174 | – |
| I, montants égaux, 1 000 décès, π = 0,1 ; 0,5 | – | 95,572 ; 95,353 | 95,042 ; 95,017 | – |
| A, log-normaux σ = 1, 100 décès, π = 0,5, g = 0 (k = 10) | 20 000 | 100,00 | 93,48 (0,17) | 1,200 / 0,566 |
| A, σ = 1, 1 000 décès, π = 0,5, g = 0 (k = 12) | 20 000 | 99,79 (0,03) | 94,70 (0,16) | 0,296 / 0,199 |
| A, σ = 2, 1 000 décès, π = 0,5, g = 0 (k = 18) | 20 000 | 100,00 | 92,07 (0,19) | 1,312 / 0,504 |
| A, Pareto 1,2, 1 000 décès, π = 0,1, g = 0 (k = 23) | 20 000 | 100,00 | 82,47 (0,27) | 8,530 / 0,887 |
| A, 1 % à 100, 1 000 décès, π = 0,1, g = 0 (k = 29) | 20 000 | 99,39 (0,06) | 62,94 (0,34) | 2,409 / 1,948 |
| A, 1 % à 100, 100 décès, π = 0,1, g = +0,3 (k = 51), plus petit LN | 20 000 | 99,34 (0,06) | **42,79** (0,35) | 5,940 / 0,796 |
| A, 1 % à 100, 1 000 décès, π = 0,5, g = +0,3 (k = 54), plus petit FF à montants inégaux | 20 000 | 96,64 (0,13) | 95,06 (0,15) | 0,530 / 0,490 |
| A+, un décès géant espéré, dans le reste (k = 103) | 20 000 | 99,08 (0,07) | 59,73 (0,35) | 2,030 / 1,216 |
| B, montants égaux, 3 000 têtes, 75-90 ans, g = 0 (k = 204), plus petit FF | 10 000 | **95,16** (0,21) | 94,93 (0,22) | 0,092 / 0,091 |
| B, étendue des 36 scénarios | 10 000 | de 95,16 (0,21) à 100,00 | de 73,24 (0,44) à 95,44 (0,21) | – |
| B+, carrés par tête, étendue des 8 scénarios | 10 000 | de 97,08 (0,17) à 100,00 | de 81,84 (0,39) à 94,76 (0,22) | – |
| B+, carrés par contrat, étendue des 8 scénarios | 10 000 | de 96,95 (0,17) à 100,00 | de 78,92 (0,41) à 94,42 (0,23) | – |
| **SMR agrégé** | | | | |
| B, montants égaux, 3 000 têtes, 75-90 ans, g = 0 (k = 204), plus petit FF | 10 000 | **95,01** (0,22) | 94,87 (0,22) | 0,087 / 0,086 |
| B, σ = 1, 500 têtes, 60-70 ans, g = 0 (k = 205) | 10 000 | 98,69 (0,11) | 94,26 (0,23) | 0,861 / 0,613 |
| B, 1 % à 100, 500 têtes, 60-70 ans, g = 0 (k = 213) | 10 000 | 99,59 (0,06) | 58,63 (0,49) | 3,120 / 2,495 |
| B, montants croissant avec l'âge, 3 000 têtes, 75-90 ans, g = 0 (k = 220), plus petit FF à montants inégaux | 10 000 | 95,80 (0,20) | 94,85 (0,22) | 0,120 / 0,115 |
| B, étendue des 36 scénarios | 10 000 | de 95,01 (0,22) à 99,64 (0,06) | de 58,63 (0,49) à 95,44 (0,21) | – |
| B+, carrés par tête, étendue des 8 scénarios | 10 000 | de 95,87 (0,20) à 99,59 (0,06) | de **56,71** (0,50) à 95,56 (0,21) | – |
| B+, σ = 1, 3 000 têtes, 75-90 ans (k = 304), carrés par tête | 10 000 | 97,09 (0,17) | 94,89 (0,22) | 0,159 / 0,142 |
| Mêmes jeux, carrés par contrat | 10 000 | 95,97 (0,20) | 93,19 (0,25) | 0,150 / 0,133 |
| B+, carrés par contrat, étendue des 8 scénarios | 10 000 | de 95,49 (0,21) à 99,58 (0,06) | de 56,70 (0,50) à 95,34 (0,21) | – |

**Règles de citation**
- Donner toujours le scénario, R, l'EMC et le statut.
- Ne jamais écrire « exact », « garanti » ni « au moins égale au niveau » pour ces intervalles à montants inégaux.
- L'EMC tient à R, non à l'erreur d'estimation d'un rapport.
- L'EMC accolée à un minimum de grille est celle du scénario qui le donne.

## Retour

- **Statut** : `complet`.
- **Résultat** : étape (6) close ; critère 17 satisfait ; R33 peut être créée, sous visa du mainteneur ; statuts justes et sans chiffre ; une mention à préciser, non bloquante.
- **Preuves**
  - *Vérifiées* : sortie lue en entier ; minimums, maximums et décomptes extraits par script de la sortie ; relevé et sortie identiques ; empreintes ; recherche dans les textes du paquet installé ; valeurs 83,4, 85,6 et 80,1 recalculées ; rapports de variance de B+ calculés sans tirage (`/tmp/claude-0/s/287067875943/scratchpad/limite_contrat.R`).
  - *Hypothèse* : normalité asymptotique sous le modèle de survie.
  - *Rapportées par la session* : passage unique sous les graines définitives.
  - *Non vérifiées* : constat non refait sur la plateforme de référence ; simulation de la relecture sous Fable citée, non relancée.
- **Informations manquantes** : Fay et Feuer (1997), Fay (1999), Tiwari, Li et Zou, toujours non lus. Ne pas leur attribuer l'intervalle du sous-groupe.
- **Décisions non résolues** : visa de R33 (mainteneur) ; ordre de (5) et (R2) (session, `architect`).
- **Critères déclenchés** : validité sous le modèle de survie établie par simulation seule, déjà signalée. Aucun désaccord, aucun changement de résultat.
- **Prochaine action recommandée** : verser cet avis et le relevé dans un commit `docs:` ; confier à `coder` la phrase de `ponderation_intervalles`, avec l'étape (5) ; demander le visa de R33 ; donner à `docwriter` les §§ 2 et 4.

## Complément du 25 décembre 2026

*Même agent, même statut ; transcrit par la session principale, abrégé sans changement de fond.*

- **Avertissement `ponderation_unite_contrat`** (`R/donnees.R`) : même affirmation trop générale que la mention, à changer. L'avertissement se lit seul : il dit ce qu'est le régime. Texte : « Rôle « montant » sans identifiant de tête : les carrés des montants sont sommés par contrat. Si une tête a plusieurs contrats, la variance des événements pondérés est sous-estimée. Les intervalles sont alors trop étroits dans le régime asymptotique (aucun montant ne domine), même sur une grande base ; hors de ce régime, la largeur de l'intervalle de Fay-Feuer peut masquer ce défaut sans le corriger. Le plus grand montant d'une cellule est celui d'un contrat, non d'une tête. » Aucune référence ne porte cet avertissement (*lu*) ; l'empreinte du résultat change pour toute construction pondérée sans `id_tete`, aucun taux, table ni verdict. Les statuts `SANS_TETE` restent inchangés.
- **#628, refus des deux motifs ensemble** : l'ordre des orientations, unité puis tête, est approuvé ; la voie donnée pour l'unité, renoncer à la segmentation, lève les deux motifs.
- **#628, décompte de `exclusion_segments_multiples`** : compter les seules lignes du motif est juste ; la propagation ne vient que de motifs de ligne, jamais de segment (*lu*, `evaluer_motifs_stocks()`). Les nombres de deux avertissements ne s'additionnent pas, une ligne pouvant porter plusieurs motifs d'unité.
