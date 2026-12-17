# Handoff — claude/positionnement-brass-glm (17/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `51be404` (dernier commit avant celui-ci).
>
> **Batteries** sur l'arbre de `51be404` (avant commit ; mesures de `coder-approfondi`, *rapportées*, reprises par l'audit de `df6a6e6` sur une copie) : unitaires 7564 tests, 0 échec ; reproductibilité 999 tests, 0 échec, **2 échecs attendus** (R28 et R29 de `SANS_REFERENCE`, fichiers absents) ; concordance `--strict` 895 tests, 0 échec, **21 échecs attendus** (catalogue de #588 et #589 en attente de `docwriter`) ; `locale_latin1.R` 104 textes OK, `locale_c.R` 100 textes OK.
>
> **CI** (`gh api …/commits/<SHA>/check-runs`, 17/12/2026 vers 22:50 UTC) : `e6e989a` et `4959fed` : sept contrôles `success`. `51be404` : « Références (R 4.3.3) », « Contrôles du dépôt », « Documentation » et « Absence de Java » `success` ; les deux jobs de batteries et « Locales et écritures » `in_progress` au relevé. La poussée du présent handoff les annule ; la CI qui fait foi est celle de ce commit.

## 1. Suite prévue

B65 (PR brouillon #587) est arrêtée **au visa P6 du mainteneur**, à sa demande (« avance jusqu'au visa P6 (non inclus) puis rédige le handoff »).

**Première action : obtenir le visa P6** des tables finales nouvelles R28 et R29 (D13 (a), M1060). Elles ont été produites sur la CI, en mode `creation`, plans `R28,R29`, exécution https://github.com/Gerard-Garey/outil_tables/actions/runs/50174071711, au commit `51be404`.
- Artefact `references-50174071711` : id 17171879248, 2 462 780 octets, expire le 17/03/2027.
- MD5 : `R28.tsv` `11a2b3d5bdb65bcd2bba19f45edd2b54`, `R29.tsv` `c403fe99d00c2a889d7344b303de7ca2`.
- `ecarts.txt` : R1 à R27 « comparaison réussie ; admis oui », R28 et R29 « admis oui », verdict `OK`. Les fichiers R1 à R27 de l'artefact ne diffèrent des fichiers commités que par l'en-tête (commit, exécution, date).
- Pour présenter les tables au mainteneur, voir rubrique 3.

Après le visa, dans l'ordre (§ 1.68 de `docs/feuille-de-route.md`, et réponse de la session du 17/12/2026) :

1. **Commit des références.** La session télécharge l'artefact (`gh api repos/Gerard-Garey/outil_tables/actions/artifacts/17171879248/zip`) et contrôle les MD5 ci-dessus. Elle commite `tests/reference/R28.tsv` et `R29.tsv` seuls (domaine `tests:`, plateforme consignée dans le message, précédent `03cde6c` puis son commit de référence), puis retire R28 et R29 de `SANS_REFERENCE` (`tests/test_reproductibilite.R`). Ne pas recopier R1 à R27 de l'artefact.
2. **(4) `docwriter`**, une consultation par issue (#588, puis #589), un commit `docs:` chacune. Il retire les 21 lignes de `tests/concordance_attente.csv`.
   - Surface d'impact : messages des commits `6daab78`, `84f3470`, `ea717cb` (correctif P0 du solveur), `df6a6e6` (aucune) et `51be404` (« R1 à R29 », « vingt-sept plans », « 443 clés » → 466, bornes asymptotiques à 1e-10).
   - Phrases de fond des constats (S) : avis d'`actuary-approfondi` (seconde lecture), recopié en rubrique 2.
   - Ensuite, validation du diff de la documentation par `actuary-approfondi`. `regulatory` relit aussi, la note II1291-12 étant citée.
3. **(5)** Revue finale complète (règle 10) : `audit` en effort `high` et `/code-review`, sur `git diff main...HEAD`, mesures sur `git archive`.
4. **(6)** Consignation de fin par `architect-approfondi` : décisions de cette session à numéroter à partir de **M1068** (rubrique 4) ; annotation de l'ADR 0009 (466 clés, P4) et de l'ADR 0015 (TD 88-90 embarquée en table de référence de R28 et R29).
5. **(7)** Handoff de fin, contrôles de sortie du brouillon (`docs/agents/handoff.md`), CI verte, sortie du brouillon.

## 2. En cours, et pourquoi

Rien de non commité. Ce que les commits ne disent pas :

- **(C) contre-vérification MortalityLaws** : script versé (`a19c92b`), non exécuté (R ≥ 4.5.0 requis ; décision du mainteneur : « script versé, report »). Selon `actuary-approfondi`, les tolérances du contrôle préalable (`TOLERANCE_HX` 1e-6, `TOLERANCE_THETA` 1e-4) exigent l'optimum à environ 1e-10 près en log-vraisemblance et risquent d'arrêter le script avec un `reltol` usuel. Recommandation : avant l'exécution, passer en métrique standardisée (perte de log-vraisemblance ≤ 1e-6, |Δθ|/se ≤ 1e-3, hx ≤ 1e-4 relatif). Hors B65. Commentaire proposé sur #5 au moment de l'exécution : ce même texte.
- **Constats (S) : lecture d'`actuary-approfondi`, définitive.**
  - Sorties consignées : #588 commentaires 7821591532 (R = 1 000) et 7821930153 (R = 5 000) ; #589 commentaires 7821592040 et 7821930495. Les premières sorties (7820913733, 7820914137) précèdent la correction C1.
  - Conclusions : méthode 2 sans défaut ; écart M80 chiffré sur la variante **littérale** du critère L1 (q̂ = D/E^c, note § 2.2), la variante favorable venant en complément ; méthode 3 : coefficients presque colinéaires, valeurs ajustées stables dans la plage.
  - Une queue limite : inférieure à 90 ans, H0, 4 000 décès (0,032 contre [0,018 ; 0,032] à R = 5 000), non établie.
  - « E = E^c » est une **lecture** du § 2.3 de la note, et non un écart : la documentation la présente comme telle, avec la seconde lecture (exposition actuarielle).
  - Phrases prêtes pour `docwriter` (texte d'`actuary-approfondi`, à transmettre tel quel) : écrites dans le bloc-notes de la session (`/tmp/claude-0/s/120258209851/scratchpad/phrases_docwriter_S.md`), **perdu avec le conteneur**. Pour les reconstituer : relancer `actuary-approfondi` sur les quatre commentaires ci-dessus, avec la consigne « phrases définitives pour docwriter, variante littérale en tête ».
- **Correctif P0** (`ea717cb`, `e6e989a`) : décidé par le mainteneur et visé par `actuary-approfondi`. R1 à R27 sont identiques. Sur le plan R28, α̂_F vaut −0,95745756748857247 dans la référence produite, valeur mesurée par `actuary` sous la règle (i).
- **Réserves mineures non corrigées** (corps de la PR #587) : #588 n4, Q-b, c1 ; #589 m3, rang QR sur le plan brut. À corriger dans un commit de suite revu sur son diff, ou à proposer en issue à la consignation de fin.
- **Tomas et Planchet** : deux références discordantes (EAJ 2014, doi:10.1007/s13385-014-0095-y ; IME 63 (2015) 169-190), aucune lue ; `docwriter` cite les deux, « non lu ».
- **Note II1291-11 v1.4** (exposition) : non versée, non lue. Elle pourrait trancher la lecture de E.

## 3. En attente du mainteneur

- **Visa P6** de R28 et R29 (tables finales nouvelles). Éléments, lus dans l'artefact par la session (entrée de R10, empreinte `35ca5537…` ; TD 88-90 ; plage 20-90 ; 142 cellules ; segmentation par sexe) :

  | | R28 (`brass`) | R29 (`glm_reference`) |
  |---|---|---|
  | Coefficients F (e.t.) | α −0,9575 (0,082), β 1,0370 (0,024) | β0 −7,337 (2,87), β1 0,359 (0,309), β2 0,0592 (0,026) |
  | Coefficients H (e.t.) | α −0,3599 (0,068), β 1,0629 (0,020) | β0 −6,627 (2,35), β1 0,393 (0,253), β2 0,0578 (0,022) |
  | Décès F / H ; itérations ; demi-pas | 1 667 / 2 541 ; 6 / 5 ; 0 / 0 | 1 667 / 2 541 ; 4 / 4 ; 0 / 0 |
  | Déviance F / H (69 ou 68 ddl) | 70,89 / 68,98 | 63,90 / 59,69 |
  | q F à 20 / 50 / 70 / 90 ans | 0,00043 / 0,00214 / 0,01109 / 0,0874 | 0,00020 / 0,00208 / 0,01191 / 0,0762 |
  | q H à 20 / 50 / 70 / 90 ans | 0,00066 / 0,00342 / 0,01832 / 0,1440 | 0,00032 / 0,00333 / 0,01957 / 0,1272 |
  | Validation (`positionnee`) | khi-deux 122,6 (138 ddl, p 0,82) ; déviance 139,9 (p 0,44) ; SMR 0,9995 (descriptif, lien non canonique) | rapport de vraisemblance 1 contre 3 : 9,62 (p 0,008) F, 20,39 (p 3,7e-5) H ; Σ attendus = observés |

  Sous Brass, l'écart à la loi vraie atteint +96 % vers 20 ans, à cause de la bosse des accidents de TD 88-90 : R28 fige une erreur de modèle, sans conséquence pour la non-régression (avis d'`actuary-approfondi` sur les plans).
- **Issues proposées, non créées** :
  - (a) suite des constats (S) : niveau de 100 décès, queues des deux côtés, loi hors des deux modèles ; texte d'`actuary-approfondi`, à reconstituer ;
  - (b) contrôle de dépôt qui refuse tout littéral non ASCII de `R/` absent de latin-1, hors commentaire ; aucun contrôle ne l'attrapait, seul `locale_latin1.R` l'a vu par R29 (`df6a6e6`).
- Lecture de E dans la note II1291-12 : aucune décision requise ; le mainteneur peut retenir une lecture. Versement éventuel de la note II1291-11 v1.4.

## 4. Renvois

- **PR** : #587 (brouillon) ; bilan du journal (22:37 UTC) et escalades de cette session en commentaire : https://github.com/Gerard-Garey/outil_tables/pull/587#issuecomment-7823408130 (à reporter au corps de la PR à la sortie du brouillon).
- **Issues** : #588, #589 (commentaires des constats) ; créées le 17/12/2026 sur accord du mainteneur : **#591** (`lisser_poisson()`, demi-pas sur le bruit d'arrondi), **#592** (extrapolation hors des âges exposés), **#593** (option (b), probabilité de Brass par `-expm1`) ; #5 (commentaire (C) à venir).
- **Décisions du mainteneur du 17/12/2026**, à consigner à partir de **M1068** :
  - P0 (a) : correction du solveur dans B65 ;
  - P1 à P4 acceptés : plans R28 et R29, graine de R10, 23 clés, bornes asymptotiques à 1e-10 ;
  - P5 : issues #591 à #593 ;
  - versement de la note II1291-12 ;
  - (C) : script versé, exécution reportée ;
  - « avancer jusqu'au visa P6 (non inclus) ».
  - Décisions de la session : option (a) de C1 ; ordre (S), (C), (R) du plan.
- **Feuille de route** : § 1.68 ; § 4 jusqu'à M1067 (`f2041b8`).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | Consignation de M1067 | `f2041b8` |
  | Note II1291-12 versée (`docs/sources/`) | `9a4c642` |
  | (S) scripts brass, glm_reference ; (C) script et jeu | `fc92be1`, `b7a1e6a`, `a19c92b` |
  | P0, `moteur:` puis `tests:` | `ea717cb`, `e6e989a` |
  | (S) C1, m1 à m4 | `646f98f`, `4959fed` |
  | « … » de `R/rapport.R` (latin-1) | `df6a6e6` |
  | Plans R28, R29 (`tests:`) | `51be404` |

- **Handoff précédent** : `8a3a92e`.

## 5. Skills, agents et workflows suggérés

- **Visa et commit des références** : la session seule (jamais un agent), à partir de l'artefact de la CI.
- **(4)** : `docwriter` (deux consultations), puis `actuary-approfondi` pour la validation, et `regulatory` pour la relecture des citations de la note.
- **(5)** : `audit` en effort `high`, et `/code-review`.
- **(6)** : `architect-approfondi`, avec un brief ciblé (les consultations `architect` ont souvent atteint leur limite de tours).
- **Fable** : 0/3 pour B65.
- Bilan du journal à relever **avant** la sortie du brouillon (`bilan_journal.sh --depuis 2026-12-17T11:41:13Z`). Le conteneur de cette session n'est pas celui du bilan déjà collé : le relevé ne couvrira que le conteneur courant.
