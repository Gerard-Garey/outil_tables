# Suivi d'une table d'expérience : ce que demandent les textes (E2.18, amont de `claude/suivi-experience`)

> *Rédigé par l'agent regulatory (IA), le 30 décembre 2026, pour l'étape (2) de B77 (`docs/feuille-de-route.md`, § 1.80). Lecture seule, sur `4fdd41d`. La forme du point d'entrée et de l'objet est hors sujet (futur ADR).*

**Objet.** Le suivi confronte une table existante (construite, homologuée ou certifiée) à de nouvelles observations.

**Statuts**
- **[V]** : lu sur la source le 30/12/2026. « image » : rendu de la page ; « texte » : couche texte.
- **[D]** : repris d'une lecture antérieure du dépôt, non relu ce jour.
- **[I]** : incertain.
- **[NT]** : non trouvé.

**Force**
- **P** : prescription d'un texte réglementaire.
- **RP** : règle professionnelle, qui engage l'actuaire agréé.
- **R** : recommandation.
- **S** : silence du texte.

## 0. Conclusions

1. **Deux suivis distincts coexistent.** Le suivi de certification relève de règles professionnelles et aboutit au maintien ou à l'abandon de la certification. La comparaison à l'expérience de Solvabilité II relève d'une prescription européenne et aboutit à l'ajustement des hypothèses. Mêmes statistiques, mais ni les mêmes auteurs, ni les mêmes conséquences.
2. **Le Code des assurances et le règlement ANC ne prescrivent aucun suivi.** L'obligation annuelle d'une table certifiée vient de l'Institut des actuaires.
3. **Pour le best estimate, la comparaison à l'expérience est obligatoire au moins une fois par an.** Elle se fait séparément par groupe de risques homogène (règlement délégué, art. 264, § 1 et 3).
4. **Aucun texte lu ne fixe de seuil, de test ni de niveau de confiance.** Un seuil de l'outil sera donc un paramètre déclaré, jamais une « norme ».
5. **L'outil fournit des statistiques et ne conclut pas.** Restent hors de l'outil : le maintien de la certification, le caractère systématique d'un écart, sa cause, l'ajustement et la suffisance des provisions.
6. **La « ventilation par sources » de l'orientation 87 n'est pas forcément une ventilation par sous-groupes** (LS1). C'est le point de lecture le plus important pour la spécification.

## 1. Code des assurances, A132-18 et A132-19

| Point | Ce que dit le texte | Force, statut |
|---|---|---|
| Périodicité | Rien | S [V, texte] |
| Grandeurs, ventilations, seuils | Rien | S [V, texte] |
| Validité dans le temps | Rien : ni durée, ni perte de la certification | S [V, texte] |
| Certification | « certifiées par un actuaire indépendant de cette entreprise, agréé à cet effet » (2°, b) | P [V, texte] |
| Origine des données | « établies d'après des données d'expérience de l'entreprise d'assurance, ou des données d'expérience démographiquement équivalentes » (sixième alinéa) | P [V, texte] |
| Rentes viagères | Le tarif tiré d'une table du b) « ne peut être inférieur » à celui des tables du a) (neuvième alinéa) | P [V, texte] |

- **Référence** : JO n° 301 du 29/12/2015, texte 35, p. 5 de l'extrait versé. L'insertion de 2017 au premier alinéa est sans effet ici [D].
- **Équivalents** : A223-8 (mutualité) et A932-3-11 (sécurité sociale) sont tout aussi muets sur le suivi [V, extraits DILA]. Leur plancher porte sur « les tarifs et les provisions techniques ».
- **Annexe à A132-18** : des tables et des décalages d'âge, aucune règle de suivi [D].
- **Table unique 2024** (A132-18-1, arrêté du 18/11/2024) : le dispositif ne prévoit aucun suivi [V, texte].
- **A335-1** est abrogé. Le rapport 2015 de la Commission d'agrément le cite encore (p. 13), à titre historique.

**Conséquence.** Aucun texte n'impose de suivre une table homologuée pour l'usage tarifaire. Son suivi reste utile, et il est requis si elle sert d'hypothèse de best estimate (§ 5).

