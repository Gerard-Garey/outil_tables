# Avis de notation, issue #214 (étape (0′) de B77)

> *Rédigé par l'agent actuary-approfondi (IA), le 30 décembre 2026, étape (0′) de B77.* **Décision du mainteneur du 30/12/2026** : lettres (a), $B$, $t_B$ et $B_{GM}$ ; issue #655 créée pour les lettres $D$ et $A$.

**Recommandation**

| Notion | Aujourd'hui | Proposé | Emplois |
|---|---|---|---|
| Nombre de réplications | $B$ | **$B$, inchangé** | 73 |
| Borne de la période (fin effective + 1 jour) | $B$ | **$t_B$** | 63 |
| Paramètre de Gompertz-Makeham | $B$ | **$B_{GM}$** | 36 |

Seules les réplications gardent un B nu. Les deux autres notations gardent le B en indice ou indicé, ce qui les relie aux textes du moteur, que cette branche ne modifie pas.

Mesures faites sur `/home/user/outil_tables/docs/latex/doc_outil_tables.tex` à `4fdd41d`. Ce fichier est inchangé à `dfbb2fa`, où seule la feuille de route diffère. Aucune écriture dans le dépôt ni sur GitHub.

## 1. Choix par notion

### Nombre de réplications : garder $B$
- **Rapport figé** : il écrit `(1 + K) / (B + 1)` et `B = etapes/validation/parametres/replications`, dans deux mentions (`validation_monte_carlo` et `validation_monte_carlo_positionnee`).
- **Autres textes rendus** : les statuts des modules `validation` et `fermeture` l'emploient aussi. Changer la lettre dans la documentation la séparerait des supports de certification.
- **Convention** : `CONVENTIONS.md` § 5 la fixe déjà ainsi.
- **Littérature** : $B$ comme $R$ se rencontrent pour les réplications (*résumés de recherche web, sources non ouvertes*).
- **Repli** : aucun bon. $R$ désigne déjà, dans plusieurs sections, le nombre de jeux simulés d'une étude ($R = 2\,000$, $R = 40\,000$). $N$ désigne des effectifs.

### Borne de la période : $t_B$
- **Libre** : aucune occurrence de `t_B` (grep).
- **Cohérente avec les dates du document** : $t_1, \dots, t_M$, $t_f$ et $t_d$ y sont déjà des instants. On lit directement $t_M = t_B - 1$ et $[D, t_B)$. L'indice rappelle le mot « borne », nom du champ `borne` du moteur.
- **Repli 1, $J$** : absente des sections de la borne. Elle désigne ailleurs l'information observée (96 expressions).
- **Repli 2** : le mot, $\text{borne}$, plus lourd dans les formules.
- **Écartées** :
  - $F$ vaut déjà $B - 1$ (l. 13410), d'où un risque d'erreur d'un jour ;
  - $t_{\text{fin}}$ présente le même risque ;
  - $\tau$ est la tolérance relative, et une durée au paragraphe même où figure la borne (l. 12214 à 12239) ;
  - $C$ désigne les cellules et une couverture ;
  - $T$ est très chargée ;
  - $\Omega$ est trop proche de $\omega$, l'âge de fermeture.

