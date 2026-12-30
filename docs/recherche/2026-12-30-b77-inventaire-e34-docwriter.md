# Inventaire #653 : chiffres issus d'une exécution dans `docs/latex/doc_outil_tables.tex`

> *Rédigé par l'agent docwriter (IA), le 30 décembre 2026, étape (0″) de B77.* Inventaire seul : les traitements sont des suggestions, ni validées par `actuary` ni décidées par le mainteneur. Relevé ligne à ligne : `2026-12-30-b77-inventaire-e34.tsv`.

État lu : lignes du document à `4fdd41d`, inchangé à `dfbb2fa` (`docs/latex`, `R/` et `tests/` sans différence). Aucun fichier du dépôt modifié, aucun commit, aucune écriture GitHub.

## 1. À retenir

- **225 emplacements relevés, en 12 familles.** 28 relèvent des exceptions déjà décidées ; 197 n'ont aucune mention, dont 27 (F11 et F12) où la portée d'E3.4 est douteuse.
- **Il existe des précédents que l'issue ne cite pas** (`docs/feuille-de-route.md`, § 4), et ils tranchent déjà une partie des cas :

| Décision | Ce qu'elle a tranché |
|---|---|
| **M343** | Constat de #180 présenté sans chiffre d'exécution ; règle étendue aux chiffres de R13 et de R14. |
| **M555 (b)** | Mesures de domaine numérique de θ_80 : les ordres de grandeur sur cas construits **restent**, au statut « constat de mesure » ; le constat sur tirages (3 000 tirages adverses) **sort**. |
| **M724** | Valeurs du passage de #426 **retirées** ; verdicts L1 à L5 **gardés**. |
| **M676** | E3.4 appliquée à #236 : aucun chiffre reproduit. |
| **M768, M1144** | Une ligne par régénération est obligatoire (écarts et décomptes compris dans l'usage actuel). |
| **M1177** | « Limite documentée » pour l'avertissement de #620 : ce texte de décision cite lui-même une partie des chiffres du document. |

- **Un cas de l'issue est déjà couvert.** Le 98,60 % des l. 19726-19729 reprend la ligne E de `tab:couverture-ponderee` (l. 19781). La légende (l. 19764-19765) couvre « tableau et reprises de ses chiffres ». Il manque seulement un renvoi sur place.
- **Le document contredit déjà `CONVENTIONS.md` § 4 au sens littéral** : « ni nombre de tests ». Six passages en donnent (F10).

## 2. Limite retenue

**Compté** : un nombre obtenu en exécutant du code sur un jeu simulé, un plan de référence, un corpus ou des témoins, et qui rend compte du résultat observé.

**Non compté** :
- constantes et seuils du moteur, tolérances exigées par les tests ;
- paramètres de protocole (R, B, graines, tailles, plages) ;
- régions d'acceptation, quantiles et fausses alarmes calculés, admis par `CONVENTIONS.md` l. 27 (`tab:constats-c1`, `tab:constat-simulation`, `tab:constat-multi-a`, `tab:constat-logistique`) ;
- exemples à la main (l. 18611, 24834-24865, 35956-35973) ;
- valeurs imprimées d'une source ;
- inventaire du code (599 clés de `TOLERANCES` et sa ventilation, lignes de statut par plan) ;
- numéros d'exécution de la CI, versions, empreintes ;
- conclusions sans chiffre.

## 3. Tableau par famille

« Nb » = nombre d'emplacements (passages). Les lignes complètes sont données ci-dessous ; objet et source de chacune sont dans le relevé.

| F | Nature et origine | Nb | Mention | Péremption | Où le chiffre se lit déjà | Traitement suggéré |
|---|---|---|---|---|---|---|
| **F1** | Constats sous exception décidée : M622, M633, M723, M1274, M1276 | 28 | 15 dans le bloc, 13 sans mention sur place | Moyenne ; forte pour R36 | `docs/recherche/2026-12-25-b73-*`, `2026-12-27-b75-*`, `2026-12-29-b76-*` ; `R36.tsv` ; `seuil_cause_faible.R` | **Garder**, compléter les mentions (§ 4) |
| **F2** | Constats de simulation avec valeurs | 14 | Aucune | Moyenne ; non rejouables quand le script n'est pas versé | Commentaires de #408, #410, #185 et PR #624 ; `docs/recherche/` ; commit `86bedc2` pour 1 175 décès et +11,1 % | **Au cas par cas** (§ 5) |
| **F3** | Verdicts et décomptes de lectures, sans taux (« 32 sur 32 », « 51 taux dans leur intervalle ») | 7 | Aucune | Faible | Commentaires cités sur place | **Garder sans exception** (M724), en l'écrivant dans la règle |
| **F4** | Marges aux tolérances, permutations, perturbations | 26 | Aucune | **Forte** : toute régénération, clé ou plan nouveau | ADR 0009 pour l'essentiel, ADR 0011 et 0017 ; scripts de `tests/mesures/` | **Retirer avec renvoi** à l'ADR 0009, en gardant la classe, la règle des dix fois et le motif ; à défaut, une mention par paragraphe |
| **F5** | Régénérations et effets d'un changement (écarts avant / après, « 304 valeurs », « 880 grandeurs ») | 23 | Aucune | **Nulle** : faits datés | Fichiers R\*.tsv dans git, messages de commit, ADR 0009 | **Garder**, une seule mention en tête du paragraphe des régénérations ; hors de lui (l. 36329, 42093, 43612, 47325, 48661, 9943), retirer ou mentionner |
| **F6** | Valeurs lues sur un plan de référence ou un jeu à graine fixée | 20 | Aucune (R32, R34, R35 sans la mention que R36 porte) | **Forte** si régénération | R\*.tsv | R32, R34, R35 et les motifs R16, R17, R25 : **garder avec mention**, comme M1276 ; les autres : retirer |
| **F7** | Témoins et corpus numériques : solveurs, rang, sous-dépassement, supports binomiaux | 56 | Aucune | Moyenne ; faible si un test fige la valeur | Tests unitaires, `confirmation_point_rendu.R`, `robustesse_recoupement_positionnement.R`, commentaires | **Suivre M555** : garder les cas construits qui disent le domaine de validité ; retirer les décomptes et maxima sur tirages |
| **F8** | Écarts maximaux aux contre-vérifications (`asht`, `lifecontingencies`, Denuit-Goderniaux) | 3 | Aucune | Faible | Relevés de `tests/contre_verification/` | **Garder avec mention** |
| **F9** | Écriture des doubles, juges glibc et Python, plateformes | 15 | Aucune | Faible | ADR 0011 et 0008 pour la plupart ; 4 003 004 et 139 943 : **trouvés seulement dans la documentation** | **Garder avec mention unique** de section |
| **F10** | Bilans de batteries (« 2 054 tests », « 10 tests, 0 échec », « 51 fichiers ») | 6 | Aucune | **Forte** : 75 fichiers `test_*.R` aujourd'hui, contre 51 écrits (daté du 07/12) | Sortie des batteries, ADR 0011 | **Retirer** : interdits nommément par `CONVENTIONS.md` |
| **F11** | Mesures sur tables homologuées (12 826 cellules, 0 écart, plus petites marges) | 9 | Aucune | Quasi nulle | Fichiers de provenance, `tables_embarquees.R`, `controles_coherence_generation.R` | **Hors E3.4** (proposition) |
| **F12** | Calculs déterministes sous une loi choisie (biais de forme, niveaux exacts) | 18 | Aucune | Faible ; T73 à T82 figés par des tests | La formule elle-même ; tests | **Hors E3.4** (proposition) |

**Chronométrages et mémoire** : aucune valeur trouvée. Les passages concernés (l. 2446, 23025, 42830-42844, 46446) renvoient déjà ailleurs.

### Emplacements

- **F1** : 3184-3187 ; 13098-13101 ; 13131-13138 ; 13171-13172 ; 13219-13254 ; 19586-19592 ; 19671-19673 ; 19726-19729 ; 19741-19793 ; 19799-19800 ; 21339-21445 ; 21643-21645 ; 30992-31104 ; 31161-31192 ; 31195-31198 ; 31201-31277 ; 31289-31306 ; 32389-32397 ; 32408-32412 ; 32496-32506 ; 32597-32601 ; 32605-32661 ; 32665-32718 ; 32722-32752 ; 32759-32784 ; 35994-36072 ; 36078-36083 ; 48468-48495
- **F2** : 13399-13402 ; 13458-13478 ; 13485-13520 ; 19807-19810 ; 21991-22002 ; 22358-22362 ; 22372-22377 ; 22457-22461 ; 31081-31086 ; 31092-31093 ; 35526-35531 ; 36100-36105 ; 36437-36444 ; 47771-47775
- **F3** : 21544-21551 ; 21633-21652 ; 25392-25403 ; 25842-25849 ; 33450-33458 ; 38029-38040 ; 41302-41306
- **F4** : 3418 ; 3580-3589 ; 3604-3608 ; 3611-3622 ; 3624-3643 ; 3657-3669 ; 3679-3682 ; 3692-3698 ; 3701-3712 ; 3726-3730 ; 3747-3757 ; 3812-3815 ; 3839-3846 ; 3903-3904 ; 4078-4081 ; 4132-4161 ; 4177-4189 ; 4211-4221 ; 4248-4260 ; 4262-4270 ; 4307-4312 ; 22134-22144 ; 22240-22268 ; 22532-22576 ; 30360-30369 ; 42184-42194
- **F5** : 2747-2769 ; 4822-4825 ; 4946-4952 ; 5016-5024 ; 5035-5038 ; 5245-5248 ; 5302-5326 ; 5343-5363 ; 5376-5382 ; 5402-5409 ; 5412-5428 ; 5439-5440 ; 5450-5453 ; 5468-5469 ; 5481-5483 ; 5496-5497 ; 5519-5521 ; 9943-9946 ; 36329-36333 ; 42093-42098 ; 43612-43618 ; 47325-47330 ; 48661-48664
- **F6** : 3106-3108 ; 3162-3173 ; 3920-3923 ; 4088-4090 ; 4109-4110 ; 4347-4359 ; 4501-4503 ; 20617-20621 ; 20633-20635 ; 20788-20794 ; 25745-25748 ; 29209-29211 ; 30351-30360 ; 31672-31674 ; 37069-37071 ; 38498-38503 ; 38551-38553 ; 38619-38623 ; 38826-38827 ; 49814-49820
- **F7** : 11407-11409 ; 12687-12693 ; 14692-14697 ; 17811-17818 ; 17831-17833 ; 17853-17857 ; 19008-19012 ; 19088-19091 ; 21240-21263 ; 21268-21288 ; 21313-21318 ; 21900-21906 ; 21912-21922 ; 21950-21955 ; 21972-21991 ; 22117-22125 ; 22156-22161 ; 22243-22246 ; 22368-22372 ; 22409-22413 ; 22446-22453 ; 22808-22812 ; 22828-22845 ; 22889-22938 ; 23631-23635 ; 23664-23669 ; 23680-23700 ; 23724-23729 ; 23813-23819 ; 23879-23889 ; 23901-23904 ; 23972-23981 ; 24217-24223 ; 24926-24930 ; 25144-25156 ; 25256-25260 ; 25285-25322 ; 25486-25490 ; 25527-25565 ; 25603-25611 ; 25649-25652 ; 25666-25669 ; 25877-25880 ; 29153-29158 ; 34045-34048 ; 34072-34080 ; 35181-35203 ; 36301-36310 ; 36321-36351 ; 37160-37165 ; 37170-37176 ; 37184-37199 ; 37207-37221 ; 37250-37253 ; 37824-37829 ; 41331-41335
- **F8** : 20489-20493 ; 26575-26578 ; 28745-28748
- **F9** : 5741-5746 ; 15152-15159 ; 15164-15166 ; 42312-42314 ; 42322-42329 ; 42489-42492 ; 42500-42503 ; 42606-42607 ; 42617-42618 ; 42683-42694 ; 42849-42855 ; 43206-43208 ; 43247-43250 ; 46367-46373 ; 46920
- **F10** : 1787-1792 ; 3418 ; 3664-3665 ; 4254-4255 ; 25586-25587 ; 42358-42365
- **F11** : 6150-6156 ; 6315-6317 ; 6334-6341 ; 16009-16075 ; 16267-16365 ; 16385-16424 ; 29212-29222 ; 30232-30240 ; 40650-40656
- **F12** : 19283-19293 ; 24143-24146 ; 26698-26702 ; 27052-27054 ; 33165-33170 ; 33301-33309 ; 33312-33317 ; 33320-33336 ; 33338-33343 ; 33450-33465 ; 34479-34495 ; 35506-35509 ; 35538-35541 ; 40751-40754 ; 41247-41255 ; 47385-47398 ; 47545-47549 ; 48445-48456

## 4. F1 : ce que les mentions laissent de côté

- **Reprises de `tab:biais-segment`** (l. 13098, 13131, 13171) : la légende ne couvre que le « tableau », non ses reprises. Elle cite une date et M616, pas **M622**.
- **L. 48494** : cite une date, pas **M633**.
- **Second passage de #648** (l. 31195-31198 et 31289-31306) : pas de mention sur le texte. Celle de la l. 30984 (« ce constat ») précède ce passage ; seuls ses tableaux en portent une. M1274 couvre bien les reprises dans le texte.
- **L. 21643** : reprise de « Mesure sur R15 », loin de la mention M723.
- **L. 19586, 19671, 19726, 19799, 36078** : couvertes par la légende de leur tableau ; un renvoi suffirait.
- **R36, risque particulier.** M1276 demande une mise à jour si R36 est régénérée, mais ne nomme que « Plan R36 » et `sec:marge-quantile`. Ces passages citent aussi R36 et seraient oubliés :
  - l. 3418 : 1,95·10⁻³, table H, 124 ans ;
  - l. 3747-3757 : mode `b76` ;
  - l. 4262-4270 : 0,002 an, marges 2,29 et 20,9 ;
  - l. 4311 : 1,047 et 1,032 ;
  - l. 5519 : 875 grandeurs.

## 5. F2 : suggestion passage par passage

| Lignes | Suggestion | Motif |
|---|---|---|
| 13458-13520 (débordements manqués, fausses alertes) | Garder avec mention, en citant M1177 | Porte la limite d'un avertissement ; scripts non versés, donc non rejouable |
| 13399-13402 (+11,1 %) | Retirer, renvoi à `86bedc2` | Un seul jeu ; le sens suffit |
| 31081-31086 et 31092-31093 (mesure exploratoire hors du moteur) | Garder avec mention ; faire dire si M1274 la couvre | Fonde la phrase écrite par l'avertissement `incertitude_peu_evenements` ; fichier non versé |
| 36100-36105 (80,9 à 83,5 %) | Garder avec mention | Seul chiffrage de l'absence d'identifiant de tête sur le rapport pondéré |
| 19807-19810 (0,971 à 1,032) | Garder avec mention | Même constat que M1276, mais absent du tableau, donc hors de la lettre de la mention |
| 35526-35531 (seuil de ddl égal à 1) | Garder avec mention | Justifie une convention du moteur |
| 21991-22002 ; 22358-22362 ; 22372-22377 ; 22457-22461 | Retirer les valeurs, garder la conclusion | Rapportés, non remesurés, bornes dites « indicatives » |
| 36437-36444 (m8) | Retirer, renvoi au commentaire de #185 | Illustration |
| 47771-47775 (Z = −16,3) | Retirer | Prototype, variante absente du code |

## 6. Portée d'E3.4 douteuse : questions pour `actuary`, puis le mainteneur

1. **E3.4 vise-t-elle seulement les « résultats » ?** Elle dit que les résultats « sont dans le rapport figé et la fiche de construction ». Ni une marge de tolérance ni un témoin de solveur n'y figure. Lecture étroite : F4 à F9 sortent d'E3.4. Lecture littérale de `CONVENTIONS.md` : tout y entre.
2. **Calcul déterministe à partir d'une formule** (F12, et 98,60 % par sommation) : hors E3.4 si le lecteur peut le refaire sans le moteur ?
3. **Contrôles sur tables homologuées** (F11) : les entrées sont des sources, pas des simulations.
4. **Valeurs figées dans un test** (T80, T81, témoins de #603) : sont-elles des attendus, comme les « valeurs calculées » admises l. 27 ?
5. **Historique des régénérations** (F5) : M768 impose la ligne ; impose-t-elle aussi ses décomptes ?
6. **Texte du moteur cité.** L. 22538 : « 2,5e-5 au plus sur 23 permutations » est une chaîne de statut (`R/lissage.R:246`). La retirer de la documentation créerait un écart avec le code.
7. **Verdicts sans taux** (F3) : confirmer M724 comme règle générale ?

## 7. Méthode et ce qu'elle peut manquer

- **Repérage par scripts.** Première passe : phrases contenant un décimal, une puissance de dix, un millier ou un entier suivi d'une unité (1 945 phrases, toutes parcourues). Seconde passe : entiers seuls ou nombres en lettres près de « mesuré », « constat », « décompte », etc. (349 phrases, parcourues).
- **Tri par lecture** du contexte des passages retenus ou douteux, puis contrôle par les expressions « constat de mesure » et « constat de simulation ».
- **Ce contrôle** : 195 occurrences sur 315 et 121 sur 153 restent hors du relevé. Celles relues sont des définitions, des comportements sans valeur observée ou des protocoles. Pour « mesure », avant la l. 9560, j'en ai lu la plus grande partie dans une liste tronquée, non la totalité.
- **Peut manquer** :
  - un entier seul ou un nombre en lettres loin de tout mot-clé ;
  - un chiffre d'une phrase longue, lue par extraits autour des nombres ;
  - un chiffre présenté comme calculé alors qu'il a été mesuré ;
  - les bornes des emplacements, choisies à la main.
- **Les sources n'ont pas toutes été ouvertes.** Une recherche a retrouvé une partie des chiffres dans les ADR, `docs/recherche/` et les tests. « Trouvé seulement dans la documentation » vaut pour le dépôt et les messages de commit ; les commentaires GitHub n'ont pas été consultés.
- **Remesuré sur les références actuelles, conforme au texte** :
  - `smr/ecart` de R8, R9, R10, R15, R16, R17 ;
  - 880, 431, 756 et 875 grandeurs (R33 à R36) ;
  - 599 clés, ventilées 175 / 47 / 241 / 33 / 103 ;
  - 45 622 et 2 331 têtes (R34), 17 refus (R35) ;
  - facteurs, rentes et erreurs Monte-Carlo de R36 ;
  - survie 1,48·10⁻⁷ (R26), neuf inversions (R25).
- Aucun autre chiffre n'a été remesuré.

## 8. Écart repéré, non corrigé

Le même constat (32 889 cas, garde des sommes d'expositions) porte deux statuts : « constat de simulation concordant » l. 1238, « constat de mesure » l. 17831. D'après `sec:statuts`, le second semble juste. À confirmer par `actuary`.

## 9. Règle à écrire dans `CONVENTIONS.md` (proposition, étape 3 de l'issue)

- Seul le mainteneur décide une exception ; la mention cite son **numéro M**, pas une date seule.
- Elle se place dans la légende ou en tête du passage, et dit si elle couvre les reprises ; une reprise éloignée renvoie à cette mention.
- Elle nomme la source. Si la source est régénérée, `docwriter` met à jour tous les passages qui la citent, d'après une liste tenue avec la mention.
- La règle énumère ce qui est hors E3.4, selon les réponses au § 6.

Aucune issue nouvelle proposée : l'écart du § 8 peut entrer dans #653.