## 2. Règlement ANC n° 2015-11

Source : recueil ANC, version au 1er janvier 2025, folios 18, 19, 21, 24 et 25. Version postérieure non recherchée.

| Article | Contenu utile | Suivi |
|---|---|---|
| 142-3 | Provisions calculées « d'après les tables en vigueur à l'époque de l'application du tarif ». Faculté d'appliquer « les tables de mortalité appropriées en vigueur à la date de l'inventaire », avec étalement sur huit ans au plus | S [V, texte] |
| 142-4 | Rentes viagères : « tables de mortalité appropriées mentionnées aux articles A.132-18 […] » | S [V, texte] |
| 143-2 et 143-12 | Loi de survie ou de maintien « certifiée par un actuaire indépendant » admise | S [V, texte] |

Le règlement ne dit pas ce que devient une provision calculée sur une table dont la certification a cessé (LS7).

## 3. Règles professionnelles de l'Institut des actuaires

### 3.1 Charte de certification et de suivi (cahier des règles professionnelles, novembre 2004)

Le document porte sur la certification **et** sur le suivi. L'actuaire agréé « s'engage par écrit à respecter les termes des documents contenus dans cette charte ». L'engagement est renouvelé « conjointement avec l'organisme demandeur » à chaque mission (p. 96) [V, texte]. Sa force est donc professionnelle et contractuelle, non réglementaire.

| Point | Contenu | Force, statut |
|---|---|---|
| Périodicité | « Le suivi doit être annuel. » (1.5, p. 99) | RP [V, image] |
| Durée | Mortalité : cinq ans ; maintien : quatre ans, « en cas de suivi annuel » (p. 103) | RP [V, image] |
| Absence de suivi | La validité « cesse deux ans après leur certification » (p. 99) ; la loi « devient caduque au bout de deux ans » (p. 103) | RP [V, image] |
| Qui fixe les statistiques | Le certificateur, qui définit « les statistiques ou tableaux de bord à préparer périodiquement par l'entreprise » (1.4, p. 98) | RP [V, texte] |
| Qui les prépare | L'entreprise ; l'actuaire chargé du suivi les vérifie (1.5, p. 99) | RP [V, image] |
| Contenu du rapport annuel de suivi | Valider les données et leurs sources ; vérifier les hypothèses et modalités du suivi ; s'assurer des principes de prudence ; vérifier les conditions d'application et de validité (p. 99) | RP [V, image] |
| Conclusion | « Il exprime le maintien ou l'abandon de la certification » (p. 99) | RP, réservé à l'actuaire [V, image] |
| Rapport d'activité du certificateur (p. 105) | « Rappel sur les méthodes de suivi préconisées » ; « Avis motivé sur la pertinence ou sur la déviation de la table par rapport à la date de certification, conclusion de maintien ou non » ; « Analyse des provisions mathématiques constituées par rapport à l'évolution des engagements » | RP, réservé à l'actuaire [V, image] |
| Suivi non respecté | Le certificateur met en demeure l'organisme, « faute de quoi la table ou la loi en cause ne serait plus certifiée » (p. 103) | RP [V, image] |
| Statistique, ventilation ou seuil imposés | Aucun | S [V, texte] |

*Précision.* La demande d'« effectifs par classes retenues (CSP, âge, sexe,...) », à détailler « en particulier sur les âges ou sur les classes d'âge » (p. 105), figure dans la rubrique des tables **certifiées**, non dans celle du suivi. Elle n'éclaire le suivi que par analogie.

### 3.2 Rapport 2015 de la Commission d'agrément

