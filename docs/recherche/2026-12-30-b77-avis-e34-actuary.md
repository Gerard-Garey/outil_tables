# Avis de fond sur l'inventaire de #653 (étape (0″) de B77)

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (0″) de B77.* **Décisions du mainteneur du 30/12/2026** : Q1 à Q4, option (a) partout ; le lot 2 est porté par #657.

Document lu à `4fdd41d`. Aucune écriture dans le dépôt ni sur GitHub.

**Conclusion.** Aucune famille ne se traite d'un bloc. Le critère que je propose est ce que le chiffre établit :
- **Il reste** s'il établit une propriété, une limite ou le domaine de validité d'une méthode.
- **Il sort** s'il documente la mise au point du code : marge à une tolérance, comparaison avant / après, nombre de tests.

| Traitement | Passages |
|---|---|
| Exceptions déjà décidées (F1) : garder, compléter les mentions | 28 |
| Admis sans exception | 108 |
| Garder avec mention nouvelle | 21 |
| Retirer le chiffre, garder la conclusion et le renvoi | 68 |
| Total | 225 |

**Point que l'inventaire ne signale pas.** L'introduction du document (l. 234-236) affirme qu'il « ne porte aucun chiffre issu d'une exécution (E3.4), sauf exceptions décidées par le mainteneur et signalées à côté des chiffres ». C'est inexact aujourd'hui, et un certificateur lit cette phrase en premier. Quel que soit le choix, elle et le texte doivent concorder.

## 1. Réponses aux questions du § 6 et au § 8

