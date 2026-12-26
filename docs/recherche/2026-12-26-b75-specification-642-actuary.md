# Spécification de #642 : identifiants à caractère de commande ou à espace de bord (B75, étape 0′, première partie)

> *Rédigé par l'agent actuary-approfondi (IA)*, étape (0′) de B75, 26/12/2026 (`docs/feuille-de-route.md`, § 1.78 ; M1234), versé par la session, sans son bloc « Retour ». Les prototypes cités (`proto`, `proto2`, `proto3`) et les scripts sont restés au bloc-notes de la session, non versés. La question Q1 (§ 9) est soumise au mainteneur ; sans réponse, M1234 s'applique à la lettre.

**Verdict.** La règle M1234 (D2 (a)) est **confirmée**, sans écart. Un seul point la dépasse et revient au mainteneur (Q1, § 9) : l'identifiant fait uniquement d'espaces insécables.

**Mesures.** Code lu et exécuté : `git archive 36799c2`, R 4.3.3, `LC_ALL=C.UTF-8`, hors plateforme de référence. Aucun fichier du dépôt n'a été modifié. Tout est sous `/tmp/claude-0/s/949036046597/scratchpad/actuary_642/` :
- `proto` : premier prototype, passé aux batteries.
- `proto2` : prototype final (textes du § 4, crible du § 5).
- `proto3` : variante de Q1.

**Marques.** [V] vérifié (mesuré ou lu dans le code), [R] rapporté, [H] hypothèse.

## 1. Rôles visés et effet sur les taux

**Les deux rôles**, `id_tete` et `id_contrat`, chacun jugé dans sa seule colonne. Jeux : `L3`, `L0` et `ST` de `tests/unitaires/test_valeurs_vides.R`. Notation : événements, jours. Tout est [V].

| Défaut | Aujourd'hui | Base saine |
|---|---|---|
| Lignes, `id_tete` : T1 décédé, second contrat écrit « T1 » suivi d'un espace | admis : 1, 2 617 | refus `tete_observee_apres_deces` |
| Idem, ligne du décès exclue par `segment_manquant` | admis : 0, 2 192 (décès perdu) | même refus |
| Lignes, `id_contrat` seul déclaré : contrat en double, « A » et « A » + espace | 2, 1 946 (`contrat_duplique` contourné) | 1, 1 521 |
| Idem, deux identifiants, transition rachat | 2, 1 946 | 1, 1 521 |
| Idem, deux identifiants, décès, sans montant | 1, 1 521 (sans effet : fusion par tête) | 1, 1 521 |
| Idem, avec `montant` = 100 | événements pondérés 200, jours pondérés 194 600 | 100 et 152 100 |
| Stocks, `id_tete` du second contrat + espace | 1, 2 617 | refus `tete_observee_apres_deces` |
| Stocks, `id_contrat` de l'événement + espace, sans exclusion | refus `sortie_non_renseignee`, qui ne nomme pas la vraie cause | 1, 1 521 |
| Idem, ce motif exclu | 1, 1 126 | 1, 1 521 |
| Stocks, rachat, un contrat inventorié sous deux écritures | 0, 2 192 (`inventaire_duplique` contourné) | 0, 1 096 |

**Recettes.** La règle vaut pour les lignes et les stocks, inventaires et événements confondus puisqu'ils sont dans une seule colonne. Les agrégats sont sans objet : ils n'admettent aucun identifiant [V].

## 2. Définitions

**Identifiant jugé** : valeur distincte de la colonne, de type texte, ni `NA` ni vide au sens de #569 (`lire_sans_vide()`).

| État du rôle | Traitement |
|---|---|
| texte | jugé |
| entier, double entier | sans objet : ne porte ni espace ni caractère de commande |
| facteur | déjà refusé (`type_incompatible`) [V] ; aucun code à ajouter |

**Caractère de commande** : l'ensemble déjà défini par `neutraliser_citation()` et lu par `citation_a_neutraliser()`. Il comprend C0, DEL, C1, U+2028 et U+2029, soit 67 points de code, C1 compris comme pour #576. **Ne pas écrire de seconde liste.** Les 66 points testables (U+0000 est impossible en R) sont refusés ; aucun autre point de U+0020 à U+3000 ne l'est [V].