- Il reprend la charte presque mot pour mot : rapport de suivi, suivi annuel, durées de deux, quatre et cinq ans (p. 17 et 18) [V, image].
- Il ajoute trois éléments :
  - « L'attention des actuaires agréés a été attirée sur la nécessité d'intégrer des aspects quantitatifs précis dans leurs rapports (**nombre de décès observés, exposition** notamment) » (p. 18) [V, image]. **Ce sont les deux seules grandeurs nommées par la source.**
  - Des questionnaires distincts pour la certification et pour le suivi, avec des réponses standardisées, dans le cadre des relations avec l'ACPR (p. 18) [V, image]. Leur contenu est introuvable [NT].
  - Le certificateur s'interdit « d'exercer simultanément une mission d'établissement et une mission de certification **ou de suivi** de la même table » (p. 17) [V, image]. La charte de 2004 ne visait que la certification (p. 104) [V, texte].
- **Actualité** : je n'ai trouvé ni charte postérieure à 2004, ni rapport postérieur à 2015 [NT]. Que ces règles soient encore en vigueur en 2026 reste **incertain**.

### 3.3 Lignes directrices mortalité (2006)

Texte inséré « en tant que recommandation » dans les règles professionnelles : tout y est **R**.

**Ce qui vise le suivi** (chap. 1, V, p. 7/40) [V, image]
- Les variables explicatives servent à « mettre en place un suivi de la structure du portefeuille qui permettra de vérifier, dans le futur, que la table reste adaptée au risque couvert ».
- Le rôle du certificateur est de contrôler l'assiette d'application et, « une fois la certification établie, de surveiller son adéquation au portefeuille ».
- « Dans son travail de suivi, l'actuaire certificateur devra s'assurer qu'il n'est pas intervenu de changement majeur dans les méthodes de sélection et de segmentation utilisées par l'assureur. »
- Critères « les plus éprouvés » : sexe, tabagisme, risque normal ou aggravé, montant assuré, niveau de sélection médicale. S'y ajoutent la durée depuis l'adhésion, la catégorie socioprofessionnelle, le lieu de résidence et le mode de vente.

**Ce qui vise la certification, et se transpose au suivi par analogie** (chap. 4, III.2.b, p. 39/40) [V, image]
- Ratio O/A en nombres, conseillé « systématiquement […] lors d'une certification ».
- Ratio en montants : « peut aussi être intéressant », « souvent sensiblement plus variable ».
- Ordre : d'abord global, sans distinction par âge ni par sexe ; puis par tranche d'âge, par sexe, par tranche de durée écoulée et selon les autres facteurs disponibles.
- Lecture : O/A < 1, la table surestime le risque ; O/A > 1, elle le sous-estime.
- Critère : global « normalement […] très proche de 1 ». Pour les sous-groupes, la proximité à 1 « dépendra fortement de la taille du portefeuille ». Aucun nombre n'est donné.
- « Sauf erreur de construction manifeste, les résultats de ces tests ne permettront pas de rejeter la table construite » (III, p. 38/40) [V, texte]. La phrase vise les tests faits sur les données de construction (LS6).
- Le test du signe n'est cité que comme un test que le certificateur « peut […] demander » (p. 38/40) [V, texte].

**Données** (chap. 1) [V, texte]
- Déclarations tardives : garder un décalage entre la fin d'observation et la date d'extraction, pour « ne pas sous-estimer le risque de mortalité » (p. 4/40).
- Durée d'observation « en général préférable » en multiple de douze mois ; plusieurs années souhaitables à cause des « fluctuations conjoncturelles » (p. 4/40).
- Un filtre d'extraction peut biaiser les données ; un changement de réassurance peut rendre caduque une table en montants nets (p. 5/40).
- Compter un assuré plusieurs fois conduit à « sous-estimer les intervalles de confiance » (p. 6/40).
- Le rapport de nettoyage donne la proportion de polices éliminées et les raisons (p. 6/40).

## 4. Notice ACPR du 17/12/2015, orientation 87

**Non relue ce jour : accès refusé.** Ce qui suit reprend le rapport de cadrage du 14/10/2026 et E2.18.

| Point | Contenu | Statut |
|---|---|---|
| § 161, a | La fonction actuarielle « mette en évidence l'écart total entre les sinistres prévus et les sinistres effectivement observés » | [D], lu le 14/10/2026 |
| § 161, b | Elle ventile l'écart par sources et en analyse les causes | [D], paraphrase ; mot à mot à relire |
| § 161, c | Elle formule des recommandations | [D], paraphrase d'E2.18 |
| § 162 | Rattaché par E2.23 à la même orientation ; contenu non consigné au dépôt | [I] |
| Périodicité, seuil | Aucun n'est consigné au dépôt | [I] |

