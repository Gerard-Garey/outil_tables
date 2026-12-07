---
status: accepted
date: 2026-10-16
---

# R 4.3.3 en CI dans le conteneur `rocker/r-ver:4.3.3` épinglé par empreinte, BLAS et LAPACK de référence contrôlées par script ; la même image teste et produit les références

## Contexte

**Règles déjà posées.**

- `CLAUDE.md` (« Changements de résultats ») et E4.7 : les références de non-régression sont produites **sur la CI seule**, sous `ubuntu`, R 4.3.3, BLAS et LAPACK de référence monothread. La plateforme est consignée dans le message du commit de référence.
- ADR 0002 : la version vient de M43 (A13). La quatrième annotation laisse ouverte « la manière dont la CI installe exactement R 4.3.3 (action et version figée, BLAS et LAPACK de référence monothread) ». A8 renvoie à la plateforme de CI trois points ouverts : la chaîne de compilation, la version figée des packages compilés et la reproductibilité numérique du code compilé.
- ADR 0005, point 8 : un plan de référence par méthode de la v1, comparé valeur par valeur à tolérance.

**État du dépôt** (`main` à `8ec1077`, branche `claude/socle-donnees-exposition` à `039c6f7`).

- `.github/workflows/ci.yml` n'a qu'un job, « Contrôles du dépôt » (`ubuntu-24.04`, sans R).
- `.github/ruleset-main.json` n'exige que ce contrôle (`integration_id` 15368).
- La politique des Actions n'admet que les actions de GitHub : `github_owned_allowed`, `verified_allowed=false` (`README.md`, l. 57 et 67), actions épinglées par SHA.
- Issue #8 : demande le job « Tests (R 4.3.3) » et un script de plateforme. Ce script échoue hors de R 4.3.3 ou hors de la BLAS et de la LAPACK de référence.
- Issue #3, avec le commentaire de précisions du 16/10/2026 : demande le job « Absence de Java », sur un instantané daté des métadonnées CRAN (P6).

**Précédent d'`outil_USP`** (dépôt lu le 16/10/2026 : `.github/workflows/ci.yml`, `.github/workflows/references.yml`, `.github/actions/blas-reference/`, ADR 0011). R y est installé par `r-lib/actions/setup-r` (une action tierce) sur `runs-on: ubuntu-22.04`. Son ADR 0011 (point 2) constate qu'un libellé d'exécuteur **n'est pas une image figée** : GitHub la met à jour chaque semaine, BLAS et bibliothèques système comprises. Deux exécutions sur la même image et le même R différaient de 3,508e-07 sur 5 526 feuilles par cas (exécution 36055472513). Cause : R chargeait OpenBLAS, qui choisit ses noyaux selon le processeur de l'exécuteur. Le projet a dû ajouter une action composite. Elle impose `libblas3` et `liblapack3` par `update-alternatives`, pose `OPENBLAS_NUM_THREADS=1` et échoue si R ne charge pas ces bibliothèques ou si `La_version()` diffère de 3.10.0. Le même ADR 0011 avait écarté le conteneur épinglé « à ce stade ». Ce rejet tenait à deux motifs : une couche de plus à maintenir pour un gain non mesuré, une dérive entre images Linux de l'ordre du dernier bit. Trois différences font ici retenir ce qu'`outil_USP` avait écarté :

- la politique des Actions du présent dépôt exclut `setup-r` ;
- la dérive OpenBLAS mesurée par `outil_USP` montre qu'épingler un libellé ne fixe pas la plateforme de calcul ;
- aucune référence n'existe encore, donc choisir la plateforme maintenant ne coûte aucune bascule.

**Mesure de la session** (16/10/2026, conteneur de la session cloud) :

```
Ubuntu 24.04.5 LTS ; R version 4.3.3 (2024-02-29)
extSoftVersion()["BLAS"] : /usr/lib/x86_64-linux-gnu/blas/libblas.so.3.12.0
La_library()             : /usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.12.0
La_version()             : 3.12.0 ; libblas3, liblapack3 3.12.0-3build1.1
```

`outil_USP` a mesuré la même famille Netlib sous Ubuntu 22.04, avec LAPACK 3.10.0. Ainsi, « R 4.3.3 avec BLAS et LAPACK de référence » ne désigne pas une plateforme unique : la version de LAPACK suit la distribution. L'identifiant de plateforme doit nommer les versions, pas seulement la famille.

**Ce qui rend la décision nécessaire maintenant.** Le premier job de tests et le script de plateforme sont dans le périmètre de #8. Les premières références de non-régression viennent à la deuxième branche (`claude/taux-bruts-non-regression`, feuille de route § 2). Elles doivent naître sur la plateforme qui les testera.

## Décision

Arrêtée par le mainteneur le 16/10/2026 (M45, point P3) : R 4.3.3 en CI par le **conteneur `rocker/r-ver:4.3.3` épinglé par empreinte**. La BLAS et la LAPACK sont contrôlées par un script, qui échoue si R n'est pas 4.3.3 ou si la BLAS ou la LAPACK n'est pas celle de référence. **Repli** : compilation de R 4.3.3 depuis la source CRAN, avec BLAS et LAPACK internes. Les points 1, 3 et 10 reprennent cette décision, le point 4 reprend `CLAUDE.md` (monothread). Les autres en sont la mise en œuvre, rédigée par `architect` et signalée comme nouvelle dans le bloc « Retour » de la consultation.

### Plateforme

1. **Conteneur de job.** Tout job qui exécute R déclare `container:` au niveau du job, sur un exécuteur Linux hébergé (`runs-on: ubuntu-24.04`). Cette clé est une fonctionnalité native de GitHub Actions, pas une action. La politique `github_owned_allowed` n'est donc pas touchée.
   - **Image** : `rocker/r-ver:4.3.3@sha256:<empreinte>`. L'empreinte retenue est celle de l'index multi-architecture que désigne l'étiquette au jour du relevé. Elle est immuable, et le contenu de l'index fixe celle du manifeste `linux/amd64`.
   - **Shell** : dans un conteneur, les étapes `run` passent par `sh` par défaut. Chaque job conteneurisé déclare `defaults: run: shell: bash`.
   - **Chaîne unique** : la même chaîne `image@empreinte` figure dans tous les jobs R de `ci.yml` et dans le workflow de régénération (point 8). Un contrôle mécanique échoue si elles divergent (`CLAUDE.md`, « Workflows », principe 7). Il peut rejoindre le script d'identité des batteries de #8 (point 4).
2. **Relevé de l'empreinte.** Le réseau de la session de rédaction refuse Docker Hub (mesure ci-dessous). L'empreinte est donc relevée par `coder` dans #8, depuis un poste ou une session qui atteint le registre, par l'une des deux commandes suivantes :

   ```
   docker buildx imagetools inspect rocker/r-ver:4.3.3      # ligne « Digest: sha256:… » (index)
   ```

   ```
   T=$(curl -s "https://auth.docker.io/token?service=registry.docker.io&scope=repository:rocker/r-ver:pull" | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')
   curl -sI -H "Authorization: Bearer $T" \
     -H "Accept: application/vnd.oci.image.index.v1+json" \
     -H "Accept: application/vnd.docker.distribution.manifest.list.v2+json" \
     https://registry-1.docker.io/v2/rocker/r-ver/manifests/4.3.3 | grep -i docker-content-digest
   ```

   Commande, date et sortie sont citées dans le commit `repo:` qui introduit le job. Elles sont reportées, avec la première sortie du script de plateforme (point 3), dans une **annotation datée du présent ADR**. Le corps de l'ADR n'est pas réécrit.
