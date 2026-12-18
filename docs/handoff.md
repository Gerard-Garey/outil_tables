# Handoff — claude/positionnement-suites (18/12/2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `23ff37c` (dernier commit avant celui-ci).
>
> **Batteries** (arbre `23ff37c`, R 4.3.3, hôte de la session, `LC_ALL=C.UTF-8`) :
> - reproductibilité : 999 tests, 0 échec, 0 échec attendu (mesure de la session) ;
> - concordance `--strict` : 832 tests, 0 échec, 0 échec attendu (mesure de la session) ;
> - unitaires : 7607 tests, 0 échec, sous C.UTF-8 et sous C. Mesure de `coder-approfondi` et d'`audit` sur l'arbre corrigé, identique à `23ff37c` (*vérifié* : patch audité = `a5ac471` + `23ff37c`) ; non relancée par la session.
>
> **CI** : `1affe33` a ses sept contrôles en `success`. Sur `23ff37c`, au relevé, « Absence de Java », « Contrôles du dépôt » et « Documentation » étaient en `success`, les batteries encore en cours. La CI qui fait foi est celle du présent commit.

## 1. Suite prévue

B66 n'est **pas terminée**. Toutes les issues du périmètre ont leur code, leurs références et une première documentation. Il reste, dans l'ordre :

1. **Documentation des corrections et réserves** : nouvelle consultation de `docwriter`, en exception documentée à la règle 9 (corrections postérieures au passage unique). Un commit `docs:` par issue. Points à traiter :
   - #597, surface d'impact de `a5ac471` :
     - X2 du positionnement et de la validation : convention du terme nul où D = A = 0 ;
     - définition de C+ (doc vers la ligne 27564) ;
     - état des sous-groupes ;
     - constantes du solveur ;
     - décompte des unitaires 7602 → 7607.
   - #597, avis d'`actuary` : T1 non représentable en double. Le maximum existe, mais une intensité ajustée y vaut environ e^-1070. Texte proposé par `actuary`, vers la ligne 21078.
   - #593 :
     - « chaque valeur égale à 1 citée » (doc vers les lignes 20216-20217) ;
     - précision de l'égalité au bit entre `qx` et `-expm1(-taux_positionne)`, l'intensité −log1p(−q) pouvant différer d'une unité au dernier rang : vers les lignes 20165-20167.
   - #592 : une phrase sur l'asymétrie de `CLAUSE_ETENDUE_QX_POSITIONNEMENT`. L'interpolation intérieure est encadrée par des âges retenus ; la clause ne s'y applique pas, mais l'avertissement signale ces âges.
   - #598 :
     - « exposition actuarielle » est un « Ne pas dire » de `CONTEXT.md:36`. Il faut écrire « exposition initiale $E^i$ » aux 4 occurrences : lignes 19757, 20295-20296, 20338 et 20733 à `1affe33` ;
     - option : « à $\theta$ donné » pour (ii).

   Ensuite, `actuary` valide ce diff.
2. **Commentaire de `R/validation.R:249`** (« retenue (A > 0, dans C+) ») : il contredit désormais `:1863`. À corriger par `coder` (commit `moteur:` sans effet sur les résultats), puis audit léger.
3. **Questions à `actuary`**, non tranchées :
   - Un sous-groupe dont toutes les cellules retenues ont A = 0 garde un SMR NA. Peut-il être `contraint_par_positionnement` (segment saturé sous brass), ou faut-il `non_etabli_sous_positionnement` ? Question d'`audit`.
   - Faut-il dire la convention 0/0 dans les textes de statut (`R/positionnement.R:576` et `:672`, `R/validation.R:371`) ? Cela changerait les statuts de R28 et R29, donc une régénération : branche ou issue, décision du mainteneur.