- **Source d'origine** : la notice reprend l'orientation 87 de l'EIOPA. Un extrait de recherche de la version consolidée anglaise (EIOPA-BoS-14/166 et 22/217, § 166 et 167) indique ceci : écart total, décomposition selon ses principales sources, analyse des causes ; recommandation de modifier le modèle ou les hypothèses si l'écart ne semble pas temporaire ; prise en compte des données de marché [I : extrait, document non obtenu, le site répond 429].
- L'orientation 87 **ne figure pas** parmi les orientations modifiées en 2022 [V, texte].
- **Notice ACPR du 01/12/2023** : non lue [D]. On ignore si elle modifie celle de 2015.

## 5. Solvabilité II

### 5.1 Directive 2009/138/CE

| Article | Contenu | Force, statut |
|---|---|---|
| **83**, premier alinéa (JO L 335, p. 47) | Processus « en vue d'assurer une comparaison régulière de leurs meilleures estimations et des hypothèses sous-tendant le calcul de ces dernières avec les données tirées de l'expérience » | P [V, image] |
| **83**, second alinéa | En cas d'« écart systématique », l'entreprise « apporte les ajustements qui conviennent aux méthodes actuarielles utilisées et/ou aux hypothèses retenues » | P [V, image] |
| 48, § 1, d) (p. 35) | La fonction actuarielle compare « les meilleures estimations aux observations empiriques » | P [V, texte] |
| 77, § 2, deuxième alinéa (p. 46) | « informations actualisées et crédibles », « hypothèses réalistes » | P [V, image] |
| 84 et 85 (p. 47) | Sur demande de l'autorité, l'entreprise démontre le caractère approprié du niveau de ses provisions et l'adéquation des données statistiques ; l'autorité peut exiger un relèvement | P [V, image] |

### 5.2 Règlement délégué (UE) 2015/35

| Article | Contenu | Force, statut |
|---|---|---|
| **264, § 1** (JO L 12, p. 166) | Validation « en particulier par comparaison avec les données tirées de l'expérience […] **au moins une fois par an et lorsque des signes indiquent** que les données, hypothèses ou méthodes […] ne sont plus appropriés ». Elle porte sur les données (a), les limites (c), le réalisme des hypothèses (e), les méthodes (f) | P [V, image] |
| **264, § 3** | « séparément pour **chaque groupe de risques homogène** » ; meilleure estimation brute et montants de réassurance recouvrables à part | P [V, image] |
| **272, § 4** (p. 170) | La comparaison « inclut une comparaison des valeurs observées avec les estimations entrant dans le calcul de la meilleure estimation, afin que des conclusions puissent être tirées sur le caractère approprié, exact et complet des données et hypothèses » | P [V, image] |
| 272, § 5 et 8 (p. 170) | Degré d'incertitude exposé ; rapport écrit au moins annuel, avec défaillances et recommandations | P [V, image] |
| 265, § 1 et 3 (p. 167) | Documentation de la validation ; répertoire et justification des hypothèses, limites, processus de revue, justification des changements et estimation de leur impact | P [V, texte] |
| 22, § 1 (p. 32) | Hypothèse expliquée et justifiée (a) ; circonstances où elle serait fausse « clairement identifiées » (b) ; fondée sur le portefeuille (c) ; stable « sans changements arbitraires » (d) ; incertitude prise en compte (e) | P [V, texte] |
| 19 et 20 (p. 31-32) | Aucune donnée pertinente exclue sans justification ; périodes cohérentes entre elles ; volume suffisant ; limites documentées | P [V, texte] |

**Versions.** Les art. 48, 83, 84 et 85 de la directive sont identiques entre les consolidations du 17/01/2025 et du 30/01/2027. Il en va de même des art. 19, 22, 264, 265 et 272 du règlement, entre celles du 14/11/2024 et du 30/01/2027. Seul l'art. 20 gagne un alinéa, sur le climat [V, comparaison par script].