### Gompertz-Makeham : $B_{GM}$
- **Source de place** : les Lignes directrices mortalité (2006), chap. 3, II.1 et II.2, p. 23/40, écrivent $\mu_x = BC^x$ et $\mu_x = A + BC^x$ (*vérifié sur l'image de la page*). S'éloigner de B éloignerait donc de la source.
- **Code** : la fonction a un argument `B`, et la table porte un élément `parametres$B`.
- **Précédent** : le document écrit déjà $c_{GM}$ (l. 47378).
- **Suite** : l'estimateur s'écrira $\hat B_{GM}$ dans `claude/lissage-suite`.
- **Repli 1, $\kappa$** : 3 emplois, aucun dans les sections de Gompertz-Makeham. Elle ne rappelle ni la source ni le code, et ressemble à $k$.
- **Repli 2** : aucun satisfaisant.
  - $b$ est le paramètre de la loi logistique dans la même section, et les Lignes directrices lui donnent un autre sens p. 23 ;
  - $\beta$ sert au positionnement et aux l. 27431 à 27433.

## 2. Relevé

### Méthode
- **Extraction** : un script lit le fichier caractère par caractère. Il gère les commentaires, les `\verb`, les échappements, `$…$`, `\[…\]` et les environnements. Il trouve 12 131 expressions mathématiques, sans délimiteur laissé ouvert.
- **Résultat** : 347 expressions contiennent un B, dont 317 hors $\mathcal{B}$. Le plan en compte 306, par un autre script non versé ; je n'explique pas l'écart de 11.
- **Classement** : par section, puis lecture du contexte de tous les cas ambigus repérés, pas des 347 un à un.
- **Texte hors mathématiques** : 204 occurrences de B isolé, parcourues. Je n'y ai vu que des noms (voie B, lecture B, niveau B, partie B, famille B, loi B, transcription B…) et des initiales. Rien à changer.
- **Ce que la méthode peut manquer** : une expression mal classée dans une section qui mêle deux sens, un B dans un commentaire LaTeX, un symbole écrit en toutes lettres dans le texte.

### Borne de la période, 63 → $t_B$

| Section | Lignes |
|---|---|
| `sec:non-regression` | 5543 |
| `sec:fonctions-construire-table` | 10505 |
| `sec:conventions-temps` (**définition**) | 10612 (×2) |
| `sec:controles-donnees` | 11219, 11357, 11439, 11443, 11563, 11775, 11781, 11983, 12237, 12239, 12267, 12335 |
| `sec:unite-observation` | 12942, 12953, 12957, 12968, 13410 |
| `sec:verifications-donnees`, `sec:fonctions-donnees` | 16699 ; 17027, 17029, 17048 |
| `sec:troncature-censure` | 17465, 17466, 17470, 17471, 17481, 17512, 17713 |
| `sec:stocks-fenetres` | 17960, 17961, 17963, 17964, 17967, 17969, 18300, 18321 |
| `sec:exposition-ponderee`, `sec:fonctions-exposition` | 18417, 18419 ; 18874 |
| `sec:constats-brut` | 20582 |
| `sec:portefeuille-simule` | 47721, 47735, 47777 à 47779, 47842, 47843, 47848 (×2), 47849, 47850, 47852, 47906, 47937, 47939, 47999, 48000 |
| `sec:constats-simulation`, `sec:verifications-simulation` | 49356 ; 49940 |

### Gompertz-Makeham, 36 → $B_{GM}$, sauf l. 27427-27428

| Section | Lignes |
|---|---|
| `sec:non-regression` | 2538 |
| `sec:table-reference` | 14798, 14864 |
| `sec:constats-brut` | 20565 |
| `sec:lissage-quadratique` (loi PERKS, qui tend vers Gompertz-Makeham quand $\psi \to \infty$) | 21478, 21479 |
| `sec:fermeture-coale-kisker` (**autre grandeur**, ci-dessous) | 27427, 27428 |
| `sec:incertitude`, `sec:fermeture-verifications` | 30989 ; 33099 |
| `sec:homogeneite` | 37945, 38057 |
| `sec:loi-vraie` (**définition**, l. 47295) | 47295 (×2), 47298, 47302, 47306, 47310 (×2), 47311, 47312 (×2), 47316 (×2), 47334, 47378 |
| `sec:verifications-simulation`, `sec:fonctions-simulation` | 49720 à 49723, 49729 ; 50058 (×5) |

**Quatrième sens caché, l. 27427-27428** : « $m_x = B c^x$ […] $B$ incluant le facteur $(c-1)/\ln c$ ». Ce B n'est pas le paramètre de la loi. Un remplacement mécanique par $B_{GM}$ rendrait la phrase fausse. Il faut une autre lettre, $m_0$ (absente du document) :
- pour une loi de Gompertz, $m_0 = B_{GM}(c-1)/\ln c$ ;
- c'est exact, puisque $\int_x^{x+1} B c^s\,ds = B c^x (c-1)/\ln c$ (Lignes directrices, p. 23/40).

### Réplications, 73, inchangées

| Section | Lignes |
|---|---|
| `sec:non-regression` | 2735 |
| `sec:positionnement-verifications` | 24954, 24955, 24992 |
| `sec:incertitude` | 18 expressions, l. 30546 à 31342 |
| `sec:marge-quantile`, `sec:fonctions-fermeture` | 32254, 32255, 32266 ; 33646, 33647 |
| `sec:validation-etape` | 33851, 33891, 33954 (×2), 34382 |
| `sec:validation-statistiques` | 35565 à 35630 (9) |
| `sec:homogeneite` | 36142, 36357, 36358, 37539, 37627, 37920, 37948, 38063, 38112, 38193, 38279, 38332, 38341, 38354, 38355 (×2), 38356 |
| `sec:importance-exclusions` | 39846, 39850 (×2), 39864 |
| `sec:validation-verifications`, `sec:fonctions-validation` | 41233, 41238 (×2) ; 41397 à 41445 (8) |

### Sens locaux, 175

| Sens | Lignes | Nombre | Défini sur place ? |
|---|---|---|---|
| Module quelconque du graphe | 519, 520 | 3 | oui |
| Exposant de l'estimateur binomial, $\hat q^{B}$ | 19195, 19263 ; 19447 | 3 | oui en `sec:brut-binomial` ; l. 19447 est dans une autre section, sous le titre « Identité exacte avec le binomial » : **à rappeler** |
| Loi bêta, $B_{a,b}$ | 19242, 19243 | 2 | oui |
| Matrice de la base binomiale | 22156 | 3 | oui |
| Majorant du reste | 28504 à 28595 | 5 | oui |
| **Biais de forme** | 33179 à 33467 | 11 | $B_x$ oui (l. 33179) ; **$B$ sans indice, non** : l. 33188, 33199, 33209, 33407, 33409, 33410, 33466, 33467 |
| Variable de loi bêta | 35838, 35839 | 3 | oui |
| Table de comparaison | 39881 à 40530 (8) ; 40569 à 40936 (77) | 85 | oui (l. 39881 et 40569) |
| Base de numération | 42537 à 42622 | 28 | oui |
| Variables de Bernoulli, $B_\ell$ | 49583, 49584 | 2 | oui |
| **Loi binomiale, $\mathcal{B}$** | 19236 à 49650 | 30 | **non au premier emploi** (l. 19236) ; nommée en toutes lettres seulement l. 49365. À définir au § 5 et l. 19236 |

Contrôle : 63 + 36 + 73 + 175 = 347.

## 3. Textes du code qui gardent B

| Notion | Textes rendus (hors commentaires) | Références qui les figent |
|---|---|---|
| Réplications | `R/rapport.R:2807-2812, 2817-2824` ; `R/validation.R:393, 2970, 2975` ; `R/fermeture.R:4402-4403, 4430-4431` | R8 à R12 pour `(B + 1)` ; R34 à R36 pour « B réplications demandées » |
| Borne | **un seul** : `R/exposition.R:1258`, « censurée à B = fin effective + 1 jour », sous les stocks successifs | R14, R30, R34 |
| Gompertz-Makeham | `R/simulation.R:371` (refus), `387-388` (source de la table), `389` (élément `B` de `parametres`), `367` (argument) | texte de source : aucune, sous cette écriture |
| Loi bêta | `R/brut.R:483`, défini dans la même phrase | sans objet |

`R/simulation.R:372` est le contexte du refus de la ligne 371. Les commentaires du code emploient B pour la borne (`donnees`, `exposition`, `simulation`) : rien à faire.

**Poids dans la recommandation** : les réplications ont de loin le plus de textes rendus, et les seules mentions propres au rapport figé. Elles gardent donc la lettre. Les deux autres notions coûtent une phrase de correspondance chacune.

**Phrases proposées**
- **`sec:conventions-temps`, après la définition** : « Le champ \code{borne} du moteur porte cette valeur~; ses commentaires et un énoncé d'hypothèse de la recette \code{stocks\_successifs} la notent \code{B}. »
- **`sec:stocks-fenetres`, à `fin_au_dernier_inventaire` (l. 18300)** : « (censure à $t_B$, que l'énoncé rendu par le moteur écrit «~à B = fin effective + 1 jour~»~; exacte sous […]) ».
- **`sec:loi-vraie`, après la définition** : « $B_{GM}$ est le paramètre $B$ de la loi de Makeham des Lignes directrices mortalité (chap.~3, II.2, p.~23/40)~; c'est l'argument \code{B} de la fonction, l'élément \code{B} de l'attribut \code{parametres} et le \code{B} du texte de source de la table. L'indice le distingue du nombre de réplications~$B$. »
- **Réplications** : aucune, la lettre est la même.

`CONTEXT.md` l. 36 (« Exposition centrale ») écrit aussi « B = fin de la période − délai de déclaration + 1 jour », défini sur place. L'aligner revient à `architect` ; ce n'est pas nécessaire à la clôture de #214. Les ADR ne se réécrivent pas.

## 4. Textes prêts à l'emploi

### `CONVENTIONS.md`, § 5
Dans la puce « Notations fixes », remplacer « $B$ (nombre de réplications) » par « $B$ (nombre de réplications) ; $t_B$ (borne de la période, instant : fin effective + 1 jour) ; $B_{GM}$ (paramètre de la loi de Gompertz-Makeham, $\mu(x) = A + B_{GM}\,c^x$) ; $\mathcal{B}(n, p)$ (loi binomiale) ». Ajouter ensuite cette puce :

> - **Lettre B** (issue #214 ; décision du mainteneur du 30/12/2026) : sans indice, elle désigne le nombre de réplications, comme dans le rapport figé. La borne de la période s'écrit toujours $t_B$ et le paramètre de Gompertz-Makeham toujours $B_{GM}$ ($\hat B_{GM}$ s'il est estimé), y compris dans les tableaux de fonctions. Un autre sens n'est admis que dans la section qui le définit, avant ou dans la phrase de son premier emploi, et sous la même écriture partout (indices compris). Sens locaux admis : module du graphe d'appels ; exposant de l'estimateur binomial $\hat q^{B}$ ; loi bêta $B_{a,b}$ ; matrice de la base binomiale ; majorant du reste d'une série ; biais de forme $B_x$ ; variable de loi bêta ; table de comparaison ; base de numération ; variables de Bernoulli $B_\ell$. Un nouveau sens local s'ajoute à cette liste. Les noms (voie B, lecture B, niveau B, famille B…) ne sont pas des notations. Un texte du moteur se cite tel quel ; s'il emploie `B` dans un autre sens que les réplications, la correspondance est écrite à côté.

### Consigne pour `docwriter`
1. **Repérage** : partir des lignes ci-dessus, relevées à `4fdd41d`, et retrouver chaque passage par son texte. Aucun remplacement global.
2. **Borne** : remplacer $B$ par $t_B$ dans les 63 expressions. Exemples : $B - 1$ → $t_B - 1$ ; $[D, B)$ → $[D, t_B)$ ; $\min(s, B)$ → $\min(s, t_B)$. Ne pas toucher à $D$, $F$ ni $t_M$.
3. **Gompertz-Makeham** : écrire $B_{GM}$ dans les 34 expressions hors l. 27427-27428, à la manière de $c_{GM}$. $A$ et $c$ ne changent pas. La l. 47378 devient $b = B_{GM}$. Aux l. 14798 et 14864, qui citent les éléments de `parametres`, écrire « $B_{GM}$ (élément \code{B}) ».
4. **L. 27427-27428** : « si la force de cellule est $m_x = m_0\,c^x$ (celle d'une loi de Gompertz est de cette forme, avec $m_0 = B_{GM}(c - 1)/\ln c$), alors […] ». La suite est inchangée.
5. **Biais de forme** : écrire $B_x$ aux huit emplois sans indice, et $r_x$ là où $r$ l'accompagne (l. 33209, 33409, 33467). Pour $r$ seul, suivre l'usage du passage.
6. **Définitions manquantes** :
   - l. 19236, « où $\mathcal{B}(n, p)$ est la loi binomiale » ;
   - l. 19447, « ($\hat q^{B}_x$, estimateur binomial, section~\ref{sec:brut-binomial}) » ;
   - l. 2735, « $B$ étant le nombre de réplications ».
7. **Correspondances** : ajouter les trois phrases du § 3, sans l'expression « mot pour mot », qui exigerait un marqueur de citation.
8. **Ne pas toucher** : les 73 emplois « réplications », les autres sens locaux, les noms, les textes cités du moteur.
9. **Rendre** : le relevé avant / après par sens. Attendu, à remesurer : 63 expressions en $t_B$, 35 en $B_{GM}$, 73 en $B$ de réplications, 11 en $B_x$, 346 expressions contenant un B au total. S'y ajoutent les expressions créées par les points 6 et 7.
10. **Vérifier** : concordance `--strict`, PDF recompilé, aucun nouveau débordement de plus de 10 pt, aucune modification de `R/` ni de `tests/`.

## 5. Question à poser au mainteneur

> **Quelles lettres pour les trois notions aujourd'hui notées B ?**
> La documentation écrit B pour le nombre de réplications (les tirages aléatoires d'un calcul), pour l'instant où s'arrête la période d'observation, et pour un paramètre de la loi de mortalité de Gompertz-Makeham. Le code ne change pas : ses textes garderont B, y compris dans le rapport figé.
>
> - **(a) Recommandé : $B$, $t_B$, $B_{GM}$.** Les réplications gardent B, comme dans le rapport figé. La borne devient $t_B$ (« instant B »). Le paramètre devient $B_{GM}$, proche de l'écriture des Lignes directrices de l'Institut des actuaires et du code. Une centaine de formules à modifier, aucun résultat touché. Limite : les trois notations contiennent encore un B, distingué par l'indice.
> - **(b) Trois lettres sans rapport : $B$, $J$, $\kappa$.** Séparation plus nette, même travail. Mais $\kappa$ s'écarte de la source de place et du code, et $J$ désigne déjà autre chose dans d'autres sections.
> - **(c) Mixte : $B$, $J$, $B_{GM}$.** À choisir si $t_B$ vous paraît trop proche de B.

## Hors périmètre, signalé
- **$D$** désigne à la fois le nombre d'événements et le début de la période ($[D, B)$). **$A$** désigne à la fois les décès attendus, la table d'expérience et la constante de Makeham. C'est le même défaut que #214. Je propose de ne pas l'ajouter à B77 ; le mainteneur peut demander une issue.
- **`sec:homogeneite`** note des nombres de tirages $N$ (l. 38010, 38024) et $B$ (l. 38332, 38341). La loi binomiale s'écrit $\mathrm{Bin}$ l. 33363 et 33423, $\mathcal{B}$ ailleurs. Mineur.

## Retour
- **Statut** : `complet`. La décision sur les lettres revient au mainteneur.
- **Résultat** : $B$, $t_B$, $B_{GM}$ ; textes du § 5 et consigne `docwriter` prêts.
- **Preuves**
  - *Vérifié* : décomptes par script ; absence de `t_B`, `B_{GM}` et `m_0` (grep) ; page 23/40 des Lignes directrices lue sur image ; textes du moteur lus dans `R/` ; éléments de `parametres` et mentions du rapport lus sur le package installé hors du dépôt.
  - *Hypothèse* : le classement par section est juste pour les expressions dont le contexte n'a pas été lu une à une.
  - *Non vérifié* : notations de Davison-Hinkley et d'Efron-Tibshirani dans les ouvrages ; motif de l'écart 317 / 306 avec le plan.
- **Informations manquantes** : aucune qui bloque.
- **Décisions non résolues** : choix (a), (b) ou (c), par le mainteneur.
- **Critères déclenchés** : aucun ; aucun résultat ne change.
- **Prochaine action** : poser la question, puis lancer `docwriter` (étape (3)). Si (b) ou (c) est retenue, adapter les lettres dans le § 5, la consigne et les phrases de correspondance. Le point 4 de la consigne vaut dans tous les cas.