3. **Script de plateforme.** `coder` en choisit le nom et l'emplacement dans #8. C'est un script R de base, exécuté en première étape de chaque job R, avant tout calcul. Il a deux modes :
   - **mode strict** (`--exiger`), sur la CI et dans le workflow de régénération : il **échoue** (code non nul, ligne `::error`) si l'une des conditions ci-dessous n'est pas remplie ;
   - **mode relevé**, sur le poste ou en session : il affiche les mêmes grandeurs sans échouer. Sans ce mode, les batteries ne pourraient pas passer sur le poste Windows (#8, premier critère : « en local et en CI »), dont la BLAS est celle de R.

   Conditions contrôlées :
   - `R.version.string` vaut exactement `R version 4.3.3 (2024-02-29)` ;
   - `extSoftVersion()["BLAS"]`, `sessionInfo()$BLAS`, `sessionInfo()$LAPACK` et `La_library()` ne sont pas vides, ne désignent aucune BLAS optimisée (motif `openblas|mkl|atlas|blis|flexiblas`) et désignent les chemins de référence attendus ;
   - `La_version()` vaut la version attendue ;
   - `OPENBLAS_NUM_THREADS` et `OMP_NUM_THREADS` valent `1` (point 4).

   **Valeurs attendues.** Elles sont écrites en constantes dans le script. Hypothèse de départ, non vérifiée (voir « Conséquences ») : R est compilé par rocker avec `--with-blas --with-lapack` et charge la BLAS et la LAPACK Netlib du système (`/usr/lib/x86_64-linux-gnu/blas/libblas.so.3*`, `/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3*`), dans la version de la distribution de base de l'image. La première exécution de la CI tranche :
   - si l'image est conforme, les constantes sont confirmées et l'exécution citée dans l'annotation du point 2 ;
   - si le script échoue, il **dit ce qu'il voit**, et c'est un point de décision, jamais un ajustement silencieux.
     - L'image charge une Netlib d'un autre chemin ou d'une autre version : `coder` corrige les constantes et la PR cite l'exécution. Aucune référence n'existe encore, aucun résultat ne bouge.
     - L'image charge une BLAS optimisée : le mainteneur choisit entre l'imposition de `libblas3` et `liblapack3` dans le job (forme d'`outil_USP`, au prix d'un `apt-get` à chaque exécution) et le repli (point 10).
4. **Monothread.** `OPENBLAS_NUM_THREADS=1` et `OMP_NUM_THREADS=1` sont posés dans l'`env` de chaque job R. La BLAS Netlib est monothread par construction. Ces variables sont des garde-fous contre une bibliothèque multithread chargée à l'insu du script. Le script de plateforme les contrôle.
5. **Identifiant de plateforme.** Le script de plateforme l'écrit en un bloc, dans le journal et dans le résumé du job (`$GITHUB_STEP_SUMMARY`) :
   - `image@empreinte`, lue dans une variable d'environnement que le job renseigne avec la même chaîne que `container.image` ;
   - `R.version.string` ;
   - BLAS (`extSoftVersion()["BLAS"]`) ;
   - LAPACK (`La_library()`, `La_version()`) ;
   - `sessionInfo()`.

   Le workflow de régénération y ajoute, dans son artefact, le commit calculé et le lien de l'exécution. Les références n'en deviennent pas plus portables, mais tout écart futur a un suspect nommé. Il **reporte ce bloc dans le message de chaque commit de référence**, comme le demande `CLAUDE.md`. Sont **consignés sans faire échouer** :
   - le modèle et les drapeaux du processeur (`fma`, `avx2`, `avx512f`) ;
   - `ImageOS` et `ImageVersion` de l'hôte ;
   - `Sys.getlocale("LC_COLLATE")` et `Sys.timezone()` ;
   - la présence d'un exécutable `java` dans l'image (`Sys.which("java")`).

### Jobs requis

6. **Quatre contrôles requis** par le ruleset de `main`, désignés par leur nom de job exact. Aucun job n'installe de package CRAN : ni `install.packages`, ni dépôt CRAN configuré pour l'installation (#8). La question d'un package admis dans le moteur reste à l'ADR de sa méthode (ADR 0002, A3).

   | Job | Exécution | Contenu |
   |---|---|---|
   | « Contrôles du dépôt » | hôte, sans R (existant) | contrôles qui n'exigent pas R, dont ceux qui lisent l'historique git (point 11) |
   | « Tests (R 4.3.3) » | conteneur (point 1) | `actions/checkout` (`persist-credentials: false`) ; script de plateforme en mode strict ; les trois batteries de `CLAUDE.md` (« Commandes ») ; liste blanche de `DESCRIPTION` ; ordre des modules |
   | « Absence de Java » | conteneur (point 1), réseau | #3 (point 7) |
   | « Documentation » | conteneur TeX épinglé par empreinte, ou paquets TeX de l'hôte par `apt-get` | compilation du PDF de `docs/latex/` sans action tierce (l'`xu-cheng/latex-action` d'`outil_USP` est exclue par la politique des Actions) ; PDF publié par `actions/upload-artifact` (action de GitHub) et versionné par la session principale (P7) ; choix de l'image ou des paquets dans #8, point 7 |

   `.github/ruleset-main.json` liste les quatre `context`, avec le même `integration_id`. Le mainteneur applique le ruleset (`README.md`, « Mise à jour du ruleset »). Un job absent du ruleset n'est pas bloquant, même en échec (`README.md`, l. 74).
7. **« Absence de Java » (#3).**
   - **Exécution** : le job s'exécute dans la même image que les tests et lit les métadonnées d'un **instantané daté** du CRAN chez Posit Package Manager. L'adresse a la forme `https://packagemanager.posit.co/cran/<AAAA-MM-JJ>` ; la date est choisie un jour ouvré, puisque Posit ne publie pas d'instantané les week-ends et jours fériés.
   - **Contrôle** : le script calcule les dépendances par `available.packages(repos = <instantané>)`, puis `tools::package_dependencies(..., recursive = TRUE, which = c("Depends", "Imports", "LinkingTo"))`, sans rien installer.
   - **Consignation** : la date de l'instantané est écrite dans le script et ne change que par un commit `repo:`.
   - **Panne réseau** : elle fait échouer le job sans qu'aucun résultat ait changé. Une relance la lève, l'échec n'est jamais masqué.

   Ce job n'entre pas dans la plateforme de référence : il ne produit aucun résultat. Il s'exécute dans l'image épinglée par commodité, R y étant présent.

### Références, changement de plateforme, repli

8. **Workflow de régénération** (deuxième branche, prévu ici dans ses invariants seulement) :
   - déclenchement manuel seul (`workflow_dispatch`), sur ordre du mainteneur, par la session principale ;
   - `permissions: contents: read`, aucun secret ;
   - **même `image@empreinte`** et même script de plateforme en mode strict que « Tests (R 4.3.3) » : les références sont testées sur la plateforme qui les produit ;
   - calcul sur un checkout jetable ; l'artefact publié contient les références, leurs MD5 et l'identifiant de plateforme ;
   - commit des références par la session principale après visa, avec l'identifiant de plateforme dans le message (`CLAUDE.md`).

   Deux contraintes viennent d'`outil_USP` (ADR 0011, points 8 et 9). GitHub ne déclenche un `workflow_dispatch` que si le fichier du workflow existe sur `main`. Il y entre par une PR courte avant le premier déclenchement : c'est un correctif rapide (résultats identiques, domaine `repo:` seul, aucune documentation de fond). Le téléchargement d'un artefact depuis une session cloud passe par `*.blob.core.windows.net`, à autoriser dans l'environnement de la session. Les modes du workflow (création d'une référence, régénération ordinaire, bascule de plateforme), la tolérance et le format des références sont réglés à la deuxième branche.
9. **Tout changement de plateforme est une décision du mainteneur.** Changer d'empreinte, d'image, de BLAS ou de LAPACK, ou passer au repli, se consigne par annotation datée du présent ADR. Une fois des références existantes, le changement s'accompagne d'une **bascule** : tableau avant / après de toutes les références recalculées sur la nouvelle plateforme contre les anciennes, et visa. Ni Dependabot ni personne ne met l'empreinte à jour en silence ; une PR qui la modifie est traitée comme un changement de plateforme.
10. **Repli : R 4.3.3 compilé depuis la source CRAN.** Il entre en jeu dans trois cas :
    - l'empreinte n'est plus servie par le registre ;
    - l'image n'est pas conforme et le mainteneur écarte la correction dans le job ;
    - le mainteneur en décide.

    Mise en œuvre :
    - archive `R-4.3.3.tar.gz` du CRAN, empreinte SHA-256 consignée ;
    - compilation **dans une image de base épinglée par empreinte** (même règle qu'au point 1 ; le compilateur est ainsi figé, ce que l'hôte ne garantit pas), `configure` sans `--with-blas` ni `--with-lapack` : BLAS et LAPACK internes de R (`libRblas`, `libRlapack`) ;
    - R compilé mis en cache par `actions/cache` (action de GitHub), clé : empreinte de l'image de base, version de R, options de `configure`.

    Le script de plateforme reçoit alors d'autres valeurs attendues : les chemins de `libRblas` et `libRlapack`, et la version de LAPACK de R 4.3.3, à relever. Passer au repli est un changement de plateforme (point 9).
11. **Git dans les jobs conteneurisés.** Quand git manque à l'image, `actions/checkout` télécharge l'arbre par l'API REST et le répertoire `.git` est absent. Règles :
    - les batteries et les scripts des jobs R ne dépendent pas de git ;
    - l'empreinte du code se calcule sur les fichiers (`tools::md5sum`, P8), pas sur un SHA git ;
    - le commit calculé est lu dans `GITHUB_SHA` ;
    - un contrôle qui lit l'historique reste dans « Contrôles du dépôt », sur l'hôte.
12. **Code compilé** (ADR 0002, A8, points ouverts). L'image figée par son empreinte fixe aussi le compilateur et les options de compilation de R (`R CMD config`), à condition que l'image contienne un compilateur ; hypothèse : c'est le cas de rocker. `tablexp` serait alors compilable dans le conteneur, sous un compilateur constant d'une exécution à l'autre. La version figée de `Rcpp` et la tolérance propre au code compilé restent à l'ADR de méthode qui introduit du code compilé. Le présent ADR fixe seulement que ce code se compile **dans l'image de référence**, jamais sur l'hôte.

## Options écartées

- **`r-lib/actions/setup-r`** (forme d'`outil_USP`). C'est une action tierce : l'admettre élargirait la politique des Actions (`README.md`, l. 57 et 67) à des actions sélectionnées, pour un dépôt public. De plus, elle installe R sur l'image de l'exécuteur, dont la BLAS dépend : `outil_USP` a dû imposer la BLAS Netlib par une action supplémentaire après avoir mesuré une dérive OpenBLAS de 3,508e-07 entre deux exécutions (Contexte).
- **Binaire `.deb` de R 4.3.3 de Posit installé par `apt-get` sur l'hôte.** Aucune action tierce, mais le paquet se lie aux bibliothèques de l'image de l'exécuteur : BLAS et LAPACK, `libm`, bibliothèques système. GitHub met cette image à jour chaque semaine sans commit dans le dépôt (`outil_USP`, ADR 0011, point 2). On pourrait imposer la BLAS par `update-alternatives`, mais le reste de la plateforme bougerait sans trace.
- **Compilation de R comme voie principale.** Elle demande un temps de compilation à chaque cache invalidé (non mesuré) et une image de base à épingler de toute façon. Elle est gardée comme repli (point 10), sa seule valeur propre étant de ne dépendre d'aucune image tierce de R.
- **`rocker/r-ver:4.3.3` sans empreinte.** L'étiquette est mobile : rocker peut reconstruire l'image sous la même étiquette (hypothèse, non vérifiée) et la plateforme changerait sans commit. C'est exactement le défaut du libellé d'exécuteur.
- **Image construite et publiée par le projet** (par exemple sur GHCR). Il faudrait un jeton `packages: write`, contraire au jeton en lecture seule des workflows (`README.md`, l. 68), et un Dockerfile à maintenir. Option à rouvrir si l'empreinte rocker disparaît et que le repli s'avère trop lent.
- **Métadonnées CRAN versionnées dans le dépôt** pour « Absence de Java » (fichier `PACKAGES` copié, contrôle hors réseau). Ce fichier fait plusieurs mégaoctets et se met à jour à la main ; P6 a retenu un instantané daté consulté en ligne. Option à rouvrir si les échecs réseau de ce job se répètent.
- **Exécuteur Windows ou matrice de plateformes en CI.** La plateforme de référence est unique (`CLAUDE.md`) ; le poste Windows exécute les batteries en local, et la tolérance des comparaisons absorbe la dérive entre plateformes, sans la masquer.

## Conséquences

- **Fichiers** (issue #8, puis #3) :
  - `.github/workflows/ci.yml` : jobs du point 6 ;
  - `.github/ruleset-main.json` : quatre `context` ;
  - script de plateforme ;
  - script et liste des packages de « Absence de Java » ;
  - contrôle d'identité de la chaîne `image@empreinte`, avec celui des batteries ;
  - `README.md` : « Sécurité du dépôt », liste des contrôles requis, ligne 58.

  `CLAUDE.md` (« Changements de résultats ») est cohérent tel quel ; il peut citer le présent ADR (alignement `claude:` par la session principale). `docs/exigences.md` E4.7 est inchangé.
- **Effet sur les résultats** : aucun. Aucun code, aucune référence n'existe ; les premières références naîtront sur cette plateforme (deuxième branche).
- **Risques acceptés, non mesurés** :
  - temps de téléchargement de l'image à chaque job ;
  - disparition possible d'une empreinte qui n'est plus désignée par aucune étiquette, selon la politique de rétention du registre (non vérifiée) ; le repli (point 10) y répond.

  Les limites de débit de Docker Hub ne s'appliquent pas aux exécuteurs hébergés par GitHub, selon la documentation de GitHub (extrait lu par moteur de recherche, page non ouverte).
- **Packages `recommended` dans l'image.** Hypothèse : rocker compile R avec `--with-recommended-packages`, donc `survival`, `mgcv` et `Matrix` sont présents dans le conteneur, comme sur le poste. La liste blanche de `DESCRIPTION` (ADR 0002, point 3) ne protège pas les tests : un test qui chargerait `survival` passerait en CI. **Proposition pour #8**, à trancher par la session principale avec `coder` : le harnais des batteries échoue si un espace de noms hors priorité `base` est chargé en fin de batterie (`loadedNamespaces()` comparé à `installed.packages(priority = "base")`). La règle est mécanique et bon marché, et protège ADR 0002, points 3 et 4.
- **Identité au bit près entre exécuteurs non garantie.** Hypothèse : la `libm` de la glibc choisit à l'exécution des variantes de `exp`, `log` et `pow` selon le processeur (FMA, AVX2). Deux exécuteurs de processeurs différents pourraient alors différer au dernier bit, même dans la même image. E4.6 exige l'identité « sur une même machine » ; la non-régression compare à tolérance (ADR 0005, point 8). C'est pourquoi le processeur est consigné (point 5).
- **Paramètres régionaux et fuseau horaire.** Hypothèse : rocker fixe `LANG=en_US.UTF-8` et `TZ=Etc/UTC` ; le poste est un Windows en français (A13). Un tri de chaînes ou un calcul en `POSIXct` du moteur pourrait dépendre de l'un ou de l'autre. Le point est **signalé à l'ADR 0007** (forme du package et contrats) et à `audit` : tri par `method = "radix"` ou en paramètres régionaux `C`, dates en `Date`. Le présent ADR se borne à consigner `LC_COLLATE` et le fuseau horaire (point 5).
- **Hypothèses sur l'image, non vérifiées** (réseau de la session fermé à `raw.githubusercontent.com` et à Docker Hub ; script `install_R_source.sh` de `rocker-org/rocker-versioned2` non lu) :
  - options de `configure` (`--with-blas --with-lapack --with-recommended-packages`) ;
  - présence de `g++`, `gfortran` et `make` ;
  - absence de git et de Java dans l'image finale ;
  - distribution de base (Ubuntu 22.04, donc LAPACK 3.10.0 si la Netlib est chargée) ;
  - `LANG` et `TZ`.

  Chacune est tranchée par la première exécution du script de plateforme (points 3 et 5) et consignée dans l'annotation du point 2.
- **Ce que l'ADR ne règle pas** :
  - la tolérance des comparaisons et le format des références (deuxième branche, `actuary` pour la tolérance) ;
  - les modes du workflow de régénération (deuxième branche) ;
  - l'image ou les paquets TeX du job « Documentation » (#8, point 7) ;
  - la version figée de `Rcpp` ou d'un package admis dans le moteur (ADR de méthode, ADR 0002, A3 et A8) ;
  - d'éventuels filtres de chemins sur les jobs ; un job requis sauté doit alors l'être à coup sûr à raison, `outil_USP` faisant tout exécuter en cas de doute ;
  - la reproductibilité sous `parallel` (bootstrap, Q31).
- **Vocabulaire** : deux entrées à ajouter à `CONTEXT.md` par `architect`, dans un commit distinct : « Plateforme de référence » (image `@empreinte`, R, BLAS et LAPACK nommées par version) et « Identifiant de plateforme » (bloc du point 5).

**Sources consultées.**

- **Dépôt `outil_USP`** (lecture locale, 16/10/2026) : ADR 0011 ; `.github/actions/blas-reference/action.yml` et `controle_blas.R` ; `.github/workflows/ci.yml` et `references.yml`.
- **Documentation de GitHub, « Run jobs in a container »** (`https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/run-jobs-in-a-container`), extraits par moteur de recherche, page non ouverte : clé `container:` du job, shell `sh` par défaut, Docker Hub sans limite de débit pour les exécuteurs hébergés. Le format `image@sha256:…` n'y figure pas dans les extraits lus. Il est admis par Docker, à confirmer par la première exécution.
- **`actions/checkout`, README**, copies secondaires lues par moteur de recherche : repli sur l'API REST sans git 2.18 ou plus dans le `PATH` du conteneur.
- **Posit Package Manager** (`https://docs.posit.co/rspm/user/get-repo-url.html`), extrait par moteur de recherche : date d'instantané au format AAAA-MM-JJ, aucun instantané les week-ends et jours fériés. Les sources se contredisent sur la date servie un jour sans instantané (antérieure ou suivante), d'où le jour ouvré du point 7.
- **Accès réseau tenté depuis la session**, refusé par le proxy (`CONNECT tunnel failed, response 403`) : `auth.docker.io`, `registry-1.docker.io`, `hub.docker.com`, `ghcr.io`, `raw.githubusercontent.com`, `packagemanager.posit.co` ; `docker manifest inspect rocker/r-ver:4.3.3` donne `Forbidden`.

Issues : #8 (socle, batteries et CI sous R 4.3.3), #3 (absence de Java). Décisions M43 (R 4.3.3), M44 (`Depends: R (>= 4.3.3)`), M45 (P3, P6, P7, P8 ; `docs/feuille-de-route.md`, § 1 et § 4). Voir ADR 0002 (quatrième annotation, A13 ; seconde annotation, A8, points ouverts) et ADR 0005 (point 8).

## Annotation du 16 octobre 2026 — empreinte relevée, OpenBLAS constaté, bascule vers la BLAS et la LAPACK Netlib (décision M47) ; identifiant de plateforme de référence fixé

Annotation prévue par les points 2, 3 et 9 et par « Conséquences » (hypothèses sur l'image) ; rédigée par `architect` à partir des commits et des exécutions cités. Le texte ci-dessus n'est pas réécrit.

**Relevé de l'empreinte (point 2).** Exécution GitHub Actions 38903692466 (commit `df21528`), job temporaire « Relevé de l'empreinte de l'image », `docker buildx imagetools inspect rocker/r-ver:4.3.3` sur l'exécuteur, le 16/10/2026 : empreinte de l'**index multi-architecture**

```
rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309
```

reportée dans `container.image` et `TABLEXP_IMAGE` du job « Tests (R 4.3.3) » (`.github/workflows/ci.yml`) par le commit `1d49e17`, qui retire aussi le job temporaire.

**Constat (point 3, cas « BLAS optimisée »).** La même exécution montre que l'image charge **OpenBLAS 0.3.20** (chemins `/usr/lib/x86_64-linux-gnu/openblas-pthread/...`), sur **Ubuntu 22.04.5**, `La_version()` = `3.10.0`. L'hypothèse de départ (Netlib chargée par défaut) est donc fausse ; la distribution de base (Ubuntu 22.04, LAPACK 3.10.0) est confirmée. Le script de plateforme a échoué en mode strict en disant ce qu'il voyait : aucune constante n'a été ajustée en silence.

**Décision du mainteneur M47 (16/10/2026)** : des deux voies du point 3, la **bascule dans le job** est retenue, comme dans `outil_USP`, et non le repli (point 10). Une étape « BLAS et LAPACK de référence », placée avant le script de plateforme, pointe par `update-alternatives` les alternatives `libblas.so.3-x86_64-linux-gnu` et `liblapack.so.3-x86_64-linux-gnu` vers les paquets Netlib d'Ubuntu, `libblas3` et `liblapack3` en version **3.10.0-2ubuntu1**. Ces paquets sont déjà présents dans l'image ; l'étape les passe à `apt-get install`, qui ne fait que confirmer leur présence, puis affiche les cibles résolues et les versions (`dpkg-query`). Le coût d'un `apt-get update` à chaque exécution, prévu au point 3, est accepté. La chaîne `image@empreinte` ne change pas : la plateforme de référence est **l'image épinglée suivie de cette bascule**. Une modification de l'étape est un changement de plateforme (point 9).

**Première exécution conforme.** Exécution 38904463401 (commit `23ac813`), job « Tests (R 4.3.3) » vert, script de plateforme en mode strict :

- R `R version 4.3.3 (2024-02-29)` ;
- BLAS `/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0` ;
- LAPACK `/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0`, `La_version()` `3.10.0` ;
- `OPENBLAS_NUM_THREADS` et `OMP_NUM_THREADS` à `1`.

Les constantes de `tests/controles/plateforme.R` (`R_ATTENDU`, `LA_VERSION_ATTENDUE`, `MOTIF_BLAS`, `MOTIF_LAPACK`) sont ainsi confirmées sans modification.

**Grandeurs consignées sans faire échouer (point 5).**

- **Processeur** : AMD EPYC 9V45 dans l'exécution 38904463401, AMD EPYC 7763 dans l'exécution 38903692466. Le modèle varie donc d'une exécution à l'autre sur le même libellé d'exécuteur. La BLAS Netlib n'a pas de noyau choisi selon le processeur, contrairement à OpenBLAS ; la réserve de « Conséquences » sur la `libm` de la glibc, qui pourrait différer au dernier bit d'un processeur à l'autre, reste en revanche **ouverte, non mesurée**.
- **`ImageOS` et `ImageVersion`** de l'hôte ne sont **pas transmises au conteneur** : le bloc les écrit vides. Pour les consigner, le job devrait les transmettre explicitement au conteneur (moyen à établir et à mesurer). C'est un point mineur, sans effet sur les résultats, laissé à la deuxième branche (workflow de régénération).
- **Java** : aucun exécutable `java` dans l'image (`Sys.which("java")` vide), ce qui confirme l'hypothèse correspondante de « Conséquences ».

Hypothèses de « Conséquences » non consignées par la présente annotation, faute de relevé rapporté : options exactes de `configure` de rocker, présence de `g++`, `gfortran` et `make`, `LANG` et `TZ`. Elles restent ouvertes. Le bloc du point 5 consigne déjà `LC_COLLATE` et le fuseau horaire ; les autres seront relevées quand elles serviront (code compilé, tri de chaînes).

**Identifiant de plateforme de référence** (point 5), fixé à cette date :

- image `rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309`, suivie de la bascule `update-alternatives` vers `libblas3` et `liblapack3` 3.10.0-2ubuntu1 ;
- `R version 4.3.3 (2024-02-29)` ;
- BLAS `/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.10.0` ;
- LAPACK `/usr/lib/x86_64-linux-gnu/lapack/liblapack.so.3.10.0`, version 3.10.0 ;
- monothread.

Les premières références de non-régression naîtront sur cette plateforme (deuxième branche) ; tout changement d'un de ces éléments relève du point 9.

**Effet sur les résultats** : aucun (aucune référence n'existe).

**Preuves.**

- *Vérifié par `architect`* : le SHA de tête de chaque exécution (`gh api repos/Gerard-Garey/outil_tables/actions/runs/<id>` : 38903692466 → `df21528`, conclusion `failure` ; 38904463401 → `23ac813`, conclusion `success`) ; le contenu du commit `1d49e17` (`git show`) ; les constantes de `tests/controles/plateforme.R`.
- *Rapporté par la session principale, non revérifié* : les valeurs lues dans les journaux des jobs (OpenBLAS 0.3.20, Ubuntu 22.04.5, chemins, processeurs, version des paquets, absence de `java`, `ImageOS` vide). Le téléchargement des journaux depuis la session de rédaction est refusé (`results-receiver.actions.githubusercontent.com`, `Forbidden`).

Issues : #8. Décision M47 (`docs/feuille-de-route.md` § 4).

## Annotation du 17 octobre 2026 — job R sans calcul numérique exempté des points 3 et 4 ; paquets TeX de l'hôte retenus pour le job « Documentation »

Rédigée par `architect` à la suite de la revue finale de la PR #12 (constat C2), d'après `.github/workflows/ci.yml` à `bc8ee13`. Le texte ci-dessus n'est pas réécrit.

**(a) Exemption des points 3 et 4 pour un job R sans calcul numérique.** Le point 3 dit le script de plateforme « exécuté en première étape de chaque job R », et le point 4 pose `OPENBLAS_NUM_THREADS=1` et `OMP_NUM_THREADS=1` « dans l'`env` de chaque job R ». Le point 7 dit pourtant que le job « Absence de Java » « n'entre pas dans la plateforme de référence ». Les deux formulations ne sont pas compatibles telles quelles. L'état réel de la CI est le suivant (*vérifié* par lecture de `ci.yml`) :

- « Tests (R 4.3.3) » applique les points 3 et 4 : les variables sont posées l. 73-74, la bascule BLAS et LAPACK (M47) est faite l. 93-104 et le script `tests/controles/plateforme.R --exiger` tourne l. 105-106, avant les batteries ;
- « Absence de Java » (l. 128-165) tourne dans la même image épinglée (l. 136-139, chaîne unique contrôlée par `tests/controles/identite_batteries.R`, sortie « OK : … chaîne d'image unique », *vérifié*). En revanche, son `env` ne porte que `TABLEXP_IMAGE` (l. 140-141), sans `OPENBLAS_NUM_THREADS` ni `OMP_NUM_THREADS`, et il n'a ni bascule BLAS ni étape de plateforme. Ses deux étapes (l. 149-150 et 155-165) exécutent `tests/controles/absence_java.R`, qui lit les métadonnées d'un instantané du CRAN (point 7). Son commentaire, l. 128-131, le dit « hors plateforme de référence ». R y charge donc l'OpenBLAS de l'image (constat de l'annotation du 16/10/2026).

**Règle consignée.** Les points 3 et 4 s'entendent de **tout job R qui exécute un calcul numérique dont le résultat est produit, comparé ou contrôlé** : batteries, régénération des références (point 8), et tout futur job qui appelle `tablexp`. Un job R qui **ne fait aucun calcul numérique** (lecture de métadonnées, contrôle de texte ou de structure) en est exempté, à trois conditions :

1. il ne produit aucun résultat ni aucune référence, et n'en compare aucun ;
2. il n'installe ni n'appelle `tablexp` ;
3. son commentaire dans `ci.yml` le dit « hors plateforme de référence ».

Raison : la BLAS et le nombre de fils n'influent que sur un calcul en virgule flottante. Pour un job qui n'en fait aucun, l'étape de plateforme coûterait un `apt-get` par exécution sans rien protéger. L'image épinglée y reste une commodité (point 7) et non une garantie. Le job « Absence de Java » remplit les trois conditions (*vérifié* par lecture de `ci.yml`, l. 149-165). Si un job exempté se met à calculer, l'exemption tombe : il reçoit les points 3 et 4 dans le même commit.

**(b) Job « Documentation » : paquets TeX de l'hôte par `apt-get`.** Le tableau du point 6 laissait ouvert le choix entre un conteneur TeX épinglé par empreinte et les paquets TeX de l'hôte par `apt-get`, renvoyé à #8, point 7. Le même renvoi figure sous « Conséquences », « Ce que l'ADR ne règle pas ». La branche a retenu **les paquets de l'hôte** (commits `052d8fc` et `b40ba3a`). Le job tourne sur `runs-on: ubuntu-24.04` sans `container:` (l. 183-189). Il installe huit paquets `texlive-*` par `sudo apt-get install --no-install-recommends` (l. 194-199), puis affiche leurs versions par `dpkg-query` et celle de `pdflatex` (l. 200-201). L'en-tête de `ci.yml` (l. 5-7) le résume.

Raisons et limite :
- le PDF n'est pas un résultat au sens de `CLAUDE.md`. Il est versionné par la session principale, et le job ne fait que contrôler qu'il se compile (P7) ;
- la version des paquets suit l'image de l'exécuteur, que GitHub met à jour sans commit (contexte, précédent d'`outil_USP`). Elle n'est pas figée, seulement **consignée** dans le journal de chaque exécution ;
- une mise à jour de TeX Live peut faire échouer la compilation sans aucun commit du dépôt. C'est un échec visible, à traiter comme une panne de l'outil et non comme un changement de résultat.

Si la stabilité du PDF devient une exigence (par exemple une empreinte du PDF), le choix se rouvre en faveur d'un conteneur TeX épinglé, par une nouvelle annotation.

**Effet sur les résultats** : aucun. L'annotation consigne l'état de la CI ; aucun job ne change.

Issues : #8, #3 ; PR #12 (revue finale, C2).

## Annotation du 19 octobre 2026 — réserve sur la `libm` (« Conséquences ») exercée sur trois modèles de processeur ; ouverte pour un exécuteur sans FMA

Rédigée par `architect` au point d'étape qui suit la fusion de la PR #18 (`2c8cce4`), d'après les journaux des jobs « Tests (R 4.3.3) » relus le 19/10/2026 (`gh api repos/Gerard-Garey/outil_tables/actions/jobs/<job>/logs`, lignes « Processeur », « Drapeaux fma / avx2 / avx512f » et « Bilan : … grandeur(s) comparée(s) »). Décision du mainteneur du 19/10/2026 (M58, Q7). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**Mesure.** Les références R1 à R6 ont été créées par l'exécution 39140635363 de `references.yml` sur un **AMD EPYC 7763** (drapeaux `fma` et `avx2`, sans `avx512f`). Les exécutions suivantes de la CI les ont recalculées et comparées, dans la même image (`rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309`), avec la même BLAS et la même LAPACK Netlib 3.10.0 :

| Exécution (job) | Commit | Processeur | `avx512f` | R1 à R6 |
|---|---|---|---|---|
| 39148101369 (117735985035) | `1019d8e` | AMD EPYC 7763 | non | 1 420 grandeurs identiques au bit près (ADR 0009, annotation du 18/10/2026, (d)) |
| 39156288666 (117760080447) | `27625d2` | AMD EPYC 9V74 | oui | 1 420 grandeurs identiques au bit près |
| 39161760255 (117776341803) | `3dd6064` | AMD EPYC 9V45 | oui | 1 420 grandeurs identiques au bit près |
| 39162270569 (117777868313) | `e03801c` | AMD EPYC 9V74 | oui | 1 420 grandeurs identiques au bit près |
| 39164433640 (117784302687) | `2c8cce4` (`main`) | AMD EPYC 7763 | non | 1 420 grandeurs identiques au bit près |

Les 1 420 grandeurs se répartissent en 234 (R1), 231 (R2), 234 (R3), 220 (R4), 234 (R5) et 267 (R6) ; aucun écart sous tolérance, aucun écart, aucune grandeur sans tolérance, aucun écart structurel. Les trois modèles portent `fma` et `avx2`.

**Ce que la mesure établit.** La réserve de « Conséquences » (« Identité au bit près entre exécuteurs non garantie ») et la mention « ouverte, non mesurée » de l'annotation du 16/10/2026 (« Grandeurs consignées sans faire échouer ») sont **exercées** : sur trois modèles de processeur, dont deux avec AVX-512, les références se retrouvent au bit près. Statut : **constat de mesure** sur cinq exécutions, pas preuve.

**Ce qu'elle n'établit pas.** La réserve porte sur le choix, par la glibc, de variantes de `exp`, `log` et `pow` selon les capacités du processeur (FMA, AVX2). Les trois modèles observés ont tous FMA et AVX2 : il est vraisemblable qu'ils emploient la même variante (*hypothèse*, source de la glibc non relue, version de la glibc de l'image non consignée). La réserve reste donc **ouverte pour un exécuteur sans FMA**, qui n'a pas été observé. Le processeur et ses drapeaux restent consignés (point 5) ; aucune règle de comparaison ni aucune tolérance ne change.

**Effet sur les résultats** : aucun. L'annotation consigne des exécutions passées.

Issues : #17 ; ADR 0009 (annotation du 19/10/2026).

## Annotation du 19 octobre 2026 (seconde) — réserve sur la `libm` exercée hors plateforme de référence : un ulp sur R4 et R5 sous Intel Xeon et glibc 2.39, cause non séparée, sans effet sur la CI ni sur les références

Rédigée par `architect-approfondi` (Fable, consultation 3/3 de la branche B4, M62, Q3) lors de la rédaction de l'ADR 0011. Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**Mesure** (script `m11.R` d'`actuary-approfondi`, remesuré par `architect` le 19/10/2026 ; *vérifié*). Environnement cloud, **hors plateforme de référence** : R 4.3.3, `tablexp` installé depuis l'arbre de `31a490d` (`R/` identique à `main` à `4f2cefe`), Intel Xeon à 2,10 GHz (drapeaux `fma`, `avx2`, `avx512f`, relevés dans `/proc/cpuinfo`), Ubuntu 24.04.5 LTS, glibc 2.39 (`ldd --version`), BLAS `/usr/lib/x86_64-linux-gnu/blas/libblas.so.3.12.0`, LAPACK `liblapack.so.3.12.0` (`La_version()` 3.12.0). Les références R1, R4 et R5 (créées sur AMD EPYC 7763, Ubuntu 22.04.5, Netlib 3.10.0, annotation précédente) ont été recalculées et comparées par `comparer_references()` :

| Plan | Grandeurs | Identiques au bit près | Écart non nul sous tolérance |
|---|---|---|---|
| R1 | 234 | 234 | aucun |
| R4 | 220 | 219 | `etapes/brut/resultat/poisson/probabilite_borne_sup_asymptotique`, 1 élément sur 1 490 (position 1409) : `0.21344982613139146` → `0.21344982613139143`, écart relatif 1,3e-16, classe 1e-12, verdict OK |
| R5 | 234 | 233 | même grandeur, 1 élément sur 149 (position 116) : `0.054734356422945107` → `0.054734356422945114`, écart relatif 1,27e-16, classe 1e-12, verdict OK |

L'empreinte des données vaut `f3519cc1b73ab0d1fcc6ad89dc6d595c` dans les trois cas ; aucun écart structurel ; verdict OK pour les trois plans. La grandeur touchée est calculée par `-expm1(-borne)` (`R/brut.R:146`, `:474`), fonction de la `libm`.

**Ce que la mesure établit.** La réserve de « Conséquences » (« Identité au bit près entre exécuteurs non garantie ») est **exercée** hors plateforme de référence : à entrée, plan et code identiques, un résultat diffère au dernier bit quand changent à la fois le fondeur du processeur (Intel au lieu d'AMD, FMA et AVX2 présents des deux côtés, AVX-512 présent ici comme sur les EPYC 9V74 et 9V45), la version de la glibc (2.39 au lieu de celle de l'image `rocker/r-ver:4.3.3`, non consignée) et la BLAS et la LAPACK (3.12.0 au lieu de 3.10.0 ; sans rôle vraisemblable pour une fonction scalaire). La **cause n'est pas séparée** : une seule de ces trois variables n'a pas été changée à la fois. Statut : constat de mesure. L'annotation précédente (même jour) reste exacte sur son périmètre : sur la plateforme de référence, cinq exécutions et trois modèles AMD donnent 1 420 grandeurs identiques au bit près.

**Conséquences.** Aucune sur la CI ni sur les références : la comparaison à tolérance (ADR 0009, classe 1e-12 pour les fonctions spéciales et la `libm`) absorbe l'écart, et le verdict est OK ; aucune règle de comparaison ni aucune tolérance ne change. Pour l'ADR 0011 (point 11) : l'**empreinte du résultat** de R4 et de R5 différerait entre la plateforme de référence et cet hôte, ce qui confirme E3.6 (« l'empreinte du résultat dépend de la plateforme ») et fixe son statut — témoin d'identité sur une même machine, jamais critère de rejeu chez un tiers (E4.6). Le constat vaut aussi pour la conséquence 2 de l'annotation du 18/10/2026 de l'ADR 0009 : une comparaison aux références exécutée hors de la plateforme de référence a le statut de constat de mesure, même sous glibc.

**Effet sur les résultats** : aucun. L'annotation consigne une mesure.

Issues : #17 ; ADR 0011 (point 11) ; ADR 0009 (annotation du 19/10/2026).

## Annotation du 20 octobre 2026 — version de la glibc de la plateforme de référence consignée par le script de plateforme (#72) : glibc 2.35, hors identifiant

Rédigée par `architect-approfondi` en fin de branche `claude/forme-exacte-suite` (PR #75, à `1acc6e8`), après le correctif rapide #72 (PR #76, commit `4bf21a3`, fusion `d2b1c3c`, fusionnée dans la branche en `1bd95ea`). Les numéros de ligne cités ici datent de `1acc6e8` ; le nom de l'objet fait foi (gabarit des ADR, convention du 20/10/2026, M77, (b)). Le texte ci-dessus, annotations comprises, n'est pas réécrit.

**(a) Ce qui change.** Trois passages disent la version de la glibc de l'image « non consignée » ou ne la nomment pas :
- l'annotation du 19/10/2026, « Ce qu'elle n'établit pas » (l. 303) : « version de la glibc de l'image non consignée » ;
- la seconde annotation du 19/10/2026, titre et « Mesure » (l. 309 et 313), qui comparent un hôte sous glibc 2.39 à la plateforme de référence sans pouvoir nommer la version de celle-ci ;
- la même annotation, « Ce que la mesure établit » (l. 323) : « 2.39 au lieu de celle de l'image `rocker/r-ver:4.3.3`, non consignée ».

Depuis #72, le script de plateforme consigne cette version parmi les grandeurs **consignées sans faire échouer** du point 5, sous le libellé « glibc (libm) » (`consignes_plateforme()` et `version_glibc()`, `tests/controles/plateforme.R` : `getconf GNU_LIBC_VERSION`, à défaut première ligne de `ldd --version`, « inconnue » hors glibc). Elle reste **hors de l'identifiant de plateforme** : `lignes_identifiant()` est inchangée, la grandeur ne va que dans `lignes_consignees()`. Elle ne déclenche donc aucune bascule et ne change ni les constantes attendues (`R_ATTENDU`, `LA_VERSION_ATTENDUE`, `MOTIF_BLAS`, `MOTIF_LAPACK`, `MOTIF_IMAGE`), ni le contrôle `--exiger`.

**(b) Mesure.** Job « Tests (R 4.3.3) » 118844105503 de l'exécution CI 39485319324, sur `54e1b99` de `claude/forme-exacte-suite` (événement `pull_request`, conclusion `success`), image `rocker/r-ver:4.3.3@sha256:732d15020af326da9e919c07f70ca32bf5d3e409220af32e0a4b6d0a89437309`, processeur AMD EPYC 9V45 : le bloc « Consigné sans contrôle » affiche `glibc (libm) : glibc 2.35`. Relevé d'`actuary`, remesuré par `architect` le 20/10/2026 (*vérifié*) :
- `gh api repos/Gerard-Garey/outil_tables/actions/jobs/118844105503` rend `head_sha` `54e1b99…`, `run_id` 39485319324, conclusion `success` ;
- le journal du job (`gh api …/jobs/118844105503/logs`) porte la ligne `glibc (libm)                  : glibc 2.35` sous « Consigné sans contrôle » ;
- les neuf lignes de son bloc « Identifiant de plateforme (ADR 0008, point 5) » sont identiques, caractère pour caractère, aux lignes `# plateforme : ` de l'en-tête des six références commitées (`tests/reference/R1.tsv` à `R6.tsv`, l. 4 à 12 ; `diff` vide pour chacune), produites par la régénération `192180c` (exécution 39435673257).

**(c) Portée.**
- **Version de la glibc à la régénération `192180c`** : 2.35, *vérifiée par construction* et non par relevé direct. La glibc fait partie du système de fichiers de l'image, que fixe son empreinte `sha256:732d…` (point 1) ; le conteneur ne tient pas sa bibliothèque C de l'hôte. Même empreinte, donc même glibc. Le relevé direct entrera dans l'en-tête des références, sous la clé `plateforme consignée`, à la prochaine régénération seulement : les en-têtes actuels n'ont pas de ligne glibc (`tests/reference/R4.tsv`, l. 13 à 20, *vérifié*).
- **Seconde annotation du 19/10/2026** : l'hôte cloud différait de la plateforme de référence par la glibc (**2.39 au lieu de 2.35**), le fondeur du processeur, et la BLAS et la LAPACK (3.12.0 au lieu de 3.10.0). Ce trio est maintenant nommé, mais la cause de l'écart d'un ulp sur R4 et R5 (`-expm1(-borne)`) reste **non séparée** : aucune exécution n'a fait varier une seule de ces variables. Le constat et ses conséquences sont inchangés.
- **Annotation du 19/10/2026 (première)** : la réserve reste ouverte pour un exécuteur sans FMA. Que les trois modèles AMD observés emploient la même variante de `exp`, `log` et `pow` reste une *hypothèse* : la version de la glibc est connue (2.35), mais sa source n'a pas été relue.
- **Hors CI** : la ligne n'apparaît que là où le script de plateforme s'exécute. La fiche de construction (`fiche$plateforme`, `assembler_fiche()`, `R/rapport.R`) ne consigne pas la bibliothèque C ; c'est l'objet de l'issue proposée N14 (`docs/feuille-de-route.md`, § 3), qui demande une décision sur `VERSION_FICHE` (ADR 0011).

**Effet sur les résultats** : aucun. Les références, les tolérances, l'identifiant de plateforme et la règle de bascule sont inchangés ; seul le journal des jobs R porte une ligne consignée de plus.

Issues : #72 (fermée par la PR #76) ; #17 ; N14 (proposée). Décision M75. ADR 0009 (en-tête des références) ; ADR 0011 (point 11, empreinte du résultat de même machine).

## Annotation du 6 décembre 2026 (décidée le 06/12/2026, M775, M776) — point 6 : job « Tests (R 4.3.3) » scindé en trois jobs parallèles sous un job agrégateur du même nom ; « Ce que l'ADR ne règle pas » : règle des filtres de chemins (#478)

Rédigée par `architect-approfondi` à l'étape (0″) de B52 (`claude/ci-mesures-rapport`, PR #482), arbre à `8fa0d83` ; numéros de ligne à `8fa0d83`, le nom de l'objet fait foi. Le texte ci-dessus, annotations comprises, n'est pas réécrit. **Statut : décidée le 06/12/2026** (D10 (a), **M775** ; D11 (a), **M776** ; D12 (a), **M777** ; *rapportées* par le handoff `e619464`, consignées par `architect` le 07/12/2026) ; rédigée « proposée » à `7d0158e`, texte inchangé hors le présent statut, le titre et la ligne des renvois. Options retenues : (b) avec l'agrégateur (règle 1, branche D11 (a) : ruleset, `.github/ruleset-main.json` et `README.md` inchangés ; la branche D11 (b) de la règle 1 est sans objet) ; (c) parallélisation et scission de `test_controles.R` ; (d) sans réduction. La décision revenait au mainteneur (D10 à D12 du § 1.55 de `docs/feuille-de-route.md`) ; l'annotation prend effet à cette date, pour ces options. Doctrine : M765 (D3 (a)) — couverture intacte d'abord ; une réduction seulement après la mesure, sur décision distincte et avis d'`actuary`.

**(a) Mesure** (chronométrages, `CONTEXT.md`, « Chronométrage » : non reproductibles, sans portée hors de leurs conditions ; aucun seuil, aucun verdict n'en dépend).

- *CI* : `Rscript tests/mesures/duree_batteries.R chrono=non executions=10`, relancé par `architect-approfondi` le 06/12/2026 à `8fa0d83` : dix exécutions terminées du job « Tests (R 4.3.3) », de 47638153590 à 47685936308. Médianes : job entier 2 302 s (étendue 2 015 à 2 858 s) ; « Batterie : tests unitaires » 668 s ; « Locale C : tests unitaires » 728 s ; « Batterie : reproductibilité » 198 s ; « Locale C : reproductibilité » 206 s ; « Locale C (installation et exécution) » 150 s ; « Batterie : concordance documentation et moteur » 88 s ; « Locale latin-1 (installation et exécution) » 73 s ; ces sept étapes font 91 % du job. Les autres étapes, relevées sur deux exécutions (47683950139 et 47647598766, `gh api …/actions/runs/<id>/jobs`) : préparation du conteneur, `actions/checkout`, bascule BLAS et LAPACK et plateforme, de 20 à 26 s ; contrôles de la liste blanche, de l'ordre des modules, des recettes, des graines et d'identité, de 9 à 12 s ; « Écriture %.17g » 30 et 41 s ; « Tables embarquées » 20 et 31 s ; son témoin d'échec 86 et 132 s. Le job « Documentation » dure de 116 à 130 s, « Absence de Java » de 30 à 40 s, « Contrôles du dépôt » de 10 à 15 s (cinq exécutions).
- *Batterie unitaire par fichier* : commit `8fa0d83` (conteneur de la session, R 4.3.3, C.UTF-8, à `9bd8077`) : 48 fichiers, 1 074,6 s ; `tests/unitaires/test_controles.R` 545,1 s (50,7 %) ; les trois fichiers les plus longs, 61,2 %. Par section de `test_controles.R` : voir (c).
- *Conséquence* : en exécution séquentielle, la batterie unitaire et la reproductibilité, passées deux fois (C.UTF-8 et C), font 1 800 s sur 2 302 (médianes). Une parallélisation par fichier ne descend pas sous la durée du plus long fichier.

**(b) Point 6 : scission du job, couverture intacte (option F478 (i)).** Le job `tests:` (`.github/workflows/ci.yml:73`, nom « Tests (R 4.3.3) ») devient quatre jobs ; aucune étape n'est retirée, aucune condition ajoutée :

| Clé (indicative) | Nom (indicatif) | Étapes | Durée attendue (*hypothèse* : somme des médianes de (a)) |
|---|---|---|---|
| `tests` | « Batteries (R 4.3.3, C.UTF-8) » | bascule BLAS et LAPACK, plateforme en mode strict, les trois « Batterie : » dans l'ordre de `CLAUDE.md`, liste blanche, ordre des modules, recettes, graines, identité des batteries | environ 990 s |
| `tests_locale_c` | « Batteries (R 4.3.3, locale C) » | bascule, plateforme, « Locale C : tests unitaires », « Locale C : reproductibilité » | environ 960 s |
| `tests_locales` | « Locales et écritures (R 4.3.3) » | bascule, plateforme, « Locale C (installation et exécution) », « Locale latin-1 », « Écriture %.17g », « Tables embarquées » et son témoin | environ 410 s |
| `tests_requis` | **« Tests (R 4.3.3) »** | agrégateur : aucune étape R ; échoue si l'un des trois jobs n'a pas la conclusion `success` | quelques secondes |

Règles :

1. **Contrôle requis inchangé** (si D11 (a)) : le ruleset de `main` garde ses quatre `context` (`.github/ruleset-main.json`), dont « Tests (R 4.3.3) », porté par l'agrégateur ; `README.md` (« Sécurité du dépôt ») est inchangé ; aucune action du mainteneur sur le ruleset. Si D11 (b) : pas d'agrégateur ; le job `tests` garde le nom « Tests (R 4.3.3) », les deux autres s'ajoutent au ruleset par leur nom exact (six `context`) ; le mainteneur applique le ruleset (`README.md`, « Mise à jour du ruleset ») **juste après** la fusion, jamais avant (avant, une PR sans les nouveaux jobs attendrait un contrôle absent ; entre la fusion et l'application, les deux nouveaux jobs ne sont pas bloquants).
2. **Agrégateur** : `needs:` nomme tous les jobs de `ci.yml` qui exécutent la bascule BLAS et LAPACK ; condition `if: ${{ always() }}` au niveau du job — et non `!cancelled()` : un job sauté par sa condition est compté comme réussi par un contrôle requis (*hypothèse* : documentation de GitHub, extrait `skipped-job-status-checks-passing` du dépôt `github/docs` trouvé par la recherche de code de l'API, contenu non lu, `docs.github.com` hors du réseau de la session ; à mesurer à la mise en œuvre par une exécution annulée à la main) ; une étape unique échoue si une conclusion `needs.<job>.result` diffère de `success` (`failure`, `cancelled`, `skipped`). Aucun `continue-on-error`.
3. **Plateforme** : chacun des trois jobs R exécute un calcul numérique ; il reçoit donc les points 3 et 4 (annotation du 17/10/2026, (a)) : même image `@empreinte` et `TABLEXP_IMAGE`, `OPENBLAS_NUM_THREADS` et `OMP_NUM_THREADS` à `"1"`, bascule BLAS et LAPACK identique ligne pour ligne à celle de `tests`, plateforme en mode strict en deuxième étape, `if: ${{ !cancelled() }}` sur les étapes suivantes.
4. **Contrôle mécanique** (principe 7 des workflows) : `tests/controles/identite_batteries.R` (constante `JOB_TESTS`, `:59`) est étendu, dans un commit `tests:`, aux règles 2 et 3 : agrégateur présent, nommé « Tests (R 4.3.3) », sous `if: ${{ always() }}`, `needs:` égal à l'ensemble des jobs munis de la bascule ; chaque job R muni de la bascule, de la plateforme en mode strict et des deux variables monothread ; un témoin d'échec par règle dans `tests/unitaires/test_controles.R`. Les trois « Batterie : » restent dans le seul job `tests` : la liste de `CLAUDE.md` (« Commandes ») et `BATTERIES` (`.claude/workflows/circuit-technique.js:50`) sont inchangées, la comparaison de la bascule avec `.github/workflows/references.yml` aussi.
5. **Délais** : `timeout-minutes` par job, fixé par `coder` sur les chronométrages de (a) avec une marge d'au moins deux, cité par renvoi à la clé (`b667c00`).

**(c) Parallélisation de la batterie unitaire (option F478 (ii)) et scission de `test_controles.R`.** Sans changement des commandes des batteries, `tests/test_unitaires.R` peut exécuter les fichiers de `tests/unitaires/` en sous-processus parallèles (`parallel::mclapply`, R de base, priorité `base`), chaque fichier dans son environnement, avec affichage dans l'ordre alphabétique, décompte, bilan et code de sortie identiques au mode séquentiel ; mode séquentiel hors POSIX (poste Windows) et sur demande. C'est un changement du harnais : ADR 0007, point 11.1, annotation proposée du même jour. Le gain est borné par le plus long fichier : `test_controles.R`, scindé par sections en fichiers `test_controles_*.R` (assertions et noms inchangés). Chronométrage par section : relevé partiel (un passage, deux dernières sections — contrôle 8 et commits d'une empreinte — non relevées au rendu) : sections « dépôt » (liste blanche à plateforme, treize sections) 267 s, dont graines 81 s et recettes 60 s ; sections « concordance » relevées 266 s, dont la première 210 s (47 assertions, une cinquantaine d'appels du script de concordance en sous-processus) ; une coupe en deux fichiers à la frontière « concordance » donne deux moitiés comparables, la section « concordance » restant le plus long bloc indivisible sans redécoupage interne (conteneur de la session, R 4.3.3, `C.UTF-8`, à `8fa0d83`, script hors dépôt, chronométrage).

**(d) « Ce que l'ADR ne règle pas » : filtres de chemins et réductions (option F478 (iii)).** Le tiret « d'éventuels filtres de chemins sur les jobs ; un job requis sauté doit alors l'être à coup sûr à raison » est précisé, sans être tranché en faveur d'un filtre :

1. **aucun filtre au déclencheur** de `ci.yml` (`paths`, `paths-ignore`, `branches-ignore` sur `pull_request`) : un workflow non déclenché laisse ses contrôles requis en attente et bloque la PR (*hypothèse*, même source que (b) 2) ;
2. une réduction ne se pose qu'au niveau d'un job ou d'une étape non « Batterie : », par `if:`, après la mesure, sur décision distincte du mainteneur et avis d'`actuary` (M765) ; elle nomme l'ensemble des chemins qui la déclenchent, prouvé suffisant (la concordance lit `docs/latex/`, le contrôle d'identité lit `CLAUDE.md` et `.claude/workflows/`) ;
3. **aucune réduction n'est proposée** : après (b), les étapes de locale tournent en parallèle des batteries C.UTF-8 ; les sauter sur une PR ne raccourcit pas la durée murale (le job le plus long reste celui des batteries C.UTF-8) et ne réduit que la couverture. La question ne se rouvre que sur un chronométrage qui montre qu'un job réductible est devenu le plus long.

Le tiret « la reproductibilité sous `parallel` (bootstrap, Q31) » vise le calcul du moteur : il n'est pas réglé par (c), qui ne parallélise que le lancement des fichiers de tests, sans rien changer au calcul de chacun.

**(e) Options écartées.**

- *Un job par locale avec stratégie `matrix`* : les noms de job deviennent « Tests (R 4.3.3) (C) »… ; même effet que (b), noms moins lisibles, ruleset touché à chaque changement de la matrice.
- *Batterie unitaire répartie entre jobs par listes de fichiers* : la commande de la batterie change (`CLAUDE.md`, « Commandes » ; ADR 0007, point 11.1 ; contrôle d'identité), le bilan est coupé en deux décomptes ; (c) obtient le gain sans toucher la commande.
- *Bibliothèque `tablexp` installée une fois et partagée entre jobs* (artefact) : l'installation coûte de l'ordre de 12 s (chronométrage, conteneur de la session, `R CMD INSTALL --no-docs`, 06/12/2026) ; le gain ne paie pas un artefact de plus et une dépendance entre jobs.
- *Exécuteurs plus grands* : payants ; hors de la politique du dépôt (*hypothèse*, non vérifiée).
- *Réductions d'emblée* (F478 (iii) ; D3 (b), non retenue par M765) : voir (d) 3.

**(f) Conséquences.**

- *Fichiers* : `.github/workflows/ci.yml` (commit `repo:`) ; `tests/controles/identite_batteries.R` et `tests/unitaires/test_controles.R` (commit `tests:`) ; si (c) : `tests/test_unitaires.R`, `tests/harnais.R` s'il y a lieu, `tests/unitaires/test_harnais.R` (témoins du lanceur), fichiers issus de `test_controles.R` (commits `tests:`) ; `.github/ruleset-main.json` et `README.md` seulement si D11 (b). `CLAUDE.md` et `.claude/workflows/circuit-technique.js` inchangés : aucune commande de batterie ne change.
- *Effet sur les résultats* : aucun ; aucune référence, aucun calcul du moteur touché ; batteries, décomptes et étapes identiques (critères de la fiche de B52, § 1.55).
- *Durée murale attendue* (*hypothèse*, à mesurer sur deux exécutions avant et deux après, sur une PR qui touche `R/`) : (b) seule, environ 16 à 17 min en médiane (borne haute vers 21 min sur un exécuteur lent, rapport 2 858 / 2 302 de (a)) ; (b) et (c), voir (c).
- *Reste ouvert* : nombre de processeurs de l'exécuteur (`nproc`, à consigner à la mise en œuvre ; 4 supposés) ; comportement des contrôles requis pour un job sauté ou annulé (à mesurer, (b) 2).

Issues : #478 ; #474 (délai de 60 min, `8b844fe`) ; #170 (D12 (a), M777). Décisions M757, M763 à M765, M775 à M777. ADR 0007 (annotation du même jour, point 11.1, décidée par M775) ; ADR 0012 (annotation du même jour, chronométrage).

*Constat de mise en œuvre du 7 décembre 2026 (fin de B52, `architect`, sur `e25a3d7`) — annotation du 06/12/2026, point 6.* Le texte ci-dessus n'est pas réécrit. (b) livré par `4239738` et `f2ee3c7` (agrégateur `tests_requis` « Tests (R 4.3.3) », ruleset inchangé, M776) ; (c) par `6d49505` et `0bfd986`. *Reste ouvert* soldé en deux points : `nproc` de l'exécuteur — 4 fils employés par le lanceur (*vérifié*, journal de l'exécution 47840159591) ; comportement d'une exécution annulée — **mesuré de fait** : exécution 47842781907 (`b2fb29f`) annulée par `concurrency`, trois jobs R `cancelled`, agrégateur `failure`, « cancelled au lieu de success » trois fois (*vérifié*, `gh api` et journal du job 146714535794) ; l'hypothèse de (b) 2 est confirmée pour l'annulation ; le cas d'un job sauté reste non mesuré. Durée murale (chronométrage) : 1 988 à 2 906 s avant (`bdccdae`, `9bd8077`, `7d0158e`, `e619464`), 578 à 849 s après le lanceur parallèle (`6d49505` à `f1287a9`), *vérifié*, `gh api …/runs/<id>/jobs`. **Règle 5, lecture retenue** : la marge d'au moins deux se lit sur le maximum mesuré de chaque job depuis la scission, non sur la médiane de (a), estimation antérieure ; maxima 898, 1 020 et 518 s pour des délais de 40, 40 et 20 min, marges 2,67, 2,35 et 2,32 ; un maximum au-delà de la moitié du délai appelle un commit `repo:` qui le relève. Issue : #478.