**Silence.** Aucun de ces articles ne définit l'« écart systématique », ne fixe de seuil, ni ne nomme de test, de tranche d'âge ou de ratio.

**Transposition française** des art. 48 et 83 : non recherchée.

### 5.3 Orientations EIOPA révisées (2022, version française)

Les autorités et les établissements « sont tenus de mettre tout en œuvre pour respecter les orientations » (§ 55). Force : **R** renforcée [V, texte].

| Orientation | Contenu |
|---|---|
| 24 sexies, § 16 (p. 3/9) | Suivre les modifications d'hypothèses importantes « en réponse à de nouvelles informations », « analyser et expliquer […] les écarts des résultats par rapport aux hypothèses importantes » |
| 24 sexies, § 18 (p. 4/9) | Réexaminer les hypothèses avec une expertise indépendante, interne ou externe |
| 24 sexies, § 19 (p. 4/9) | « détecter la survenance de circonstances dans lesquelles les hypothèses seraient considérées comme fausses » |
| 24 quater, § 9 (p. 3/9) | Transparence de l'incertitude des hypothèses |
| 24 quinquies, § 11 (p. 3/9) | Documenter « l'utilisation prévue et la période de validité » |
| 25, § 21 (p. 4/9) | Juger si négliger les changements futurs attendus est proportionné à la durée des passifs |

## 6. Notes II1291 (référence de place, M80)

- Aucune occurrence du mot « suivi » dans les notes -11, -12, -14 et -15 [V, recherche dans la couche texte]. La note -13 n'a pas été examinée.
- La note II1291-14 v1.4 valide l'**ajustement** d'une table aux données qui l'ont produite, au niveau local puis global. Elle ne parle pas de nouvelles observations.
- Elle fournit des statistiques de place (SMR et son test, signes, runs, Wilcoxon, χ², déviance, intervalles) [D : `docs/recherche/2026-11-05-sources-v1.md`]. Elle ne fixe aucun niveau α [D].
- « Il appartient aux utilisateurs potentiels de la table de décider des poids à affecter aux différents critères de validation » (résumé, p. 1) [V, texte].

**Conséquence.** L'emploi de ces tests pour le suivi est un choix du projet (E2.18), non une exigence. Leur loi sous l'hypothèse nulle est à réexaminer par `actuary` quand les observations n'ont pas servi à construire la table.

## 7. Synthèse par question

| Question | Suivi de certification | Best estimate |
|---|---|---|
| **Périodicité** | Annuelle (RP) | Au moins annuelle, et dès qu'un signe l'indique (P, art. 264, § 1) |
| **Grandeurs** | Celles que fixe le certificateur (RP) ; décès observés et exposition attendus au rapport (RP) ; O/A conseillé à la certification (R) | Valeurs observées contre estimations (P, art. 272, § 4) ; écart total entre sinistres prévus et observés (orientation 87) |
| **Ventilations** | Celles que fixe le certificateur ; usuelles : âge, sexe, durée écoulée, autres facteurs (R) | Groupe de risques homogène (P, art. 264, § 3) ; sources de l'écart (orientation 87) |
| **Seuils** | Aucun (S) ; global « très proche de 1 » (R) | Aucun (S) ; « écart systématique » non défini |
| **Conséquence d'un écart** | Avis motivé, maintien ou abandon de la certification (RP) | Ajustement des méthodes ou des hypothèses (P, art. 83) ; relèvement possible par l'autorité (art. 85) |
| **Absence de suivi** | Validité perdue après deux ans (RP) | Manquement à l'art. 264, § 1 (P) |
| **Documents** | Tableaux de bord (entreprise) ; rapport annuel de suivi (actuaire) | Documentation de la validation (art. 265) ; rapport annuel de la fonction actuarielle (art. 272, § 8) |

## 8. Ce que l'outil ne doit pas conclure