1. **Portée d'E3.4 : lecture large.**
   - La lecture étroite (« les seuls résultats d'une construction ») est possible sur le texte, mais la pratique l'écarte.
   - M555 (b) a appliqué E3.4 à des mesures de domaine numérique, et M724 à des mesures de lissage. M723 a demandé une exception pour des propriétés déterministes.
   - Adopter la lecture étroite rouvrirait ces décisions.

2. **Calcul déterministe (F12) : hors E3.4**, à trois conditions :
   - la formule et toutes les entrées sont dans le texte ;
   - aucune entrée ne vient d'un jeu simulé ;
   - le statut est nommé.

   M723 ne s'y oppose pas : (Hq)/q y est calculé avec les poids de R15, donc sur un jeu simulé. `CONVENTIONS.md` l. 27 admet déjà les « valeurs calculées ».

3. **Tables homologuées (F11) : hors E3.4.** Ce sont des contrôles d'une source (E2.26), pas des résultats. Garder la date et le script.

4. **Valeur figée par un test : ce critère ne suffit pas.** Les fichiers R1 à R36 figent tout ce qu'ils contiennent, et E3.4 serait vidée. Est admis l'attendu écrit en dur dans un test, sur des entrées construites par ce test, et cité à la précision que le test contrôle.

5. **Historique des régénérations : déjà tranché.** `CONVENTIONS.md` l. 115 (M768, M1144) demande les « écarts constatés (grandeurs et décomptes, remesurés) ».
   - Cela vaut pour les 16 passages de F5 situés dans « Références existantes » (l. 4663 à 5527).
   - Les 7 autres n'en relèvent pas, dont l. 2747-2769, que l'inventaire ne range pas parmi eux.

6. **Texte du moteur cité (l. 22538) : hors E3.4, à garder mot pour mot.**
   - C'est une citation de `R/lissage.R:246`.
   - Garder aussi, avec mention, le maximum 2,4636·10⁻⁵ et son protocole : c'est la provenance d'un chiffre que l'outil affiche. Le reste du passage (historique des versions, segment 2) peut sortir.

7. **Verdicts sans taux : confirmer M724 comme règle générale.** Un verdict nomme sa règle, sa source et le nombre de cas examinés. « Aucun écart sur N cas » est un verdict. Une borne de Clopper-Pearson tirée de ce zéro estime un taux et n'en est pas un.

**§ 8, l. 1238 et l. 17831 : « constat de mesure » est le bon statut.**
- Le décompte de 32 889 cas n'est rapporté à aucune loi (`CONTEXT.md`, « Constat de mesure »). Corriger la l. 1238.
- L'erreur vient de l'ADR 0009 (l. 1423), qui écrit « constat de simulation concordant ». `architect` peut y porter une mention corrective.

**Trois défauts voisins, relevés à la lecture :**
- **l. 42322-42329** : « constat de mesure » couvre aussi une borne de Clopper-Pearson (3,0·10⁻⁶). Or `CONVENTIONS.md` l. 116 classe la borne d'un événement jamais observé en constat de simulation. Garder « 0 faute sur 999 493 », retirer la borne.
- **l. 13458-13510** : fréquences simulées sans erreur Monte-Carlo, ce que demande `CONVENTIONS.md` l. 116. Majorants calculés (0,5/√R) : 1,2 point à 2 000 réplications, 3,6 points à 200, 11,2 points à 20.
- **l. 24926, 36331 et 41331** : « constat » sans son qualificatif. Écrire « constat de mesure ».

## 2. Avis par famille

« Sans mention » veut dire admis par la règle du § 3, avec statut et source.

| F | Nb | Avis | Exceptions dans la famille | Ce que perdrait un certificateur ou un contrôleur si tout partait |
|---|---|---|---|---|
| F1 | 28 | Garder (décidé). Compléter 13 mentions, ajouter M622 (`tab:biais-segment`) et M633 (l. 48494) | aucune | L'essentiel : couvertures réelles, biais d'exclusion, marges qui manquent leur niveau |
| F2 | 14 | Partage : 6 avec mention, 3 sans, 5 retirés | **Mention** : 13458, 13485, 19807, 31081, 31092, 36100. **Sans** : 22358, 22457, 35526 (verdicts). **Retirer** : 13399, 21991 et 22372 (bornes et valeurs seules), 36437, 47771 | Pour les 6 : quand un avertissement se tait à tort, et combien coûte l'absence d'identifiant de tête. Pour les 5 : une illustration |
| F3 | 7 | Garder sans mention (M724) | aucune | La conclusion même des vérifications |
| F4 | 26 | Retirer 22, renvoi à l'ADR 0009. Garder classe, facteur, règle des dix fois et condition de réexamen | **Mention** : 3604 (nombre de termes, qui fonde la condition de réexamen), 22532, 42184 (écart croissant jusqu'à 3·10⁶ lignes). **Sans** : 3903 (aucune valeur observée) | Rien sur la table. Le contrôleur du code lit les marges dans l'ADR |
| F5 | 23 | Garder 16 (décidé) et 5 sans mention (9943, 36329, 42093, 47325, 48661 : verdicts d'identité ou calcul) | **Retirer** : 2747 (renvoi au paragraphe des régénérations), 43612 | La traçabilité des changements de référence |
| F6 | 20 | 10 avec mention, 1 sans, 9 retirés | **Mention** : 3106, 3162, 20617, 20633, 20788, 31672, 38498, 38551, 38619, 38826. **Sans** : 29209 (verdict). **Retirer** : 3920, 4088, 4109, 4347, 4501, 25745, 30351, 37069, 49814 | Pour les 10 : ce que chaque plan éprouve, les inversions créées par une marge (R25), la validité des fausses alarmes |
| F7 | 56 | 34 sans mention (cas construits, calculs, verdicts), 2 avec, 20 retirés | **Mention** : 23680 (bruit d'arrondi sur très grandes bases), 35181 (erreur de la p-valeur asymptotique, jusqu'à 23 % à \|z\| = 4). **Retirer** : 12687, 17811, 17853, 21313, 22117, 22243, 22409, 22808, 23664, 23724, 23813, 23879, 23901, 25256, 25285, 25527, 25603, 25649, 25666, 25877 | Pour les 36 : où la méthode refuse ou s'effondre. Exemple, l. 22368 : q̂ = 2,1·10⁻⁸ pour q = 4·10⁻⁴. Pour les 20 : l'état d'un code antérieur ou un maximum sur corpus |
| F8 | 3 | Garder sans mention : le relevé est versé | aucune | La seule preuve par une implémentation tierce |
| F9 | 15 | Garder 11 sans mention : verdicts d'identité entre plateformes | **Retirer** : 42322 (borne seule), 42489, 43206, 43247, renvoi à l'ADR 0011 | La portée de la reproductibilité |
| F10 | 6 | Retirer le nombre de tests, garder « 0 échec » | aucune | Rien. Le « 51 fichiers » de la l. 1790 est périmé : 75 aujourd'hui (mesuré) |
| F11 | 9 | Garder sans mention | aucune | La preuve de la transcription des tables |
| F12 | 18 | Garder sans mention | l. 33450 : −2,9 % et −4,4 % ne sont figés par aucun test, le texte le dit déjà | Les biais de forme des fermetures et les niveaux réels des tests |

**Écarts avec les suggestions de `docwriter` :**
- F7 : je ne retiens pas « figé par un test » comme motif suffisant.
- F8 et F9 : pas de mention d'exception, la règle générale suffit.
- F6 : je garde les l. 20617, 20633, 20788 et 31672.

**Sondage du classement**
- J'ai affiché et lu en entier 213 passages sur 225, et 12 en partie (surtout de longs tableaux de F1 et de F11). Le classement est juste dans l'ensemble. Trois corrections : 36301 et 35181 sont des calculs exacts (nature F12), et 3903 ne porte aucun chiffre observé.
- **Recherche d'oublis.** Hors inventaire, un filtre (mot de mesure ou de constat, avec un nombre voisin) donne 110 lignes, en 90 groupes, tous parcourus.
  - Il trouve 8 oublis : 3535, 24014, 34240, 34925, 36742, 37234, 41131, 41287.
  - Aucun n'est un constat de simulation chiffré. Trois sont à retirer (3535, 34240, 36742), les autres relèvent de la règle générale.
  - Ces 8 passages ne sont pas dans les totaux. Le filtre ne voit pas un chiffre éloigné de ces mots.

**Précaution avant tout retrait.** Une recherche automatique dans les ADR, `docs/recherche/`, `tests/` et `R/` ne retrouve pas les valeurs de 14 des 68 passages à retirer :
- 3747, 3812, 3839, 3920, 4248, 4307, 21313, 22117, 22240, 23664, 23724, 25285, 25527, 25649 ;
- s'y ajoute la l. 36437, dont les valeurs sont dans un commentaire de #185.

Une écriture différente peut en expliquer une partie. Les verser d'abord dans une note de `docs/recherche/`.

## 3. Textes proposés

**`CONVENTIONS.md`, § 4, à la place du premier membre de l'item « Aucun chiffre issu d'une exécution »** (la phrase sur les constantes du code reste) :

> - **Chiffres issus d'une exécution** (E3.4). Par défaut, la documentation n'en porte aucun : ni nombre de tests, ni durée, ni marge à une tolérance, ni comparaison avant / après, ni valeur lue sur un jeu simulé ou un plan de référence.
>   - **Admis sans exception**, avec leur statut et leur source : (a) la valeur calculée par une formule du texte, sans jeu simulé ; (b) le contrôle d'une table embarquée ; (c) l'écart à une contre-vérification dont le relevé est versé ; (d) la mesure sur un cas construit, dont les entrées sont dans le texte ou dans un test, qui dit le domaine de validité d'une méthode ou d'un refus ; (e) le verdict sans taux, avec sa règle et le nombre de cas ; (f) le texte du moteur cité mot pour mot ; (g) l'historique des régénérations, dans son paragraphe.
>   - **Sur exception du mainteneur** : tout autre chiffre, dont un taux simulé. La mention, en légende ou en tête du passage, cite le numéro M, la source, et dit si elle couvre les reprises ; une reprise éloignée y renvoie. Si la source est régénérée ou rejouée, tous les passages qui la citent sont mis à jour.
>   - **Retrait** : la conclusion, son statut et le renvoi restent. La valeur se lit d'abord ailleurs dans le dépôt. Ce retrait ne contrevient pas à « Conservation ».

La dernière phrase est nécessaire : l'invariant « Conservation » n'admet aujourd'hui que la suppression d'un passage faux ou périmé.

**`docs/exigences.md`, E3.4 : une note suffit, sans changer l'exigence.**

> *Note de lecture du … (M…), sans changement de l'exigence* : « chiffre issu d'une exécution » vise tout nombre obtenu en exécutant le code sur un jeu simulé, un plan de référence ou des tirages, et non les seuls résultats d'une construction. Les catégories admises et la forme des exceptions décidées par le mainteneur sont fixées par `docs/latex/CONVENTIONS.md`, § 4.

**Introduction du document (l. 234-236)** : « Le document ne porte aucun chiffre issu d'une exécution (E3.4), hors les catégories admises par ses conventions de rédaction et les exceptions décidées par le mainteneur, signalées à côté des chiffres ».

## 4. Questions pour le mainteneur

**Q1. Quels chiffres la documentation peut-elle porter sans vous demander à chaque fois ?**
La règle dit « aucun chiffre issu d'une exécution ». Prise à la lettre, elle interdit aussi un calcul que le lecteur peut refaire, le contrôle d'une table officielle, la comparaison à un autre logiciel ou « aucun écart sur 1 000 cas ». 92 passages sont concernés.
- **(a) Écrire une courte liste de catégories admises (recommandé)** : rien à retirer, une règle claire pour la suite.
- **(b) Garder la règle stricte** : 92 mentions à écrire, ou 92 retraits.
- **(c) Limiter la règle aux résultats d'une construction** : presque tout reste, mais il faut rouvrir M555, M723 et M724.

**Q2. Que faire des résultats de simulation et des valeurs tirées des jeux de référence ?**
32 passages. Exemples : la part des cas où un avertissement ne se déclenche pas, ou les âges où une marge inverse l'ordre entre hommes et femmes. Vous avez déjà gardé des chiffres semblables (M1274, M1276).
- **(a) Garder avec mention les 21 qui montrent une limite de l'outil, retirer les 11 qui illustrent seulement (recommandé)**.
- **(b) Tout garder** : 32 mentions, à remettre à jour si les jeux changent.
- **(c) Tout retirer** : le lecteur saurait qu'une limite existe, sans son ampleur.

**Q3. Que faire des chiffres de mise au point numérique ?**
51 passages : marges des tolérances de comparaison, écarts entre anciennes et nouvelles versions du code. Ils n'apprennent rien sur une table de mortalité, et une partie est à remesurer quand les plans ou les références changent.
- **(a) Les retirer, avec renvoi à la décision d'architecture ou au script, valeurs introuvables ailleurs versées d'abord dans une note (recommandé)** : texte plus court, moins d'entretien.
- **(b) Les garder avec une mention par section** : peu de travail maintenant, entretien à chaque branche.

**Q4. Faut-il tout faire dans cette branche ?**
- **(a) En deux temps (recommandé)** : la règle, les mentions et 17 retraits dans B77. Les 51 passages de Q3 vont à la seconde partie déjà prévue de la branche documentaire, sous une nouvelle issue.
- **(b) Tout dans B77** : une relecture nettement plus lourde, en même temps que le changement de notation (#214).

Sans objet si vous choisissez Q3 (b).

**À ne pas reposer :**
- les 28 passages de F1 (M622, M633, M723, M1274, M1276) ;
- les 16 lignes de l'historique (M768, M1144) ;
- les mesures de θ_80 sur cas construits (M555) ;
- les verdicts L1 à L5 (M724) ;
- les 6 nombres de tests (F10), déjà interdits par `CONVENTIONS.md`. À signaler seulement.

## 5. Ampleur pour `docwriter`

| Lot | Contenu | Passages |
|---|---|---|
| **1, dans B77** | Règle, note E3.4 (par la session), introduction ; 21 mentions nouvelles ; 13 mentions et 2 numéros M pour F1 ; statuts et erreurs Monte-Carlo du § 1 ; retraits F2 (5), F5 (2), F6 (25745, 30351, 37069, 49814), F10 (6) | 21 + 15 + 17 |
| **2, seconde partie** | Retraits F4 (22), F6 de tolérance (5), F7 (20), F9 (4) ; note des valeurs à verser ; les 3 oublis à retirer | 51 + 3 |

- **Le lot 1 tient dans B77**, en une consultation et un commit `docs:`, après #214. Ce sont surtout des ajouts d'une ligne.
- **Le lot 2 est à découper.** Les 68 retraits portent sur des blocs de 583 lignes au total, et le lot 2 en contient la plus grande part. Il réécrit des paragraphes denses de trois sections : non-régression, lissage de Poisson, vérifications du positionnement. Chaque retrait se relit contre l'ADR.
- **Il n'y a pas d'urgence sur le lot 2** : ces mesures sont en général datées ou rattachées à un commit, donc non fausses.
- **Entre les deux lots**, l'introduction doit dire que ces chiffres sont en cours de retrait, avec le numéro de l'issue.
- **Effet utile** : le lot 2 supprime quatre des cinq passages citant R36 que l'inventaire craint de voir oubliés (3418, 3747, 4262, 4307). Le cinquième (5519) est un fait daté.

**Issue à proposer si Q4 (a) est retenue** : « Documentation : retirer les chiffres de mise au point numérique (E3.4), avec renvoi », libellés `documentation` et `needs-triage`. Critères d'acceptation :
- plus aucune marge ni comparaison avant / après hors du paragraphe des régénérations ;
- chaque valeur retirée se lit ailleurs dans le dépôt ;
- classes, facteurs et conditions de réexamen inchangés ;
- concordance `--strict` verte, aucun fichier de `R/` ni de `tests/reference/` modifié.

## Retour

- **Statut** : `revue requise` (Q1 à Q4 reviennent au mainteneur).
- **Résultat** : § 1 à 5.
- **Vérifié** : texte d'E3.4, de `CONVENTIONS.md`, de `CONTEXT.md` et des décisions M citées ; introduction du document ; passages lus (sondage ci-dessus) ; 75 fichiers `test_*.R` ; chaîne de `R/lissage.R:246` ; ADR 0009 l. 1423 ; décomptes par traitement, calculés par script sur le relevé (total 225).
- **Hypothèse** : le lot 1 tient en une consultation (jugement sur le volume, non mesuré).
- **Non vérifié** : aucun chiffre du document n'a été remesuré, sauf le nombre de fichiers de tests. Les commentaires GitHub cités n'ont pas été ouverts. L'absence de 14 passages dans le dépôt repose sur une recherche de texte.
- **Informations manquantes** : aucune source introuvable. Les scripts des l. 13458-13520 et le fichier des l. 31081-31093 ne sont pas versés : ces chiffres restent « rapportés » et non rejouables.
- **Décisions non résolues** : Q1 à Q4 (mainteneur) ; mention corrective à l'ADR 0009, l. 1423 (`architect`).
- **Critères déclenchés** : deux lectures d'E3.4. C'est une ambiguïté du texte, non un problème de documentation disponible. Pas de désaccord avec `audit` ou `regulatory`, aucun changement de résultat.
- **Prochaine action recommandée** : poser Q1 à Q4 à l'étape P, puis confier le lot 1 à `docwriter` après #214.