4. **Consignation de fin** par `architect` (étape (7)). Décisions du mainteneur du 18/12/2026 à numéroter à partir de M1095 :
   - visa de R28 (#593) ;
   - visa de R16 (#591) ;
   - graine 22591001 acceptée ;
   - création des issues #600 à #604 ;
   - A2 traité hors de B66 (#603).

   Autres points pour `architect` :
   - le § 1.69 compte « 102 appels de `lisser_poisson()` » pour R16 : c'est 91 sous la règle alignée, 102 sous l'ancienne ;
   - ADR 0009 : la classe `optimisation` est fondée sur 3,88e-5 sans mention de #591 (annotation à envisager) ;
   - `CONTEXT.md` : « étendue des âges retenus ».
5. **Fin de branche** :
   - revue des corrections postérieures sur leur diff ;
   - handoff de fin ;
   - nouveau bilan du journal : `bilan_journal.sh --depuis 2026-12-18T12:50:02Z`. Celui du corps de la PR ne compte pas les agents de cette session (`docwriter`, `regulatory`, `actuary`) ; remplacer le bloc, puis `controle_bilan_journal.sh 596` et `controle_escalades.sh 596` ;
   - `controle_handoff.sh`, CI verte, sortie du brouillon.

Première action : lancer `docwriter` sur le point 1, une consultation par issue.

## 2. En cours, et pourquoi

Rien de non commité. Ce que les commits ne disent pas :

- **Avis non versés, perdus avec le conteneur.** Les deux consultations d'`actuary` de l'étape (6) et le rapport de la revue finale ne sont résumés qu'ici et dans les messages de `a5ac471` et `23ff37c`. Les textes proposés pour la documentation (point 1) sont repris ci-dessus.
- **A3 de `/code-review` écarté.** Le contrôle de z avant la branche de Newton (`R/positionnement.R:903`) est inatteignable selon `actuary-approfondi`. Mesure : balayage de 1 327 734 points où z n'est pas fini, aucun avec une déviance finie, car `D log(D/m)` déborde au même seuil. Aucune issue.
- **#591 garde son visa avec une réserve** : A2 est ouvert côté « hausse », dans une fenêtre de largeur relative d'environ 1e-8 en λ. Il est traité par #603.
- **Points laissés ouverts par `coder`, jugés non atteignables par `audit`** :
  - `variance_h0` (`R/validation.R:1559`) ;
  - le résidu de Pearson de Kannisto (`R/fermeture.R:2328`, refus préalable par `information_definie_positive`).
- **Écart de mesure** : `audit` a compté 998 tests de reproductibilité sur sa copie, contre 999 pour la session et `coder` sur la même base. Non expliqué ; sans échec dans les deux cas.
- **Branche assignée** `claude/optimistic-fermi-imsnd4` : sa suppression a été refusée par la permission automatique. Le mainteneur indique qu'elle n'est pas sur GitHub : rien à faire.

## 3. En attente du mainteneur

- Décision sur les textes de statut (convention 0/0) : point 3 de la rubrique 1.
- Admission au périmètre de la nouvelle consultation de `docwriter` (point 1), qui déroge au passage unique (règle 9) ; supposé admis au titre des corrections de fin de branche.

## 4. Renvois

- **PR** #596 (brouillon). Section « Escalades » complétée ; `controle_escalades.sh 596` au statut 0 sur l'ancien bilan.
- **Issues du périmètre** : #597, #593, #592, #591, #598.
- **Issues créées le 18/12/2026, sur accord du mainteneur** :
  - #600 : Fisher loin de l'optimum, déviance forte ;
  - #601 : appuis de II1291-12, méthode 1 ;
  - #602 : rapport figé sous brass, second passage ;
  - #603 : arrêt à j = 0 sans contrôle du décrément ;
  - #604 : origine de `DEMI_PAS_MAX_LISSAGE`.
- **Commentaires de la PR #596** : 7853906435 (patch et tableau de #591, visé) ; ceux du handoff précédent (`922c557`).
- **Commits de cette session** :

  | Objet | Commit |
  |---|---|
  | (R1) R10, R13, R28, R29 | `f54686a` (exécution 50376174231) |
  | docs #597 | `26152e6`, `de6b581` |
  | docs #593 | `8855331` |
  | docs #592 | `da2eda3`, `c272e8b` |
  | docs #598 | `c348e53` |
  | #591 (4-0), (4a), (4b) | `2ad41f6`, `357b9f6`, `91e8820` |
  | (R2) R16, R17 | `ddc0a2a` (exécution 50397078127) |
  | docs #591 | `1affe33` |
  | corrections de fin #597, #593 | `a5ac471`, `23ff37c` |

- **Handoff précédent** : `922c557`.

## 5. Skills, agents et workflows suggérés

- Point 1 : `docwriter`, une consultation par issue, puis `actuary` (validation du diff de la documentation).
- Point 2 : `coder` ou `coder-approfondi` (circuit 1), puis `audit` en léger.
- Point 3 : `actuary`, puis le mainteneur.
- Point 4 : `architect` (consignation de fin).
- Fable : 0/3 pour B66.