| Conclusion | À qui elle revient | Appui |
|---|---|---|
| Maintien ou abandon de la certification | Actuaire chargé du suivi | Charte, 1.5 ; rapport 2015, p. 17 |
| Validité en cours, échue, ou perdue faute de suivi | Certificateur et entreprise ; l'outil reporte les dates déclarées (E3.8) | Charte, p. 99 et 103 |
| Pertinence ou déviation de la table (« avis motivé ») | Actuaire chargé du suivi | Charte, p. 105 |
| Écart « systématique » ou passager | Entreprise et fonction actuarielle | Art. 83 ; orientation 87 |
| Causes de l'écart, recommandations | Fonction actuarielle | Notice, § 161, b et c [D] |
| Ajustement de l'hypothèse | Entreprise | Art. 83, second alinéa |
| Prudence, suffisance ou niveau des provisions | Actuaire ; entreprise ; autorité de contrôle | Charte, p. 99 et 105 ; art. 84 et 85 |
| Validité des sources de données | Actuaire ; fonction actuarielle | Charte, p. 99 ; art. 264, § 1, a) |
| Changement de sélection ou de segmentation commerciale | Certificateur, sur information de l'assureur | Lignes directrices, p. 7/40 |

**Mots à proscrire dans les sorties** : « table validée », « certification maintenue », « conforme », « suivi satisfaisant », « écart systématique », « table prudente », « seuil réglementaire », « rapport de suivi » (ce titre désigne le document de l'actuaire).

## 9. Exigences à couvrir par la spécification d'`actuary`

La colonne « Origine » distingue ce qu'un texte demande de ce que je déduis.

| N° | Exigence | Origine |
|---|---|---|
| XS1 | Restituer, au niveau global et pour chaque ventilation, les **décès observés**, l'**exposition**, les **décès attendus**, l'écart O − A et le ratio O/A | Rapport 2015, p. 18 (RP) ; Lignes directrices, p. 39 (R) ; orientation 87 [D] |
| XS2 | Donner d'abord le global toutes têtes, puis âge par tranches, sexe, durée écoulée si elle est disponible, segment déclaré | Lignes directrices, p. 39 (R) |
| XS3 | Permettre une comparaison séparée par **groupe de risques homogène** déclaré par l'utilisateur, sans que l'outil juge l'homogénéité | Art. 264, § 3 (P) |
| XS4 | Déclarer les ventilations et statistiques demandées par le certificateur ; signaler celles que l'outil ne sait pas produire | Charte, 1.4 (RP) |
| XS5 | Restituer chaque année **et** le cumul, pour concilier le rythme annuel et les fluctuations d'une seule année | RP pour l'annuel ; R pour plusieurs années ; combinaison déduite |
| XS6 | Situer l'observation dans le temps : période de construction de la table si elle est connue, période de suivi, et années écoulées depuis la date de certification déclarée, sans calcul de validité | Charte, p. 105 (RP) ; E3.8 |
| XS7 | Dire si les nouvelles observations **recouvrent** celles de la construction ; à défaut d'information, l'écrire. Les statuts des tests en dépendent | Déduit ; fond à `actuary` |
| XS8 | Désigner sans ambiguïté la table suivie : identité, statut, empreinte, **avant ou après marge** (LS5) | Art. 83 et 272, § 4 (P) ; Charte, p. 99 (RP) |
| XS9 | Montrer la **structure du portefeuille** : répartition de l'exposition par âge, sexe et segment, et si possible comparaison à celle de la construction | Lignes directrices, p. 7 (R) |
| XS10 | Rappeler que les changements de sélection ou de segmentation ne se voient pas dans les données ; prévoir une déclaration en texte libre | Lignes directrices, p. 7 (R) |
| XS11 | Restituer l'**incertitude** de chaque écart et la faiblesse des effectifs ; statuts selon E2.20 | Art. 272, § 5 (P) ; § 9 des orientations (R) ; Lignes directrices, p. 39 (R) |
| XS12 | N'employer **aucun seuil par défaut présenté comme une norme**. Un niveau ou un seuil d'alerte est déclaré par l'utilisateur, avec sa provenance | Silence de tous les textes lus ; art. 22, § 1, b) |
| XS13 | Ne rendre aucun des jugements du § 8 ; dire à qui ils reviennent | § 8 |
| XS14 | Contrôler et restituer les **données** : date d'extraction, décalage de fin d'observation, durée en multiple de douze mois, exclusions et leurs motifs, unité et doublons | Lignes directrices, p. 4 à 6 (R) ; art. 19 et 20 (P) ; Charte, p. 99 (RP) |
| XS15 | Traiter les âges sans valeur de table et la **zone fermée** : compter l'exposition et les décès qui n'ont pas pu être comparés, ne jamais les omettre en silence | Art. 19, § 1, b) (P) ; déduit |
| XS16 | Admettre une table **par génération** (TGH05, TGF05, table unique 2024) avec une lecture de l'attendu par âge et génération ; pour la table unique, comparer hommes et femmes réunis avant tout détail par sexe | Déduit de la structure des tables ; à confirmer par `actuary` |
| XS17 | Si un ratio en **montants** est prévu : à côté du ratio en nombres, jamais à sa place ; brut ou net de réassurance déclaré | Lignes directrices, p. 5 et 39 (R) ; art. 264, § 3 (P) pour les flux |
| XS18 | Présenter le sens de l'écart sans le qualifier : « la table surestime / sous-estime le nombre de décès ». L'effet financier s'inverse entre décès et rentes | Lignes directrices, p. 39 (R) ; seconde phrase déduite |
| XS19 | Produire un document figé et rejouable : objet, données, table, méthodes, paramètres, limites, résultats. Il alimente les documents exigés et ne les remplace pas | Art. 265 (P) ; Charte, p. 99 et 105 (RP) ; E3.5 |
| XS20 | Prévoir l'emploi pour un suivi de certification, pour un best estimate, ou pour les deux : l'usage déclaré change les mentions, jamais les calculs | § 0, point 1 |
| XS21 | Écrire ce que le document **ne couvre pas** : écart en montants de sinistres, provisions, évolution future, données de marché | Charte, p. 105 ; orientation 87 [D] et [I] |