**Espace de bord** : espace en début ou en fin de chaîne, de catégorie Unicode **Zs**, soit 17 points de code : U+0020, U+00A0, U+1680, U+2000 à U+200A, U+202F, U+205F, U+3000 (liste [V], base Unicode 15.0 de perl).
- *Pourquoi au-delà de U+0020* : « T1 » suivi de U+00A0 produit exactement le même défaut (1, 2 617) [V].
- *Cohérence avec #576* : l'ensemble refusé y couvre déjà Zl et Zp ; Zs complète les séparateurs Unicode.
- *Cohérence avec #569* : cette issue définit une valeur **vide**, en U+0020 seulement. Ici on **compare** deux valeurs renseignées. Les deux règles ne se contredisent pas (voir Q1).

**Ambigus** : deux identifiants distincts du même rôle, égaux une fois leurs espaces de bord ôtés. Cette clé ne sert qu'à la comparaison ; elle n'est ni conservée ni rendue.

**Encodages.**
- La comparaison se fait après conversion UTF-8 (`etat_chaines()`).
- « é » latin-1 et « é » UTF-8 sont déjà un même identifiant ; « é » latin-1 suivi d'un espace et « é » UTF-8 sont ambigus. L'octet latin-1 0xA0 est lu U+00A0 ; l'octet 0x85, « … », est admis [V].
- Une chaîne non convertible n'est pas jugée. Elle garde son refus du module `rapport` ; les autres valeurs de la colonne sont jugées [V].
- Sous la locale C, mêmes issues, sauf deux paires de chaînes non ASCII sans marque, qui gardent `chaine_codage_indetermine` [V].

## 3. Portée et place