**Hors portée** : analyse des provisions mathématiques, estimation de l'impact sur le best estimate, calcul des ajustements.

## 10. Points où deux lectures sont possibles

**LS1. « Ventiler l'écart par sources » (orientation 87).**
- (a) Sources = sous-groupes où naît l'écart : âge, sexe, segment.
- (b) Sources = facteurs explicatifs : taux de décès, volume et structure du portefeuille, montants, frais.
- L'outil ne peut servir que (a), et la seule part « taux » de (b). E2.18 écrit « global et ventilé », ce qui laisse croire que tout est couvert.
- *Avis* : fournir (a), écrire que (b) reste à la fonction actuarielle. À confirmer sur le texte de la notice.

**LS2. « Sinistres prévus » : nombre ou montant ?**
- (a) Nombre de décès attendus sous la table.
- (b) Charge de sinistres attendue dans la meilleure estimation.
- *Avis* : l'outil fournit (a), et (b) seulement pour la part que mesure un ratio en montants. Ne pas écrire que l'écart exigé par l'orientation 87 est « calculé ».

**LS3. Perte de validité au bout de deux ans sans suivi.**
- (a) Deux ans après la certification : lettre de la charte (p. 99) et du rapport 2015 (p. 18).
- (b) Deux ans après le dernier suivi : lecture possible de « au bout de deux ans » (charte, p. 103).
- *Avis* : l'outil n'a pas à choisir, il reporte les dates déclarées (E3.8). Le point de départ des cinq ans n'est pas non plus précisé.

**LS4. « Déviation de la table par rapport à la date de certification » (charte, p. 105).**
- (a) Écart actuel entre table et observations.
- (b) Évolution de cet écart depuis la certification.
- *Avis* : la série annuelle (XS5, XS6) sert les deux.

**LS5. Quelle table suivre quand une marge a été appliquée ?**
- (a) La table avant marge, qui décrit la mortalité : O/A y est attendu proche de 1.
- (b) La table après marge, qui est celle employée ou certifiée : 1 n'y est plus la valeur attendue.
- *Avis* : art. 83 et charte visent l'hypothèse ou l'élément réellement employé, ce qui conduit à (b). Restituer (a) à côté quand elle est connue.

**LS6. Portée de « ne permettront pas de rejeter la table construite » (Lignes directrices, p. 38/40).**
- (a) Vaut pour tout test, suivi compris.
- (b) Vaut pour les seuls tests faits sur les données de construction.
- *Avis* : (b), d'après le contexte (compromis entre régularité et fidélité). Dans les deux cas, l'outil ne rejette pas.

**LS7. Table dont la certification a cessé (ANC, art. 142-3).**
- (a) Elle reste « en vigueur à l'époque de l'application du tarif » pour les contrats déjà tarifés.
- (b) Elle n'est plus une table admise et la provision doit changer de base.
- *Avis* : aucun texte lu ne tranche. Hors de l'outil, à ne pas mentionner comme conséquence automatique.

**LS8. Indépendance et outil commun.** Le rapport 2015 interdit au certificateur d'établir et de suivre la même table.
- (a) L'interdiction vise les personnes, non le logiciel.
- (b) Employer le même outil pour construire et pour suivre appelle au moins une transparence.
- *Avis* : (a). Le document figé dit quel programme et quelle version ont servi, et n'est signé par personne.

## 11. Sources

| Source | Lecture du 30/12/2026 |
|---|---|
| A132-18, A132-19 : `docs/sources/jo_2015-12-29_n301_texte35.pdf`, p. 5 | couche texte ; image lue le 24/12/2026 |
| A223-8, A932-3-11 ; arrêté du 18/11/2024 | pièces versées, texte |
| Recueil ANC 2025 (lien au rapport de cadrage) | SHA-256 `0d7fb3c86e6293e57c4141bf859f926056ba6617bed4794830c83839e9319766`, identique à la valeur consignée |
| Lignes directrices 2006 | `70ba7463…6835`, identique ; p. 7 et 39 sur l'image |
| Rapport de la Commission d'agrément 2015 | `8e663a99…c395`, identique ; p. 17 et 18 sur l'image |
| **Cahier des règles professionnelles, version 1, novembre 2004**, 109 p., 591 004 octets, `https://www.institutdesactuaires.com/docs/1122740094ReglesProfv1.pdf` | **nouvelle empreinte** `f04562d060ecf24fd8dde4ac2a5dbd925311cc21bcb4ebc045d0d5afb83dd7ba` ; section 3, p. 95 à 106 ; p. 99, 103 et 105 sur l'image |
| Directive 2009/138/CE, JO L 335 (Cellar) | `ad4ab4de…0d1a`, identique ; p. 46 et 47 sur l'image. **Les p. 35, 36 et 47 ne sont pas versées** |
| Règlement délégué 2015/35, JO L 12 (Cellar) | `bdd6c697…7aac`, identique ; p. 166 et 170 sur l'image. **Les p. 31, 166, 167, 169 et 170 ne sont pas versées** |
| Consolidations du règlement, 14/11/2024 et 30/01/2027 | `111bbd6d…c5bb` et `09ed8907…5241`, identiques |
| Consolidations de la directive, 17/01/2025 et 30/01/2027 | `cbacf9e2ae0c6148b1ddd2e12253dbc4a2d9b44478ccfd3c1ef29b9579bb9a1b` et `cb349b28a1a93cadf9c88764f4d17525a1d6a671aab10fe7bb27674144cae020` |
| Orientations EIOPA révisées, version française | `d898bcba…36f0`, identique |
| Notes II1291-11, -14 et -15 (page de l'ISFA) ; -12 versée | empreintes de -11, -14 et -15 identiques ; couche texte |

**Non lus** : notice ACPR du 17/12/2015 (accès refusé ce jour) ; notice ACPR du 01/12/2023 ; orientations EIOPA consolidées et orientations sur la gouvernance (le site répond 429) ; guides 2024 de l'Institut des actuaires (hôtes refusés par le réseau de la session) ; questionnaires de la Commission d'agrément [NT] ; transposition française des art. 48 et 83.