**Deux refus de la base entière, non excluables**, comme `segment_caractere_de_controle` et `date_hors_domaine`.
- C'est la correspondance entre lignes et personnes qui est douteuse ; elle ne se rattache à aucune ligne fautive : rien ne dit quelle écriture est la bonne.
- Un motif de ligne excluable rouvrirait #630. Exclure la ligne au décès, c'est garder la personne vivante sous l'autre écriture.
- Un code de motif nouveau changerait la table `diagnostics/motifs` des 33 références (raison déjà retenue par l'ADR 0016, annotation du 25/12/2026, options écartées).

**Lignes jugées** : toutes les lignes reçues. Une ambiguïté dont une ligne porte un autre motif, exclu ou non, est donc refusée. `tete_observee_apres_deces` n'est pas modifié : le refus le précède.

**Ordre dans `controler_roles()`** :
1. `date_hors_domaine` ;
2. `segment_caractere_de_controle` (inchangé) ;
3. `identifiant_caractere_de_controle`, les deux rôles ;
4. `identifiants_ambigus`, les deux rôles ;
5. `deduire_recette()`.

Chaque refus nomme les deux rôles s'ils sont tous deux en cause, `id_contrat` d'abord (ordre du catalogue). `construire_table()` et `rejouer_fiche()` sont couverts ensemble. Au rejeu, le refus précède l'empreinte des données [V].

**Avertissement `identifiant_espace_de_bord`**, étape `donnees`.
- Émis dans `preparer_donnees()`, juste après `unite_contrat`.
- Un par rôle concerné, sur les lignes **reçues** ; `nombre` = identifiants distincts concernés.
- Son contenu est exact : sans ambiguïté, rogner ne changerait pas la répartition des lignes entre unités. Identifiants de R14, R25 et R30 en texte, puis complétés à 20 caractères : table et table d'exposition identiques (`identical()`) [V].
- Il ne cite que des numéros de ligne, jamais un identifiant : les avertissements entrent dans la fiche et le rapport figé, destinés à des tiers.

## 4. Textes et `details`

**`identifiant_caractere_de_controle`** (module `donnees`)

> Caractère invisible (tabulation, saut de ligne ou autre caractère de commande) dans des identifiants : rôle « id_tete », colonne « tete » : 1 identifiant(s), sur 1 ligne(s), premières lignes 2 : « T1<U+0009> » (chaque caractère invisible est écrit ici <U+XXXX>). Une même tête ou un même contrat pourrait être compté deux fois. La base est refusée et aucune règle d'exclusion ne s'applique : corriger la colonne à la source, ou la lecture du fichier (séparateur, guillemets, fins de ligne).

**`identifiants_ambigus`** (module `donnees`)

> Identifiants qui ne diffèrent que par des espaces de bord : rôle « id_tete », colonne « tete » : 1 identifiant(s) écrit(s) de plusieurs façons, sur 2 ligne(s), premières lignes 1, 2 : « T1 » et « T1<U+0020> » (chaque espace de bord est noté ici <U+XXXX>). Le moteur compare les identifiants tels quels et ne les rogne jamais : ces écritures y seraient des têtes ou des contrats distincts, alors qu'elles désignent sans doute la même personne ou le même contrat, compté alors plusieurs fois, et un décès pourrait passer inaperçu. La base est refusée et aucune règle d'exclusion ne s'applique : écrire chaque identifiant d'une seule façon à la source, ou corriger la lecture du fichier (champs à largeur fixe).

**`identifiant_espace_de_bord`** (avertissement)

> Relevé : rôle « id_tete », 1 identifiant(s) commence(nt) ou finit(ssent) par un espace, sur 1 ligne(s), premières lignes 2. Aucun n'est rogné. Aucun autre identifiant de la colonne n'en diffère par ces seuls espaces : la répartition des lignes entre têtes ou contrats est la même avec ou sans eux. Si la base réunit plusieurs fichiers, vérifier que tous écrivent les identifiants de la même façon.

**Forme commune.**
- Deux rôles en cause : le bloc « rôle … » est répété, joint par « ; ».
- Au plus `NB_LIGNES_CITEES` lignes, et autant d'identifiants (ou de groupes d'écritures, joints par « ; ») ; au-delà, « et suivantes » pour les lignes, « et suivants » pour les identifiants.
- Seuls les espaces de **bord** sont rendus visibles ; la chaîne obtenue passe ensuite par `citer()`.
- `details` des deux refus : `role`, `colonne`, `identifiants` (liste nommée par rôle, valeurs exactes, écritures d'un même groupe voisines) et `lignes` (liste nommée par rôle, toutes les lignes).
- Un numéro inséré par `%s` doit suivre une forme admise par `tests/controles/messages_refus.R`. L'assistant `cites()` du prototype est refusé par ce contrôle [V] ; former la liste en ligne, comme dans `controler_caracteres_segment()`.

## 5. Méthode et coût

Prototype : `proto2/R/donnees.R`, fonctions `ecritures_identifiant()` et `controler_identifiants()`.
1. Travailler sur les valeurs **distinctes**, après `lire_sans_vide()`.
2. Traiter l'ASCII imprimable à part (`grepl("[^ -~]", useBytes = TRUE)`). Ces valeurs ne vont **jamais** à `citation_a_neutraliser()`, qui travaille élément par élément.
3. Pour les autres : `etat_chaines()` en boucle, puis un crible par octets (`[\001-\037\177\302\342]`). C'est un sur-ensemble : `citation_a_neutraliser()` reste seule juge.
4. Ôter les espaces de bord des seules valeurs qui en portent, puis `duplicated()` dans les deux sens.
5. Retrouver les lignes par rangs (`match(v, u) %in% k`), jamais par `v %in% fautives` : erreur R sur une chaîne « bytes » (déjà documenté pour #576).

Durées [V], sur un poste à un cœur chargé par une batterie. Deux colonnes, 10⁶ têtes ; la lecture des valeurs vides est comprise. Le contrôle est fait deux fois par construction (refus, puis avertissement).

| Identifiants | 10⁶ lignes, un passage | 3·10⁶ lignes, un passage |
|---|---|---|
| ASCII | 1,1 à 1,8 s | 4,7 à 5,3 s |
| tous complétés à largeur fixe | 3,7 à 4,0 s | 11,2 à 12,8 s |
| tous non ASCII | 4,0 à 4,2 s | 9,1 à 12,7 s |
| entiers | 0 s | 0 s |

- Sans le crible du point 3, le cas non ASCII coûte 24 à 27 s par passage à 10⁶ lignes : il est nécessaire.
- Construction entière de 10⁶ lignes (ASCII, données et exposition seules) : 15,5 s, dont 2,4 s pour les deux passages. **Acceptable** ; aucune optimisation de plus.

## 6. Hors périmètre

Casse (« t1 »), zéros de tête (« 01 » et « 1 »), espaces internes (« T 1 »), accents décomposés, caractères de format (U+200B, U+FEFF).
- Les trois premières différences peuvent distinguer deux personnes réelles. Les refuser serait deviner, les signaler produirait des alertes sans suite sur des bases saines.
- Les deux dernières restent des défauts possibles. R en base n'offre pas de normalisation Unicode [H] ; U+200B et U+FEFF sont déjà admis sous #569 et #576.
- Conséquence à documenter comme limite : un même assuré écrit de ces façons compte encore pour deux têtes (1, 2 617) [V].

## 7. Tests

### 7.1 Cas

« Avant » et « Attendu » sont [V], le second sur `proto2`. Les jeux sont ceux de `test_valeurs_vides.R` ; « _ » note un espace. CMD = `identifiant_caractere_de_controle`, AMB = `identifiants_ambigus`.

| Cas | Entrée | Avant | Attendu (lignes) |
|---|---|---|---|
| K1 | L3, tête 2 `T1\t` | 1, 2 617 | CMD id_tete (2) |
| K2 | L0, contrat 3 `C\n` | 0, 3 288 | CMD id_contrat (3) |
| K3 | K1, `id_tete_manquant` et `tete_observee_apres_deces` exclus | 1, 2 617 | CMD (2) |
| K4 | L0, contrat 3 `C\r` et tête 1 à U+2028 | 0, 3 288 | CMD, deux rôles (3 ; 1) |
| K5, K6, K7 | L3, tête 2 `T1_` ; `_T1` ; `T1`+U+00A0 | 1, 2 617 | AMB id_tete (1, 2) |
| K8 | K5, exclusions de K3 | 1, 2 617 | AMB (1, 2) |
| K9 | K5, ligne 1 sans segment, `segment_manquant` exclu | 0, 2 192 | AMB (1, 2) |
| K10 | contrat en double, `A` et `A_` | 1, 1 521 | AMB id_contrat (1, 2) |
| K11 | L0, têtes `T1_`, `T2_`, `T33` | 0, 3 288 | admis, avertissement 2 |
| K12 | L0, têtes `T1`, `T 1`, `t1` | 0, 3 288 | inchangé, sans avertissement |
| K13 | L0, têtes `""`, `_`, `T3`, `id_tete_manquant` exclu | 0, 1 096 | inchangé, sans avertissement |
| K14, K32 | L3, `é_` ou `é`+0xA0 en latin-1, face à `é` UTF-8 | 1, 2 617 | AMB (1, 2) |
| K15 | L0, tête 1 = octet latin-1 0x85 | 0, 3 288 | inchangé |
| K16 | L3, « bytes » et `a_` | `chaine_codage_bytes` | inchangé |
| K17 | L3, « bytes » et `a\t` | `chaine_codage_bytes` | CMD (2) |
| K18 | L3, tête 2 `T1_` et contrat 3 `C\t` | 1, 2 617 | CMD id_contrat (3) |
| K19 | L3, tête 2 `T1\t` et segment 1 `a\t` | refus segment | inchangé |
| K20 | ST, tête des lignes 4 à 7 `T1_` | 1, 2 617 | AMB (1 à 7) |
| K21 | ST sans B, contrat 3 `A_`, `sortie_non_renseignee` exclu | 1, 1 126 | AMB id_contrat (1, 2, 3) |
| K22 | ST sans B, `id_tete` seul, tête 3 `T1_` | refus `sortie_non_renseignee` | AMB id_tete (1, 2, 3) |
| K23 | L0, têtes 1 et 2 `T1_`, `T2_` ; ligne 1 sans segment, exclue | 0, 2 192 | admis, avertissement 2 (lignes reçues) |
| K24 | L0, tête 1 à U+200B | 0, 3 288 | inchangé |
| K25 | L0, têtes entières | 0, 3 288 | inchangé |
| K26 | L0, tête 1 `T1_`, contrats 1 et 2 `_A`, `_B` | 0, 3 288 | admis, avertissements 2 (contrat) puis 1 (tête) |
| K27 | L0, tête 1 `_T1_` | conservée telle quelle | idem, `lignes_conservees` et `observations$unite` intactes |
| K28 | `rejouer_fiche()`, fiche de L0, tête 2 `T1_` puis `T1\t` | empreinte discordante | AMB (1, 2), puis CMD (2) |
| K29 | L0, têtes `T 1_` et `T1` | 0, 3 288 | admis, avertissement 1 |
| K30 | L3, « bytes », `é_`, `é` | `chaine_codage_bytes` | AMB (2, 3) |
| K31 | L0, `z\xff_` et `z\xff` | `chaine_non_utf8` | inchangé, **aucun `warning()` de R** |
| K33 | L0, « bytes » et `é_` | `chaine_codage_bytes` | inchangé |

À ajouter :
- facteur : `type_incompatible` ;
- agrégats : inchangés ;
- rejeu d'une base à avertissement : admis [V] ;
- messages entiers du § 4 ;
- plus de dix groupes : dix cités, tous dans `details` [V, 12 groupes] ;
- trois écritures d'un même identifiant [V] ;
- les 66 points de code refusés et les 17 espaces reconnus, contre deux listes écrites à la main.

### 7.2 Condition → test qui échoue si on la retire

Mesuré par mutation du prototype [V] ; dernière ligne : lecture des cas, non mutée.

| Condition retirée | Tests qui échouent |
|---|---|
| `id_tete` jugé | K1, K3 à K9, K14, K17, K20, K22, K28, K30, K32 |
| `id_contrat` jugé | K2, K4, K10, K18, K21 |
| espace de fin | K5, K8, K9, K10, K20, K21, K22, K28 |
| espace de début | **K6 seul** |
| Zs au-delà de U+0020 | **K7, K32** |
| bords seulement, non l'intérieur | **K29 seul** |
| valeurs vides écartées | **K13 seul** |
| non convertibles écartées des clés | **K31 seul** |
| toutes les écritures d'un groupe en cause | K5 à K10, K14, K20 à K22, K28, K30, K32 |
| refus des caractères de commande | K1 à K4, K17, K18, K28 |
| refus des ambigus | K5 à K10, K14, K20 à K22, K28, K30, K32 |
| avertissement sur les lignes reçues | **K23 seul** |
| avertissement pour `id_contrat` aussi | **K26 seul** |
| `nombre` en identifiants, émis seulement s'il y en a | K11 à K13, K15, K23 à K29 |
| ordre : segment, commande, ambigus | K18, K19 (non muté) |

Deux mutations ne changent aucune issue :
- retirer la conversion explicite latin-1 : R traduit de lui-même ;
- ignorer `etat_chaines()` : seul un `warning()` de R apparaît, d'où la condition ajoutée à K31.

## 8. Effets, documentation, ADR

- **R1 à R33** : aucun effet. Tous les identifiants des entrées de référence sont des entiers [V]. Batterie de reproductibilité sur `proto` : 1 085 tests, 0 échec [V].
- **Tests existants** : 8 432 tests, 5 échecs sur `proto` [V], aucun sur un résultat.
  - Trois de concordance : fonctions et constante absentes du catalogue de la documentation. À couvrir par des lignes `catalogue` de `tests/concordance_attente.csv`, en attendant `docwriter`.
  - Deux de `messages_refus.R` : forme des numéros insérés (§ 4).
- **Surface documentaire** (`doc_outil_tables.tex`, lignes à `36799c2`) :
  - liste des refus de `controler_roles()` (vers 10533) et sous-section à créer après « Caractère de commande dans une modalité de segment » ;
  - limites devenues fausses : « un identifiant à tabulation reste admis » (vers 10660) et la fin du paragraphe « Valeur vide » (vers 11033 à 11041) ;
  - liste des avertissements de l'étape `donnees`, description des tests, catalogue `fonctions-donnees`, ligne E2.7 de la matrice (vers 47545).
- **ADR** : annotation de l'**ADR 0016**, point 2.2, refus (6) : deux refus de contenu de plus, non excluables, et l'avertissement. L'ADR 0007 n'appelle pas d'annotation. `VERSION_FICHE` inchangée.
- **`CONTEXT.md`** : terme « identifiants ambigus » à proposer. `docs/exigences.md` : aucun changement nécessaire.

## 9. Question pour le mainteneur

**Q1. Un identifiant composé uniquement d'espaces insécables (la case paraît vide) doit-il être traité comme absent ?**

Aujourd'hui, seul l'espace ordinaire compte comme « vide » (M1223). Si deux personnes ont pour identifiant un espace insécable, l'outil les prend pour une seule : 2 192 jours au lieu de 3 288, si leur date de naissance est la même [V]. M1234, lue à la lettre, ne donne ici qu'un avertissement.

- **(a) Oui, pour les identifiants seulement (recommandé).** La ligne est refusée comme « identifiant manquant » (`id_tete_manquant` ou `id_contrat_manquant`), sauf exclusion déclarée. Aucun code nouveau ; quelques lignes dans `lire_sans_vide()`. Mesuré sur `proto3` : refus des lignes 1 et 2. Le segment garde sa règle.
- (b) Non : un simple avertissement ; les personnes restent confondues.

Aucune des deux ne change R1 à R33. **Le codage peut commencer sans la réponse**, sous (b), qui est M1234 à la lettre ; (a) s'ajoute séparément.
