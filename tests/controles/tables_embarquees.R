# -----------------------------------------------------------------------------
#  tests/controles/tables_embarquees.R : tables embarquées, fichiers de
#  provenance et contre-vérification (issue #263 ; ADR 0018, points 2, 3, 5
#  et 6 ; ADR 0011, annotation du 05/11/2026, (d) ; M447 ; formats 2 et 3,
#  ADR 0019, point 7.5, #272 et #273)
#
#  Installe l'arbre `racine` dans une bibliothèque temporaire (sous une locale
#  UTF-8), puis vérifie, pour chaque table déclarée
#  (DECLARATIONS_TABLES_EMBARQUEES, R/donnees.R) :
#    (a) complétude : fichier de table et fichier de provenance présents ;
#        aucun fichier de inst/extdata/tables/ ni de
#        tests/contre_verification/tables/ qui ne soit rattaché à une table
#        déclarée (relevé <identifiant>.<nature>.csv, nature transcription_b,
#        seconde_source, seconde_source_<pièce>, couche_texte ou, au format
#        2, comparaison_acte, cité par sa provenance ; script cité dans un
#        champ Empreintes-fichiers) ;
#    (b) format du fichier de table et des relevés, celui de la déclaration
#        (colonne format), sur les octets : ASCII, LF, fin de ligne finale ;
#        format 1 (ADR 0018, point 2.2) : en-tête age,lx, entiers en chiffres
#        seuls, âges croissants et consécutifs, au plus .Machine$integer.max ;
#        format 2 (ADR 0019, point 5.2) : en-tête age,<g_1>,…,<g_n>,
#        générations et âges croissants et consécutifs, au plus
#        .Machine$integer.max, une cellule par génération, l_x entier en chiffres
#        seuls ou « - », au moins une valeur par ligne et par génération ;
#        forme du
#        fichier de provenance (point 3.1 : UTF-8 valide sans BOM, LF, aucune
#        ligne vide, un seul enregistrement, premier champ Format, chaque
#        champ une seule fois, champs requis présents, aucun champ
#        inconnu, aucun champ présent vide), sur les lignes (read.dcf()
#        fusionne les doublons sans message) ;
#        Nom, Fichier, Sexe (première ligne), Forme-origine égaux à la
#        déclaration ; chemins des relevés conformes ; Visa daté ; champs
#        propres au format 2 (ADR 0019, point 7.1) : Generations requis
#        (prose : générations transcrites, règle des premier et dernier âges
#        à valeur, lignes imprimées sans valeur non transcrites, condition 2
#        du visa d'actuary de la question 5) ; groupe Comparaison-acte[-methode|
#        -releve|-ecarts] complet (point 7.3) ; ces champs sont inconnus au
#        format 1 ; Identite-regle et Identite-ecarts requis et non vides
#        (« aucun » admis) pour la seule table d'identifiant
#        table_unique_2024 au format 2, Identite-ecarts de la forme « aucun »
#        ou une ligne « <âge>,<génération>,<cellule>,<cellule> » par écart, sans
#        doublon (écart (b), que (h) s'exécute ou non), inconnus partout ailleurs, et tenant
#        lieu pour elle seule du groupe Seconde-source* (M486 ; ADR 0018,
#        point 3.2, et ADR 0019, point 7.1, annotations du 15/11/2026 ;
#        champs_attendus()) : la substitution suit l'identifiant, jamais la
#        présence des champs, et n'est acquise qu'avec (h) satisfait ;
#    (c) identité des fichiers : SHA-256 (outil sha256sum ; son absence est
#        un échec) de chaque chemin d'Empreintes-fichiers égal à la valeur
#        écrite ; fichier de table et relevés cités présents dans le champ ;
#    (d) identité moteur : table_embarquee(nom) rend un objet dont
#        l'empreinte, lue dans tables_embarquees(), égale Empreinte-table
#        (sous Representation), ou lève le refus de motif Refus-attendu dont
#        les paires d'âges (details$ages, âge suivant) égalent Refus-paires,
#        écrites <âge>-<âge suivant> au format 1, <génération>:<âge>-<âge
#        suivant> au format 2 (details$generations) ;
#    (e) contre-vérification : fichier de table et transcription_b
#        identiques ligne à ligne ; écarts aux secondes sources et à la
#        couche texte égaux, dans les deux sens, aux écarts déclarés (point
#        5.4 : « aucun » ou une ligne par écart, côté vide si la ligne ou la
#        cellule manque : <âge>,<l_x table>,<l_x relevé> au format 1 ;
#        <âge>,<génération>,<cellule table>,<cellule relevé> au format 2,
#        ADR 0019, point 7.2) ; au format 2, comparaison à l'acte aux mêmes
#        conditions qu'une seconde source (point 7.3) ;
#    (f) catalogue : tables_embarquees() a une ligne par table déclarée, dans
#        l'ordre, sexe et source de la déclaration, axe_temporel du format
#        déclaré (1 : NA, 2 : « generation » ; ADR 0018, point 8.1 ; #286),
#        états conformes à (d) ;
#    (g) installation (point 1.5) : R CMD build de l'arbre, installation de
#        l'archive sous LC_ALL=C et sous une locale UTF-8, catalogue identique
#        à celui de (f) et tables accessibles après suppression du dossier
#        extdata de la bibliothèque (aucun fichier lu à l'exécution) ;
#    (h) identité de la table unique 2024 (ADR 0019, point 7.4 ; M464, M486 ;
#        spécification d'actuary-approfondi de l'étape (0')(b) de B23), si et
#        seulement si table_unique_2024 est déclarée (sans objet sinon) ; échec
#        si TGH05 ou TGF05 n'est pas déclarée au format 2, si le fichier de
#        provenance de l'une des trois tables est absent ((h) non exécuté), si
#        l'un des trois fichiers est illisible au format 2 (h1), si les
#        domaines (générations, âges) diffèrent (h2), si une cellule porte « - » dans TGF05 et une
#        valeur dans TGH05 (h3), si une cellule de A2 (âge 117, générations
#        1955 à 1965) est hors de la grille ou sans valeur dans l'une des
#        trois grilles (h4) ; cellule calculée, sur les chaînes : « - » si
#        « - » dans les deux sources, sinon s %/% 5 + (s %% 5 >= 3), s = 3 H +
#        2 F, un « - » d'une seule source comptant pour 0 (convention du
#        producteur constatée par l'identité, propre à ce script) ; cellules
#        en écart égales, dans les deux sens, à Identite-ecarts
#        (« <âge>,<génération>,<cellule table unique>,<cellule calculée> ») ;
#        décomptes imprimés : catégories, pouvoir discriminant de l'arrondi et
#        de la convention « - » = 0, cellules de A2.
#  Décalages d'âge (DECLARATIONS_DECALAGES_EMBARQUES ; format 3, ADR 0019,
#  points 6 et 7 ; spécification d'actuary de #273, § 5.9), mêmes contrôles :
#    (a) fichiers de décalages et de provenance présents ; identifiants
#        uniques entre tables et décalages ; relevés rattachés ;
#    (b) format 3 sur les octets (en-tête age_min,age_max,decalage, ligne
#        de bande, entiers au plus .Machine$integer.max, age_min strictement
#        croissant ; un relevé peut répéter une ligne imprimée deux fois) ;
#        provenance : Table et Bandes à la place de Sexe, Forme-origine et
#        Ages, Representation et Empreinte-decalages requis, groupe
#        Comparaison-acte facultatif et complet ; Nom, Fichier et Table
#        égaux à la déclaration, Table nommant une table déclarée ;
#    (c) identité des fichiers, comme pour une table ;
#    (d) empreinte lue dans decalages_embarques(), la même sur toutes les
#        bandes, égale à Empreinte-decalages ; bandes rendues égales aux
#        lignes du fichier ;
#    (e) transcription_b identique ligne à ligne ; autres relevés comparés
#        en multiensembles de lignes, écarts déclarés « <ligne du
#        fichier>;<ligne du relevé> », un côté vide quand la ligne n'existe
#        que d'un côté, égaux de chaque côté aux écarts constatés ;
#    (f) decalages_embarques() : objets dans l'ordre de la déclaration,
#        table et source de la déclaration ;
#    (g) decalages_embarques() identique après installation de l'archive et
#        suppression d'extdata, sous les deux locales.
#
#  Témoin (--temoin, ADR 0018, point 6.2 ; ADR 0019, point 7.5) : copie de
#  l'arbre munie de quatre tables d'essai déclarées, deux au format 1 et deux
#  au format 2 (chaque fois l'une admise, l'autre refusée par le moteur,
#  champ Refus-attendu), contrôlée une première fois (succès attendu, mesure
#  (g) comprise : elle porte sur ces tables même si le catalogue est vide ;
#  la ligne de décomptes de (h), somme égale au nombre de cellules de la
#  grille de la table unique, et la ligne « n écart(s), égaux aux écarts
#  déclarés », n tiré d'Identite-ecarts, sont exigées si la table unique est
#  déclarée, la ligne « sans objet » sinon),
#  puis une seconde fois après qu'un l_x de la première table admise a été
#  changé d'une unité : échec attendu, avec des écarts sur (c), (d) et (e) ;
#  enfin, ce l_x rétabli, une troisième fois après que les paires attendues
#  de la table d'essai refusée (Refus-paires) ont été changées : échec
#  attendu, avec un écart (d) sur cette table (un refus autre que celui que
#  déclare la provenance n'est pas admis) ; puis de même pour les essais au
#  format 2 : une cellule de l'essai admis changée d'une unité (écarts sur
#  (c), (d) et (e)), puis, rétablie, les paires attendues de l'essai refusé
#  changées (écart (d) seul) ; enfin, des décalages d'essai au format 3 (nom
#  non ASCII, seconde source à la borne basse différente et à la ligne en
#  double, déclarées en écart) : un décalage changé d'une unité (écarts sur
#  (c), (d) et (e)) ; puis, ce décalage rétabli, cinq champs de provenance
#  vidés, Ages et Controle-lecture-ecarts (essai admis du format 1),
#  Generations et Comparaison-acte-ecarts (essai admis du format 2),
#  Seconde-source-essai-ecarts (décalages d'essai du format 3) : cinq écarts
#  (b) « champ vide », nom du champ dans le motif, plus trois écarts (e) des
#  décalages d'essai (le champ vide se lit comme aucun écart déclaré), et
#  aucun autre (#284) ; enfin, les tables d'essai admises des formats 1 et 2
#  réécrites sur trois âges consécutifs dont le dernier dépasse
#  .Machine$integer.max, puis les tables d'essai refusées sur un âge hors de la
#  suite et au-delà de la borne : écart (b) à la borne du moteur, prioritaire
#  sur la suite (#283) ; puis, ces tables rétablies, un écart fictif
#  (60,1950,1,2) écrit dans Identite-ecarts de la table unique (si elle est
#  déclarée) : un seul écart, « (h) écart 60,1950,1,2 déclaré
#  (Identite-ecarts), non constaté » ; puis le même écart écrit deux fois :
#  un écart (b) (déclaré plus d'une fois), puis l'écart (h) ; enfin, dans le
#  processus du témoin,
#  le contrôle (h) sur des grilles forgées (aucune table d'essai ne porte
#  l'identifiant de la table unique ; lignes ECART réécrites « (écart
#  attendu) ») : identité exacte admise ; cellule changée, écart déclaré non
#  constaté, écart déclaré deux fois (b), ligne déclarée mal formée (b), champ
#  absent sans doublon de l'écart (b) en (h), « - »
#  de TGF05 seul (h3), table unique privée de sa dernière ligne ou munie d'un
#  âge de plus (h2), table unique déclarée sans l'une des sources ou avec une
#  source sans format déclaré, source sans fichier de provenance, source
#  illisible (h1), cellule de A2 hors de la grille, ou à « - » dans TGH05
#  seule, dans TGF05 seule, dans la table unique seule, dans les trois (h4)
#  détectés ; et les champs attendus de (b) : Identite-* sur
#  une table d'essai, champs inconnus ; table unique sans Identite-* ni
#  Seconde-source*, écart (b) ; avec Identite-* sans Seconde-source*, admise ;
#  enfin, defaut_ages() : des fichiers dont l'âge en défaut a six chiffres
#  citent cet âge en chiffres (« 200000 », non « 2e+05 »), aux formats 1 et 2.
#  Les essais
#  portent les groupes facultatifs Controle-lecture-*
#  (format 1) et Comparaison-acte-* (format 2), relevé copie de la table,
#  écarts « aucun ».
#
#  Usage : Rscript tests/controles/tables_embarquees.R [--sans-installation] [racine]
#          Rscript tests/controles/tables_embarquees.R --temoin [racine]
#  Code de sortie 1 en cas d'écart (lignes « ECART (x) » sur la sortie
#  standard, ligne ::error sur la CI). Fonctions de R de base, outil
#  sha256sum du système.
# -----------------------------------------------------------------------------

for (e_ in parse(encoding = "UTF-8", keep.source = FALSE, file = local({
  controle_ <- "tables_embarquees.R"
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)[1L]
  d <- c(if (!is.na(f)) c(dirname(f), file.path(dirname(f), "controles")), file.path("tests", "controles"))
  d <- d[file.exists(file.path(d, controle_))]
  if (!length(d) || !file.exists(file.path(d[1L], "orchestration_locale.R")))
    stop("orchestration_locale.R introuvable à côté de ", controle_)
  file.path(d[1L], "orchestration_locale.R")
}))) eval(e_, environment())
rm(e_)

LOCALES_UTF8 <- c("C.UTF-8", "C.utf8", "en_US.UTF-8")  # comme tests/harnais.R
DOSSIER_TABLES <- "inst/extdata/tables"
DOSSIER_RELEVES <- "tests/contre_verification/tables"
MOTIF_LIGNE <- "^(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14})$"
MOTIF_ENTIER <- "^(0|[1-9][0-9]{0,14})$"
MOTIF_CELLULE <- "^(0|[1-9][0-9]{0,14}|-)$"
# Ligne d'Identite-ecarts : <âge>,<génération>,<cellule table unique>,<cellule calculée>.
MOTIF_ECART_IDENTITE <- "^(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14}|-),(0|[1-9][0-9]{0,14}|-)$"
MOTIF_PIECE <- "[a-z0-9]+"
SUFFIXES_GROUPE <- c("-methode", "-releve", "-ecarts")

# Champs du fichier de provenance (ADR 0018, point 3.2). Les champs de
# seconde source se déclinent par pièce : Seconde-source-<pièce>[-methode|
# -releve|-ecarts], relevé <identifiant>.seconde_source_<pièce>.csv ; sans
# pièce, Seconde-source[-methode|-releve|-ecarts], relevé
# <identifiant>.seconde_source.csv (M447, note 2).
CHAMPS_REQUIS <- c("Format", "Nom", "Fichier", "Sexe", "Forme-origine", "Intitule", "Ages", "Homologation",
                   "Porteurs-usages", "Source", "Source-nature", "Source-URL", "Source-consultation", "Source-licence",
                   "Source-pages", "Transcription-methode", "Transcription-date", "Transcription-B-releve",
                   "Transcription-B-methode", "Controles-coherence", "Ecarts-signales", "Empreintes-fichiers",
                   "Empreintes-hors-depot", "Visa")
CHAMPS_FACULTATIFS <- c("Controle-lecture-releve", "Controle-lecture-ecarts", "Controle-lecture-methode", "Historique",
                        "Representation", "Empreinte-table", "Refus-attendu", "Refus-paires")
FORMAT_PROVENANCE <- "tablexp provenance 1"
# Champs propres au format 2 (ADR 0019, point 7.1) : Generations requis ;
# groupe de la comparaison à l'acte facultatif, complet. Identite-regle et
# Identite-ecarts (champ M) : requis pour la seule table unique 2024 au format
# 2, que contrôle (h), inconnus ailleurs (un champ lu par machine contrôlé
# sur aucune table donnerait une fausse assurance ; M486 ; champs_attendus()).
CHAMPS_FORMAT2_REQUIS <- "Generations"
CHAMPS_COMPARAISON_ACTE <- c("Comparaison-acte", "Comparaison-acte-methode", "Comparaison-acte-releve",
                             "Comparaison-acte-ecarts")
CHAMPS_IDENTITE <- c("Identite-regle", "Identite-ecarts")
# Contrôle (h) : identifiants de la table unique 2024 et de ses deux sources
# (ADR 0019, point 8.1). Cellules de A2 : coordonnées codées en dur (TGF05,
# ligne 117, générations 1955 à 1965 ; M466 et champ Ecarts-signales de
# inst/extdata/tables/tgf05.provenance.dcf) ; chacune doit être dans la
# grille et porter une valeur dans les trois grilles (h4).
IDENTITE_TABLE_UNIQUE <- c(unique = "table_unique_2024", h = "tgh05", f = "tgf05")
CELLULES_A2 <- data.frame(age = 117, generation = 1955:1965)
MOTIF_VISA <- "^[0-9]{4}-[0-9]{2}-[0-9]{2}, mainteneur, [^ ].*$"
# Format 3 (ADR 0019, points 6.2 et 7.1 ; spécification d'actuary de #273,
# § 2 et § 5.8) : en-tête et ligne de bande ; champs du fichier de
# provenance des décalages : Table et Bandes remplacent Sexe, Forme-origine
# et Ages ; Representation et Empreinte-decalages remplacent Empreinte-table
# (aucun état refusé : ni Refus-attendu, ni Refus-paires) ; groupe
# Comparaison-acte facultatif, complet.
EN_TETE_BANDES <- "age_min,age_max,decalage"
MOTIF_BANDE <- "^(0|[1-9][0-9]{0,14}),(0|[1-9][0-9]{0,14})?,(0|-?[1-9][0-9]{0,14})$"
REPRESENTATION_DECALAGES <- "tablexp decalages 1"
CHAMPS_REQUIS_DECALAGES <- c(setdiff(CHAMPS_REQUIS, c("Sexe", "Forme-origine", "Ages")), "Table", "Bandes",
                             "Representation", "Empreinte-decalages")
CHAMPS_FACULTATIFS_DECALAGES <- c("Controle-lecture-releve", "Controle-lecture-ecarts", "Controle-lecture-methode",
                                  "Historique", CHAMPS_COMPARAISON_ACTE)

ecarts <- character(0)
ecart <- function(section, texte) {
  ecarts <<- c(ecarts, sprintf("(%s) %s", section, texte))
  cat(sprintf("  ECART (%s) %s\n", section, texte))
}

# Première locale UTF-8 disponible (sondée, comme tests/harnais.R).
locale_utf8 <- function() {
  ancienne <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ancienne))
  for (l in LOCALES_UTF8) if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", l)))) return(l)
  NA_character_
}
environnement_locale <- function(locale) c(LC_ALL = locale, LANG = locale, LC_CTYPE = locale)

# SHA-256 des fichiers `chemins` (relatifs à `racine`) par l'outil sha256sum ;
# NA pour un fichier absent ; NULL si l'outil manque.
sha256 <- function(racine, chemins) {
  outil <- Sys.which("sha256sum")
  if (!nzchar(outil)) return(NULL)
  r <- rep(NA_character_, length(chemins))
  presents <- file.exists(file.path(racine, chemins))
  if (any(presents)) {
    s <- suppressWarnings(system2(outil, shQuote(file.path(racine, chemins[presents])), stdout = TRUE, stderr = TRUE))
    r[presents] <- substr(s, 1L, 64L)
  }
  r
}

# Défaut de la suite des âges d'un fichier de table (formats 1 et 2) : `age`,
# les âges des lignes de valeurs (double), `texte`, les mêmes âges tels
# qu'écrits dans le fichier (cités tels quels : un double se formaterait en
# notation scientifique, « 1e+05 » pour 100000). Âge au plus
# .Machine$integer.max (borne d'analyser_table_format1() et de
# analyser_table_format2(), R/donnees.R), suite croissante et consécutive ;
# première ligne en défaut, raison propre pour la borne, qui l'emporte sur la
# suite. Le numéro de ligne compte l'en-tête. NULL sans défaut.
defaut_ages <- function(age, texte) {
  k <- which(age != age[1L] + seq_along(age) - 1L | age > .Machine$integer.max)
  if (!length(k)) return(NULL)
  k <- k[1L]
  if (age[k] > .Machine$integer.max)
    sprintf("ligne %d : âge %s supérieur au plus grand entier du moteur (%d)", k + 1L, texte[k], .Machine$integer.max)
  else sprintf("ligne %d : âge %s hors de la suite croissante et consécutive", k + 1L, texte[k])
}

# Format `format` (1 ou 2, celui de la déclaration) d'un fichier de table ou
# d'un relevé, sur les octets. Rend list(defaut = texte ou NULL, lignes, ...) :
# format 1 (ADR 0018, point 2.2) : age, lx ; format 2 (ADR 0019, point 5.2) :
# cellules, data.frame (age, generation, cellule) de toutes les cellules de la
# grille, « - » compris, par âge puis génération. Découpage d'une ligne du
# format 2 par strsplit(paste0(x, ",."), ...) puis retrait du dernier
# morceau : une cellule vide finale est gardée, puis refusée.
lire_format <- function(chemin, format) {
  defaut <- function(t) list(defaut = t)
  if (!(identical(format, 1L) || identical(format, 2L)))
    return(defaut(sprintf("format déclaré « %s » au lieu de 1 ou 2", paste(format, collapse = ", "))))
  a <- lignes_ascii(chemin)
  if (!is.null(a$defaut)) return(a)
  l <- a$lignes
  if (identical(format, 2L)) return(lire_grille(l))
  if (!identical(l[1L], "age,lx")) return(defaut(sprintf("en-tête « %s » au lieu de « age,lx »", l[1L])))
  if (length(l) < 2L) return(defaut("aucune ligne de valeurs"))
  corps <- l[-1L]
  k <- which(!grepl(MOTIF_LIGNE, corps))
  if (length(k)) return(defaut(sprintf("ligne %d « %s » mal formée", k[1L] + 1L, corps[k[1L]])))
  age <- as.double(sub(",.*$", "", corps)); lx <- as.double(sub("^.*,", "", corps))
  d <- defaut_ages(age, sub(",.*$", "", corps))
  if (!is.null(d)) return(defaut(d))
  list(defaut = NULL, age = age, lx = lx, lignes = l)
}

# Octets communs aux trois formats (ADR 0018, point 2.2) : fichier non vide,
# ASCII imprimable et LF, fin de ligne finale. Rend list(defaut = texte ou
# NULL, lignes).
lignes_ascii <- function(chemin) {
  o <- readBin(chemin, "raw", file.info(chemin)$size)
  defaut <- function(t) list(defaut = t)
  if (!length(o)) return(defaut("fichier vide"))
  if (any(o > as.raw(0x7e) | (o < as.raw(0x20) & o != as.raw(0x0a)))) return(defaut("octet hors ASCII imprimable et LF (BOM, CR, tabulation...)"))
  if (o[length(o)] != as.raw(0x0a)) return(defaut("pas de fin de ligne après la dernière ligne"))
  list(defaut = NULL, lignes = strsplit(rawToChar(o), "\n", fixed = TRUE)[[1L]])
}

# Format 3 (ADR 0019, point 6.2 ; spécification d'actuary de #273, § 2) d'un
# fichier de décalages ou d'un relevé, sur les octets : en-tête
# age_min,age_max,decalage, au moins une bande, chaque ligne conforme à
# MOTIF_BANDE, entiers au plus .Machine$integer.max en valeur absolue ; pour
# le fichier de décalages seul (releve = FALSE), age_min strictement
# croissant (règles d'analyser_decalages_format3(), R/donnees.R). Un relevé
# reproduit une ligne par ligne imprimée, doublon compris (§ 5.4) : ni ordre
# ni unicité n'y sont exigés. La structure des bandes (bande ouverte,
# contiguïté) est l'affaire du constructeur, contrôlée en (d). Rend
# list(defaut, lignes, bandes = lignes de bande).
lire_bandes <- function(chemin, releve = FALSE) {
  defaut <- function(t) list(defaut = t)
  a <- lignes_ascii(chemin)
  if (!is.null(a$defaut)) return(a)
  l <- a$lignes
  if (!identical(l[1L], EN_TETE_BANDES)) return(defaut(sprintf("en-tête « %s » au lieu de « %s »", l[1L], EN_TETE_BANDES)))
  if (length(l) < 2L) return(defaut("aucune bande"))
  corps <- l[-1L]
  k <- which(!grepl(MOTIF_BANDE, corps))
  if (length(k)) return(defaut(sprintf("ligne %d « %s » mal formée", k[1L] + 1L, corps[k[1L]])))
  v <- lapply(strsplit(corps, ",", fixed = TRUE), function(m) abs(as.double(m[nzchar(m)])))
  k <- which(vapply(v, function(x) any(x > .Machine$integer.max), NA))
  if (length(k)) return(defaut(sprintf("ligne %d : entier supérieur au plus grand entier du moteur", k[1L] + 1L)))
  if (!releve) {
    amin <- as.double(sub(",.*$", "", corps))
    k <- which(c(FALSE, amin[-1L] <= amin[-length(amin)]))
    if (length(k)) return(defaut(sprintf("ligne %d : âge minimal non supérieur à celui de la ligne précédente", k[1L] + 1L)))
  }
  list(defaut = NULL, lignes = l, bandes = corps)
}

# Éléments de `a` sans contrepartie dans `b`, multiplicité comprise
# (multiensembles de lignes ; spécification d'actuary de #273, § 5.6), triés.
difference_multi <- function(a, b) {
  r <- unlist(lapply(unique(a), function(x) rep(x, max(0L, sum(a == x) - sum(b == x)))), use.names = FALSE)
  sort(as.character(r), method = "radix")
}

# Format 2 (ADR 0019, point 5.2) sur les lignes `l` d'un fichier ASCII.
lire_grille <- function(l) {
  defaut <- function(t) list(defaut = t)
  champs <- lapply(strsplit(paste0(l, ",."), ",", fixed = TRUE), function(v) v[-length(v)])
  tete <- champs[[1L]]
  if (!identical(tete[1L], "age") || length(tete) < 2L || !all(grepl(MOTIF_ENTIER, tete[-1L])))
    return(defaut(sprintf("en-tête « %s » au lieu de « age,<g_1>,…,<g_n> »", l[1L])))
  g <- as.double(tete[-1L]); n <- length(g)
  # Génération au plus .Machine$integer.max (borne d'analyser_table_format2(),
  # R/donnees.R), testée sur tout l'en-tête avant la suite : refus identique au
  # moteur, motif cité parfois différent (le moteur cite la première position
  # fautive, hors de la suite ou au-delà de la borne).
  k <- which(g > .Machine$integer.max)
  if (length(k)) return(defaut(sprintf("ligne 1 : génération %s supérieure au plus grand entier du moteur (%d)",
                                       tete[k[1L] + 1L], .Machine$integer.max)))
  k <- which(g != g[1L] + seq_along(g) - 1L)
  if (length(k)) return(defaut(sprintf("ligne 1 : génération %s hors de la suite croissante et consécutive", tete[k[1L] + 1L])))
  if (length(l) < 2L) return(defaut("aucune ligne de valeurs"))
  corps <- champs[-1L]
  forme <- vapply(corps, function(v) length(v) == n + 1L && grepl(MOTIF_ENTIER, v[1L]) && all(grepl(MOTIF_CELLULE, v[-1L])), NA)
  k <- which(!forme)
  if (length(k)) return(defaut(sprintf("ligne %d « %s » mal formée (%d cellule(s) attendues, l_x entier en chiffres seuls ou « - »)",
                                       k[1L] + 1L, l[k[1L] + 1L], n)))
  age <- as.double(vapply(corps, `[`, "", 1L))
  d <- defaut_ages(age, vapply(corps, `[`, "", 1L))
  if (!is.null(d)) return(defaut(d))
  grille <- matrix(unlist(lapply(corps, `[`, -1L), use.names = FALSE), nrow = length(corps), byrow = TRUE)
  k <- which(rowSums(grille != "-") == 0L)
  if (length(k)) return(defaut(sprintf("ligne %d : ligne sans valeur (âge %.0f)", k[1L] + 1L, age[k[1L]])))
  k <- which(colSums(grille != "-") == 0L)
  if (length(k)) return(defaut(sprintf("ligne 1 : génération %.0f sans valeur", g[k[1L]])))
  list(defaut = NULL, lignes = l,
       cellules = data.frame(age = rep(age, each = n), generation = rep(g, times = length(age)),
                             cellule = as.vector(t(grille)), stringsAsFactors = FALSE))
}

# Fichier de provenance (ADR 0018, point 3.1), sur les octets puis les lignes.
# Rend list(defauts, champs) ; champs : liste nommée des valeurs (lignes de
# suite jointes par « \n », indentation retirée ; une première ligne vide,
# « Champ: » suivi de lignes de suite, n'est pas une ligne de la valeur).
lire_provenance <- function(chemin) {
  o <- readBin(chemin, "raw", file.info(chemin)$size)
  d <- character(0)
  if (length(o) >= 3L && identical(o[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) d <- c(d, "BOM en tête")
  if (any(o == as.raw(0x0d))) d <- c(d, "retour chariot (CR)")
  if (!length(o) || o[length(o)] != as.raw(0x0a)) d <- c(d, "pas de fin de ligne après la dernière ligne")
  texte <- rawToChar(o)
  if (!validUTF8(texte)) return(list(defauts = c(d, "octets qui ne sont pas de l'UTF-8 valide"), champs = list()))
  Encoding(texte) <- "UTF-8"
  l <- strsplit(texte, "\n", fixed = TRUE)[[1L]]
  if (any(!nzchar(trimws(l)))) d <- c(d, sprintf("ligne vide (ligne %s)", paste(which(!nzchar(trimws(l))), collapse = ", ")))
  champ <- grepl("^[A-Za-z][A-Za-z0-9-]*: ?", l)
  suite <- grepl("^[ \t]+[^ \t]", l)
  k <- which(!champ & !suite & nzchar(trimws(l)))
  if (length(k)) d <- c(d, sprintf("ligne %d ni champ ni ligne de suite", k[1L]))
  if (length(l) && !champ[1L]) d <- c(d, "la première ligne n'est pas un champ")
  champs <- list()
  noms <- character(0)
  for (i in seq_along(l)) {
    if (champ[i]) {
      n <- sub(":.*$", "", l[i])
      noms <- c(noms, n)
      champs[[length(champs) + 1L]] <- sub("^[A-Za-z][A-Za-z0-9-]*: ?", "", l[i])
    } else if (suite[i] && length(champs)) {
      v <- champs[[length(champs)]]
      champs[[length(champs)]] <- paste0(v, if (nzchar(v)) "\n", sub("^[ \t]+", "", l[i]))
    }
  }
  names(champs) <- noms
  if (anyDuplicated(noms)) d <- c(d, sprintf("champ(s) écrit(s) plus d'une fois : %s", paste(unique(noms[duplicated(noms)]), collapse = ", ")))
  if (!length(noms) || noms[1L] != "Format") d <- c(d, "premier champ autre que Format")
  # Tout ce que read.dcf() lit doit être ce que lisent les lignes : un seul
  # enregistrement, mêmes champs.
  r <- tryCatch(read.dcf(chemin, all = TRUE), error = function(e) NULL)
  if (is.null(r) || nrow(r) != 1L || !setequal(colnames(r), noms)) d <- c(d, "read.dcf() ne lit pas un seul enregistrement aux mêmes champs")
  list(defauts = d, champs = champs[!duplicated(noms)])
}

valeur <- function(champs, n) { v <- champs[[n]]; if (is.null(v)) NA_character_ else v }

# Champs de `connus` présents dans `champs` dont la valeur est vide (« Champ: »
# sans contenu ni ligne de suite, ou seulement des blancs) : lire_provenance()
# les range parmi les champs présents, setdiff(requis, names(champs)) ne les
# voit pas. Un champ -ecarts vide (Seconde-source-*, Controle-lecture,
# Comparaison-acte) se lirait en outre comme « aucun » (ecarts_declares()) :
# « aucun » s'écrit. Règle : tout champ connu présent est non vide.
champs_vides <- function(champs, connus) {
  r <- intersect(connus, names(champs))
  r[!nzchar(trimws(vapply(r, function(x) valeur(champs, x), "")))]
}

# Écarts entre deux relevés (vecteurs nommés par âge) : « âge,a,b », côté
# vide si la ligne manque, triés par âge.
ecarts_releves <- function(a, b) {
  ages <- sort(unique(c(a$age, b$age)))
  va <- a$lx[match(ages, a$age)]; vb <- b$lx[match(ages, b$age)]
  k <- which(is.na(va) | is.na(vb) | va != vb)
  f <- function(v) ifelse(is.na(v), "", sprintf("%.0f", v))
  sprintf("%.0f,%s,%s", ages[k], f(va[k]), f(vb[k]))
}
# Écarts du format 2 (ADR 0019, point 7.2) : « âge,génération,a,b » par
# cellule différente, côté vide si la cellule n'existe que de l'autre côté,
# triés par âge puis génération.
ecarts_grilles <- function(a, b) {
  ca <- a$cellules; cb <- b$cellules
  cle <- function(x) sprintf("%.0f,%.0f", x$age, x$generation)
  u <- unique(rbind(ca[c("age", "generation")], cb[c("age", "generation")]))
  u <- u[order(u$age, u$generation), , drop = FALSE]
  va <- ca$cellule[match(cle(u), cle(ca))]; vb <- cb$cellule[match(cle(u), cle(cb))]
  k <- which(is.na(va) | is.na(vb) | va != vb)
  f <- function(v) ifelse(is.na(v), "", v)
  sprintf("%.0f,%.0f,%s,%s", u$age[k], u$generation[k], f(va[k]), f(vb[k]))
}
ecarts_declares <- function(v) {
  if (is.na(v)) return(NA_character_)
  l <- trimws(strsplit(v, "\n", fixed = TRUE)[[1L]])
  if (identical(l, "aucun")) character(0) else l
}

# Champs attendus d'une provenance de table selon (identifiant, format)
# (ADR 0018, point 3.2 ; ADR 0019, point 7.1 ; M486) : propres, champs requis
# en plus de CHAMPS_REQUIS ; facultatifs, en plus de CHAMPS_FACULTATIFS ;
# seconde_source, groupe Seconde-source* requis. Pour la seule
# table_unique_2024 au format 2, Identite-regle et Identite-ecarts sont requis
# et tiennent lieu de seconde source ; la règle suit l'identifiant de
# IDENTITE_TABLE_UNIQUE, jamais la présence des champs.
champs_attendus <- function(identifiant, format) {
  format2 <- identical(format, 2L)
  identite <- format2 && identical(identifiant, IDENTITE_TABLE_UNIQUE[["unique"]])
  list(propres = c(if (format2) CHAMPS_FORMAT2_REQUIS, if (identite) CHAMPS_IDENTITE),
       facultatifs = if (format2) CHAMPS_COMPARAISON_ACTE, seconde_source = !identite)
}

# Contrôle (b) des noms de champs d'une provenance de table (`n`, noms lus),
# selon champs_attendus(identifiant, format). Rend list(defauts, groupes,
# connus) : defauts, textes d'écart (b) sans le nom de la table ; groupes,
# groupes Seconde-source* bien nommés ; connus, champs admis.
champs_table <- function(n, identifiant, format) {
  a <- champs_attendus(identifiant, format)
  d <- character(0)
  groupes <- unique(sub("(-methode|-releve|-ecarts)$", "", grep("^Seconde-source", n, value = TRUE)))
  groupe_ok <- grepl(sprintf("^Seconde-source(-%s)?$", MOTIF_PIECE), groupes) &
    !groupes %in% paste0("Seconde-source", SUFFIXES_GROUPE)
  d <- c(d, sprintf("champ de seconde source mal nommé : %s", groupes[!groupe_ok]))
  groupes <- groupes[groupe_ok]
  if (!length(groupes) && a$seconde_source) d <- c(d, "aucune seconde source (champs Seconde-source*)")
  connus <- c(CHAMPS_REQUIS, CHAMPS_FACULTATIFS, groupes, outer(groupes, SUFFIXES_GROUPE, paste0), a$propres, a$facultatifs)
  d <- c(d, sprintf("champ inconnu %s", setdiff(n, connus)))
  requis <- c(CHAMPS_REQUIS, groupes, outer(groupes, SUFFIXES_GROUPE, paste0), a$propres)
  d <- c(d, sprintf("champ requis absent %s", setdiff(requis, n)))
  list(defauts = d, groupes = groupes, connus = connus)
}

# Identité de la table unique (ADR 0019, point 7.4 ; M464 ; spécification
# d'actuary-approfondi, étape (0')(b) de B23, § 2), sur trois grilles lues par
# lire_grille() : u (table unique), h (TGH05), f (TGF05). Rend list(defauts,
# categories, ecarts, arrondi, h_tiret_nulles, a2) : defauts, échecs non
# déclarables h2 (domaines), h3 (« - » de TGF05 seul), h4 (A2) ; si h2, rien
# d'autre. Cellule calculée, sur les chaînes : « - » si « - » dans H et dans
# F ; sinon s %/% 5 + (s %% 5 >= 3), s = 3 H + 2 F, un « - » d'une seule
# source comptant pour 0. Exact : cellule d'au plus 15 chiffres, s < 2^53 ;
# s/5 n'a jamais 0,5 pour partie fractionnaire. ecarts : « âge,génération,
# <cellule unique>,<cellule calculée> », par âge puis génération ; arrondi :
# cellules à valeur où l'arrondi diffère de la troncature (s %% 5 >= 3) ;
# h_tiret_nulles : cellules « - » de H seul calculées nulles ; a2 : une ligne
# par cellule de `a2` (âge, génération, H, F, unique, calculée).
identite_table_unique <- function(u, h, f, a2 = CELLULES_A2) {
  domaine <- function(x) list(generation = unique(x$cellules$generation), age = unique(x$cellules$age))
  du <- domaine(u)
  defauts <- character(0)
  for (s in list(list(nom = "TGH05", x = h), list(nom = "TGF05", x = f))) {
    ds <- domaine(s$x)
    for (axe in c("generation", "age")) {
      hors <- sort(c(setdiff(ds[[axe]], du[[axe]]), setdiff(du[[axe]], ds[[axe]])))
      if (length(hors))
        defauts <- c(defauts, sprintf("domaine de %s différent de celui de la table unique : %s %.0f dans l'une seulement (h2)",
                                      s$nom, if (axe == "age") "âge" else "génération", hors[1L]))
    }
  }
  if (length(defauts)) return(list(defauts = defauts))
  # Domaines égaux, cellules dans le même ordre (âge puis génération).
  vu <- u$cellules$cellule; vh <- h$cellules$cellule; vf <- f$cellules$cellule
  nombre <- function(v) ifelse(v == "-", 0, suppressWarnings(as.double(v)))
  s <- 3 * nombre(vh) + 2 * nombre(vf)
  tirets <- vh == "-" & vf == "-"
  calcule <- ifelse(tirets, "-", sprintf("%.0f", s %/% 5 + (s %% 5 >= 3)))
  categories <- c(deux_valeurs = sum(vh != "-" & vf != "-"), h_tiret_seul = sum(vh == "-" & vf != "-"),
                  f_tiret_seul = sum(vh != "-" & vf == "-"), deux_tirets = sum(tirets))
  age <- u$cellules$age; generation <- u$cellules$generation
  k <- which(vf == "-" & vh != "-")
  if (length(k))
    defauts <- c(defauts, sprintf("%d cellule(s) où TGF05 porte « - » et TGH05 une valeur (0 attendu ; h3) : %s", length(k),
                                  paste(sprintf("%.0f,%.0f", age[k], generation[k])[seq_len(min(10L, length(k)))], collapse = " ; ")))
  cle <- function(a, g) sprintf("%.0f,%.0f", a, g)
  i <- match(cle(a2$age, a2$generation), cle(age, generation))
  a2 <- data.frame(age = a2$age, generation = a2$generation, h = vh[i], f = vf[i], unique = vu[i], calculee = calcule[i],
                   stringsAsFactors = FALSE)
  manque <- which(is.na(i) | a2$h %in% "-" | a2$f %in% "-" | a2$unique %in% "-")
  if (length(manque))
    defauts <- c(defauts, sprintf("cellule(s) de A2 hors de la grille ou sans valeur dans l'une des trois grilles (h4) : %s",
                                  paste(cle(a2$age[manque], a2$generation[manque]), collapse = " ; ")))
  e <- which(vu != calcule)
  list(defauts = defauts, categories = categories,
       ecarts = sprintf("%.0f,%.0f,%s,%s", age[e], generation[e], vu[e], calcule[e]),
       arrondi = c(discriminant = sum(!tirets & s %% 5 >= 3), valeurs = sum(!tirets)),
       h_tiret_nulles = sum(vh == "-" & vf != "-" & calcule == "0"), a2 = a2)
}

# Contrôle (b) du champ Identite-ecarts de la table `nom` (`champs` : sa
# provenance lue), indépendant de (h) : une ligne mal formée (hors de
# MOTIF_ECART_IDENTITE ; « aucun » mêlé à d'autres lignes en est une) ou
# déclarée plus d'une fois est un écart (b), que (h) s'exécute ou non. Champ
# absent : signalé par champs_table() (champ requis absent), sans autre écart.
controler_ecarts_identite <- function(nom, champs) {
  declares <- ecarts_declares(valeur(champs, "Identite-ecarts"))
  if (length(declares) == 1L && is.na(declares)) return(invisible())
  for (x in unique(declares[!grepl(MOTIF_ECART_IDENTITE, declares)]))
    ecart("b", sprintf("%s : écart déclaré mal formé « %s » (Identite-ecarts ; « <âge>,<génération>,<cellule table unique>,<cellule calculée> » attendu)", nom, x))
  for (x in unique(declares[duplicated(declares)]))
    ecart("b", sprintf("%s : écart %s déclaré plus d'une fois (Identite-ecarts)", nom, x))
  invisible()
}

# Contrôle (h) d'un arbre. `grilles` : par identifiant déclaré, list(nom,
# format, tab (lire_format()), champs (provenance), provenance (FALSE si le
# fichier de provenance est absent)). Sans objet si table_unique_2024 n'est
# pas déclarée ; sinon échec (jamais sans objet) si l'une des trois tables
# n'est pas déclarée au format 2, n'a pas de fichier de provenance ou est
# illisible (h1) ; puis échecs h2 à h4 d'identite_table_unique() ; écarts
# constatés égaux, dans les deux sens, à Identite-ecarts de la table unique.
controler_identite <- function(grilles, a2 = CELLULES_A2) {
  ids <- IDENTITE_TABLE_UNIQUE
  if (!ids[["unique"]] %in% names(grilles)) {
    cat(sprintf("  (h) identité de la table unique : sans objet (%s non déclarée)\n", ids[["unique"]]))
    return(invisible())
  }
  defaut <- FALSE
  for (id in ids) {
    g <- grilles[[id]]
    if (is.null(g)) { ecart("h", sprintf("%s déclarée, %s non déclarée", ids[["unique"]], id)); defaut <- TRUE }
    else if (!identical(g$format, 2L)) { ecart("h", sprintf("%s déclarée au format %s, 2 attendu", id,
                                                                                 if (length(g$format)) paste(g$format, collapse = ", ") else "absent")); defaut <- TRUE }
    else if (isFALSE(g$provenance)) { ecart("h", sprintf("%s : fichier de provenance absent, (h) non exécuté", id)); defaut <- TRUE }
    else if (!is.null(g$tab$defaut)) { ecart("h", sprintf("%s : fichier de table illisible au format 2 (h1) : %s", id, g$tab$defaut)); defaut <- TRUE }
  }
  if (defaut) return(invisible())
  gu <- grilles[[ids[["unique"]]]]
  r <- identite_table_unique(gu$tab, grilles[[ids[["h"]]]]$tab, grilles[[ids[["f"]]]]$tab, a2)
  if (is.null(r$categories)) { for (d in r$defauts) ecart("h", d); return(invisible()) }
  cat(sprintf("  (h) identité de la table unique : %s (somme %d)\n",
              paste(sprintf("%s %d", names(r$categories), r$categories), collapse = " ; "), sum(r$categories)))
  cat(sprintf("     arrondi au plus proche différent de la troncature : %d cellule(s) sur %d à valeur\n",
              r$arrondi[["discriminant"]], r$arrondi[["valeurs"]]))
  cat(sprintf("     convention « - » = 0 : h_tiret_seul %d, dont %d calculée(s) nulle(s) et %d non nulle(s)\n",
              r$categories[["h_tiret_seul"]], r$h_tiret_nulles, r$categories[["h_tiret_seul"]] - r$h_tiret_nulles))
  for (d in r$defauts) ecart("h", d)  # h3, h4
  # Comparaison aux seules lignes bien formées d'Identite-ecarts ; champ absent,
  # lignes mal formées et doublons sont des écarts (b), controler_ecarts_identite()
  # (comme (d) et (e), qui passent au suivant sur un champ absent). Champ vide :
  # « Identite-ecarts: » se lit comme aucun écart déclaré (ecarts_declares()) ;
  # (h) ne le voit pas, (b) le refuse (champs_vides(), « champ vide »).
  declares <- ecarts_declares(valeur(gu$champs, "Identite-ecarts"))
  if (!(length(declares) == 1L && is.na(declares))) {
    declares <- declares[grepl(MOTIF_ECART_IDENTITE, declares)]
    for (x in setdiff(r$ecarts, declares)) ecart("h", sprintf("écart %s constaté, non déclaré (Identite-ecarts)", x))
    for (x in setdiff(declares, r$ecarts)) ecart("h", sprintf("écart %s déclaré (Identite-ecarts), non constaté", x))
    if (setequal(r$ecarts, declares)) cat(sprintf("     %d écart(s), égaux aux écarts déclarés\n", length(r$ecarts)))
  }
  a <- r$a2
  cat("     cellules de A2 (âge, génération, H, F, table unique, calculée) :\n")
  cat(sprintf("       %.0f, %.0f : %s, %s, %s, %s, %s\n", a$age, a$generation, a$h, a$f, a$unique, a$calculee,
              ifelse(!is.na(a$unique) & a$unique == a$calculee, "égal", "écart")), sep = "")
  invisible()
}

# --- contrôle d'un arbre ------------------------------------------------------------

controler <- function(racine, installation = TRUE) {
  racine <- normalizePath(racine)
  cat(sprintf("Tables embarquées (ADR 0018, point 6) : %s\n", racine))
  if (!nzchar(Sys.which("sha256sum"))) ecart("c", "outil sha256sum introuvable : contrôle d'identité impossible (échec, non saut)")
  lib <- tempfile("tablexp_lib_"); dir.create(lib)
  utf8 <- locale_utf8()
  if (is.na(utf8)) { ecart("g", "aucune locale UTF-8 disponible"); return(invisible()) }
  i <- installer(racine, lib, environnement_locale(utf8))
  cat(sprintf("  R CMD INSTALL (LC_ALL=%s) : %s (%s)\n", utf8, if (i$ok) "ok" else "ECHEC", i$duree))
  if (!i$ok) { cat(i$sortie, sep = "\n"); ecart("b", "installation de l'arbre en échec"); return(invisible()) }
  library(tablexp, lib.loc = lib)
  on.exit(try(unloadNamespace("tablexp"), silent = TRUE), add = TRUE)
  decl <- get("DECLARATIONS_TABLES_EMBARQUEES", envir = asNamespace("tablexp"))
  cat(sprintf("  tables déclarées : %d (%s)\n", nrow(decl), if (nrow(decl)) paste(decl$nom, collapse = ", ") else "aucune"))
  catalogue <- tryCatch(tables_embarquees(), refus_tablexp = function(r) r)
  if (inherits(catalogue, "refus_tablexp")) {
    ecart("f", sprintf("tables_embarquees() refuse : %s (%s)", catalogue$motif, conditionMessage(catalogue)))
    catalogue <- NULL
  }
  # Décalages d'âge (format 3 ; ADR 0019, points 6 et 7.5) : déclaration
  # distincte, accesseur decalages_embarques() (identité moteur).
  decl_d <- get("DECLARATIONS_DECALAGES_EMBARQUES", envir = asNamespace("tablexp"))
  cat(sprintf("  décalages déclarés : %d (%s)\n", nrow(decl_d), if (nrow(decl_d)) paste(decl_d$nom, collapse = ", ") else "aucun"))
  catalogue_d <- tryCatch(decalages_embarques(), refus_tablexp = function(r) r)
  if (inherits(catalogue_d, "refus_tablexp")) {
    ecart("f", sprintf("decalages_embarques() refuse : %s (%s)", catalogue_d$motif, conditionMessage(catalogue_d)))
    catalogue_d <- NULL
  }

  # (a) complétude : fichiers non rattachés.
  ids <- c(decl$identifiant, decl_d$identifiant)
  dans_tables <- list.files(file.path(racine, DOSSIER_TABLES), all.files = TRUE, no.. = TRUE, recursive = TRUE)
  attendus_tables <- c(paste0(ids, ".csv"), paste0(ids, ".provenance.dcf"))
  for (x in ids[duplicated(ids)]) ecart("a", sprintf("identifiant %s déclaré plus d'une fois (tables et décalages)", x))
  for (f in setdiff(dans_tables, attendus_tables)) ecart("a", sprintf("%s/%s rattaché à aucune table déclarée", DOSSIER_TABLES, f))
  dans_releves <- list.files(file.path(racine, DOSSIER_RELEVES), all.files = TRUE, no.. = TRUE, recursive = TRUE)
  cites <- character(0)         # chemins cités par les champs *-releve
  empreintes_citees <- character(0)  # chemins d'Empreintes-fichiers, toutes tables

  etats <- list()
  grilles <- list()  # par identifiant déclaré : nom, format, fichier lu, provenance (contrôle (h))
  for (k in seq_len(nrow(decl))) {
    nom <- decl$nom[k]; id <- decl$identifiant[k]
    # Format déclaré (ADR 0019, point 5.1), sans valeur par défaut.
    fmt <- if (is.null(decl$format)) NULL else decl$format[k]
    cat(sprintf("  -- %s (%s, format %s)\n", nom, id, if (is.null(fmt)) "absent" else fmt))
    # Provenance absente : (h) le signale comme tel (échec), sans lire la table.
    grilles[[id]] <- list(nom = nom, format = fmt, tab = NULL, champs = list(), provenance = FALSE)
    f_table <- sprintf("%s/%s.csv", DOSSIER_TABLES, id)
    f_prov <- sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, id)
    if (!file.exists(file.path(racine, f_table))) ecart("a", sprintf("%s : fichier de table %s absent", nom, f_table))
    if (!file.exists(file.path(racine, f_prov))) { ecart("a", sprintf("%s : fichier de provenance %s absent", nom, f_prov)); next }

    # (b) format de la table, forme de la provenance.
    tab <- if (file.exists(file.path(racine, f_table))) lire_format(file.path(racine, f_table), fmt) else list(defaut = "absent")
    if (!is.null(tab$defaut)) ecart("b", sprintf("%s : %s : %s", nom, f_table, tab$defaut))
    p <- lire_provenance(file.path(racine, f_prov))
    for (d in p$defauts) ecart("b", sprintf("%s : %s : %s", nom, f_prov, d))
    ch <- p$champs
    n <- names(ch)
    grilles[[id]] <- list(nom = nom, format = fmt, tab = tab, champs = ch, provenance = TRUE)
    # Champs attendus selon (identifiant, format) : groupe Identite-* tenant
    # lieu de seconde source pour la seule table unique 2024 (M486).
    ct <- champs_table(n, id, fmt)
    for (d in ct$defauts) ecart("b", sprintf("%s : %s", nom, d))
    groupes <- ct$groupes; connus <- ct$connus
    format2 <- identical(fmt, 2L)
    for (x in champs_vides(ch, connus)) ecart("b", sprintf("%s : champ vide %s", nom, x))
    if ("Identite-ecarts" %in% connus) controler_ecarts_identite(nom, ch)
    controle_lecture <- c("Controle-lecture-releve", "Controle-lecture-ecarts", "Controle-lecture-methode")
    if (any(controle_lecture %in% n) && !all(controle_lecture %in% n))
      ecart("b", sprintf("%s : champs Controle-lecture-* incomplets (releve, ecarts et methode vont ensemble)", nom))
    if (format2 && any(CHAMPS_COMPARAISON_ACTE %in% n) && !all(CHAMPS_COMPARAISON_ACTE %in% n))
      ecart("b", sprintf("%s : champs Comparaison-acte* incomplets (Comparaison-acte, -methode, -releve et -ecarts vont ensemble)", nom))
    admise <- c("Representation", "Empreinte-table"); refusee <- c("Refus-attendu", "Refus-paires")
    a_admise <- any(admise %in% n); a_refusee <- any(refusee %in% n)
    if (a_admise == a_refusee || (a_admise && !all(admise %in% n)) || (a_refusee && !all(refusee %in% n)))
      ecart("b", sprintf("%s : il faut Representation et Empreinte-table, ou bien Refus-attendu et Refus-paires (point 3.3)", nom))
    egal <- function(champ, attendu)
      if (!identical(valeur(ch, champ), attendu)) ecart("b", sprintf("%s : %s « %s » au lieu de « %s »", nom, champ, valeur(ch, champ), attendu))
    egal("Format", FORMAT_PROVENANCE)
    egal("Nom", nom)
    egal("Fichier", f_table)
    egal("Forme-origine", "lx")
    sexe1 <- strsplit(valeur(ch, "Sexe"), "\n", fixed = TRUE)[[1L]][1L]
    if (!identical(sexe1, decl$sexe[k])) ecart("b", sprintf("%s : Sexe (première ligne) « %s » au lieu de « %s »", nom, sexe1, decl$sexe[k]))
    if (!is.na(valeur(ch, "Visa")) && !grepl(MOTIF_VISA, valeur(ch, "Visa")))
      ecart("b", sprintf("%s : Visa « %s » : « AAAA-MM-JJ, mainteneur, <renvoi au commentaire du visa> » attendu", nom, valeur(ch, "Visa")))
    releves <- c(transcription_b = valeur(ch, "Transcription-B-releve"))
    for (g in groupes) {
      piece <- sub("^Seconde-source-?", "", g)
      releves[[paste0("seconde_source", if (nzchar(piece)) paste0("_", piece) else "")]] <- valeur(ch, paste0(g, "-releve"))
    }
    if ("Controle-lecture-releve" %in% n) releves[["couche_texte"]] <- valeur(ch, "Controle-lecture-releve")
    if (format2 && "Comparaison-acte-releve" %in% n) releves[["comparaison_acte"]] <- valeur(ch, "Comparaison-acte-releve")
    for (nature in names(releves)) {
      attendu <- sprintf("%s/%s.%s.csv", DOSSIER_RELEVES, id, nature)
      if (!identical(unname(releves[[nature]]), attendu))
        ecart("b", sprintf("%s : relevé %s cité « %s » au lieu de « %s »", nom, nature, releves[[nature]], attendu))
    }
    releves <- releves[!is.na(releves)]
    cites <- c(cites, releves)

    # (c) identité des fichiers.
    lignes_e <- if (is.na(valeur(ch, "Empreintes-fichiers"))) character(0) else strsplit(valeur(ch, "Empreintes-fichiers"), "\n", fixed = TRUE)[[1L]]
    forme_e <- grepl("^[0-9a-f]{64}  [^ ./][^ ]*$", lignes_e) & !grepl("(^|/)\\.\\.(/|$)", substring(lignes_e, 67L))
    for (x in lignes_e[!forme_e]) ecart("c", sprintf("%s : ligne d'Empreintes-fichiers mal formée « %s »", nom, x))
    lignes_e <- lignes_e[forme_e]
    chemins_e <- substring(lignes_e, 67L); attendus_e <- substr(lignes_e, 1L, 64L)
    empreintes_citees <- c(empreintes_citees, chemins_e)
    for (x in setdiff(c(f_table, releves), chemins_e)) ecart("c", sprintf("%s : %s absent d'Empreintes-fichiers", nom, x))
    mesures <- sha256(racine, chemins_e)
    if (!is.null(mesures)) for (j in seq_along(chemins_e)) {
      if (is.na(mesures[j])) ecart("c", sprintf("%s : %s cité dans Empreintes-fichiers, absent de l'arbre", nom, chemins_e[j]))
      else if (mesures[j] != attendus_e[j])
        ecart("c", sprintf("%s : SHA-256 de %s : %s mesuré, %s écrit", nom, chemins_e[j], mesures[j], attendus_e[j]))
      else cat(sprintf("     sha256 ok  %s\n", chemins_e[j]))
    }

    # (d) identité moteur.
    t <- tryCatch(table_embarquee(nom), refus_tablexp = function(r) r)
    ligne_cat <- if (!is.null(catalogue)) catalogue[catalogue$nom == nom, , drop = FALSE] else NULL
    if (a_admise) {
      if (inherits(t, "refus_tablexp"))
        ecart("d", sprintf("%s : objet attendu (Empreinte-table), refus %s levé : %s", nom, t$motif, conditionMessage(t)))
      else if (!is.null(ligne_cat) && nrow(ligne_cat) == 1L) {
        if (!identical(ligne_cat$representation, valeur(ch, "Representation")))
          ecart("d", sprintf("%s : Representation « %s », « %s » dans tables_embarquees()", nom, valeur(ch, "Representation"), ligne_cat$representation))
        if (!identical(ligne_cat$empreinte, valeur(ch, "Empreinte-table")))
          ecart("d", sprintf("%s : empreinte de table %s rendue par le moteur, %s écrite (Empreinte-table)", nom, ligne_cat$empreinte, valeur(ch, "Empreinte-table")))
        else cat(sprintf("     empreinte de table ok  %s (%d lignes, âges %d à %d)\n", ligne_cat$empreinte, nrow(t), min(t$age), max(t$age)))
      }
      etats[[nom]] <- "admise"
    } else if (a_refusee) {
      if (!inherits(t, "refus_tablexp"))
        ecart("d", sprintf("%s : refus %s attendu (Refus-attendu), objet rendu", nom, valeur(ch, "Refus-attendu")))
      else {
        # Paires d'âges, préfixées de la génération au format 2 (ADR 0019,
        # point 7.1 : <génération>:<âge>-<âge suivant>).
        paires <- if (format2)
          paste(sprintf("%d:%d-%d", t$details$generations, t$details$ages, t$details$ages + 1L), collapse = ", ")
        else paste(sprintf("%d-%d", t$details$ages, t$details$ages + 1L), collapse = ", ")
        if (!identical(t$motif, valeur(ch, "Refus-attendu")))
          ecart("d", sprintf("%s : refus %s levé, %s attendu (Refus-attendu)", nom, t$motif, valeur(ch, "Refus-attendu")))
        else if (!identical(paires, valeur(ch, "Refus-paires")))
          ecart("d", sprintf("%s : paires citées « %s », « %s » attendues (Refus-paires)", nom, paires, valeur(ch, "Refus-paires")))
        else cat(sprintf("     refus attendu ok  %s, paires %s\n", t$motif, paires))
      }
      etats[[nom]] <- "refusee"
    }

    # (e) contre-vérification.
    if (is.null(tab$defaut)) for (nature in names(releves)) {
      f <- file.path(racine, releves[[nature]])
      if (!file.exists(f)) { ecart("a", sprintf("%s : relevé %s absent", nom, releves[[nature]])); next }
      r <- lire_format(f, fmt)
      if (!is.null(r$defaut)) { ecart("b", sprintf("%s : %s : %s", nom, releves[[nature]], r$defaut)); next }
      comparer <- if (format2) ecarts_grilles else ecarts_releves
      if (nature == "transcription_b") {
        if (!identical(r$lignes, tab$lignes)) {
          e <- comparer(tab, r)
          ecart("e", sprintf("%s : transcription_b différente du fichier de table (%d écart(s) : %s)", nom, length(e), paste(utils::head(e, 5L), collapse = " ; ")))
        } else cat(sprintf("     transcription_b identique (%d lignes)\n", length(r$lignes) - 1L))
        next
      }
      champ <- if (nature == "couche_texte") "Controle-lecture-ecarts"
               else if (nature == "comparaison_acte") "Comparaison-acte-ecarts"
               else paste0("Seconde-source", if (nature == "seconde_source") "" else paste0("-", sub("^seconde_source_", "", nature)), "-ecarts")
      declares <- ecarts_declares(valeur(ch, champ))
      if (length(declares) == 1L && is.na(declares)) next  # champ absent, signalé en (b)
      constates <- comparer(tab, r)
      for (x in setdiff(constates, declares)) ecart("e", sprintf("%s : écart %s à %s constaté, non déclaré (%s)", nom, x, nature, champ))
      for (x in setdiff(declares, constates)) ecart("e", sprintf("%s : écart %s à %s déclaré (%s), non constaté", nom, x, nature, champ))
      if (setequal(constates, declares))
        cat(sprintf("     %s : %d écart(s), égaux aux écarts déclarés\n", nature, length(constates)))
    }
  }

  # (h) identité de la table unique 2024 (ADR 0019, point 7.4 ; M486).
  controler_identite(grilles)

  # Décalages d'âge, au format 3 (ADR 0019, points 6.2, 7.1, 7.2 et 7.5 ;
  # spécification d'actuary de #273, § 5) : (a) à (e) comme pour une table.
  for (k in seq_len(nrow(decl_d))) {
    nom <- decl_d$nom[k]; id <- decl_d$identifiant[k]
    cat(sprintf("  -- %s (%s, format 3, table %s)\n", nom, id, decl_d$table[k]))
    f_table <- sprintf("%s/%s.csv", DOSSIER_TABLES, id)
    f_prov <- sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, id)
    if (!decl_d$table[k] %in% decl$nom)
      ecart("b", sprintf("%s : table visée « %s » absente de DECLARATIONS_TABLES_EMBARQUEES", nom, decl_d$table[k]))
    if (!file.exists(file.path(racine, f_table))) ecart("a", sprintf("%s : fichier de décalages %s absent", nom, f_table))
    if (!file.exists(file.path(racine, f_prov))) { ecart("a", sprintf("%s : fichier de provenance %s absent", nom, f_prov)); next }

    # (b) format 3, forme de la provenance, champs du format 3.
    tab <- if (file.exists(file.path(racine, f_table))) lire_bandes(file.path(racine, f_table)) else list(defaut = "absent")
    if (!is.null(tab$defaut)) ecart("b", sprintf("%s : %s : %s", nom, f_table, tab$defaut))
    p <- lire_provenance(file.path(racine, f_prov))
    for (d in p$defauts) ecart("b", sprintf("%s : %s : %s", nom, f_prov, d))
    ch <- p$champs
    n <- names(ch)
    groupes <- unique(sub("(-methode|-releve|-ecarts)$", "", grep("^Seconde-source", n, value = TRUE)))
    groupe_ok <- grepl(sprintf("^Seconde-source(-%s)?$", MOTIF_PIECE), groupes) &
      !groupes %in% paste0("Seconde-source", SUFFIXES_GROUPE)
    for (g in groupes[!groupe_ok]) ecart("b", sprintf("%s : champ de seconde source mal nommé : %s", nom, g))
    groupes <- groupes[groupe_ok]
    if (!length(groupes)) ecart("b", sprintf("%s : aucune seconde source (champs Seconde-source*)", nom))
    connus <- c(CHAMPS_REQUIS_DECALAGES, CHAMPS_FACULTATIFS_DECALAGES, groupes, outer(groupes, SUFFIXES_GROUPE, paste0))
    for (x in setdiff(n, connus)) ecart("b", sprintf("%s : champ inconnu %s", nom, x))
    requis <- c(CHAMPS_REQUIS_DECALAGES, groupes, outer(groupes, SUFFIXES_GROUPE, paste0))
    for (x in setdiff(requis, n)) ecart("b", sprintf("%s : champ requis absent %s", nom, x))
    for (x in champs_vides(ch, connus)) ecart("b", sprintf("%s : champ vide %s", nom, x))
    controle_lecture <- c("Controle-lecture-releve", "Controle-lecture-ecarts", "Controle-lecture-methode")
    if (any(controle_lecture %in% n) && !all(controle_lecture %in% n))
      ecart("b", sprintf("%s : champs Controle-lecture-* incomplets (releve, ecarts et methode vont ensemble)", nom))
    if (any(CHAMPS_COMPARAISON_ACTE %in% n) && !all(CHAMPS_COMPARAISON_ACTE %in% n))
      ecart("b", sprintf("%s : champs Comparaison-acte* incomplets (Comparaison-acte, -methode, -releve et -ecarts vont ensemble)", nom))
    egal <- function(champ, attendu)
      if (!identical(valeur(ch, champ), attendu)) ecart("b", sprintf("%s : %s « %s » au lieu de « %s »", nom, champ, valeur(ch, champ), attendu))
    egal("Format", FORMAT_PROVENANCE)
    egal("Nom", nom)
    egal("Fichier", f_table)
    egal("Table", decl_d$table[k])
    if (!is.na(valeur(ch, "Visa")) && !grepl(MOTIF_VISA, valeur(ch, "Visa")))
      ecart("b", sprintf("%s : Visa « %s » : « AAAA-MM-JJ, mainteneur, <renvoi au commentaire du visa> » attendu", nom, valeur(ch, "Visa")))
    releves <- c(transcription_b = valeur(ch, "Transcription-B-releve"))
    for (g in groupes) {
      piece <- sub("^Seconde-source-?", "", g)
      releves[[paste0("seconde_source", if (nzchar(piece)) paste0("_", piece) else "")]] <- valeur(ch, paste0(g, "-releve"))
    }
    if ("Controle-lecture-releve" %in% n) releves[["couche_texte"]] <- valeur(ch, "Controle-lecture-releve")
    if ("Comparaison-acte-releve" %in% n) releves[["comparaison_acte"]] <- valeur(ch, "Comparaison-acte-releve")
    for (nature in names(releves)) {
      attendu <- sprintf("%s/%s.%s.csv", DOSSIER_RELEVES, id, nature)
      if (!identical(unname(releves[[nature]]), attendu))
        ecart("b", sprintf("%s : relevé %s cité « %s » au lieu de « %s »", nom, nature, releves[[nature]], attendu))
    }
    releves <- releves[!is.na(releves)]
    cites <- c(cites, releves)

    # (c) identité des fichiers.
    lignes_e <- if (is.na(valeur(ch, "Empreintes-fichiers"))) character(0) else strsplit(valeur(ch, "Empreintes-fichiers"), "\n", fixed = TRUE)[[1L]]
    forme_e <- grepl("^[0-9a-f]{64}  [^ ./][^ ]*$", lignes_e) & !grepl("(^|/)\\.\\.(/|$)", substring(lignes_e, 67L))
    for (x in lignes_e[!forme_e]) ecart("c", sprintf("%s : ligne d'Empreintes-fichiers mal formée « %s »", nom, x))
    lignes_e <- lignes_e[forme_e]
    chemins_e <- substring(lignes_e, 67L); attendus_e <- substr(lignes_e, 1L, 64L)
    empreintes_citees <- c(empreintes_citees, chemins_e)
    for (x in setdiff(c(f_table, releves), chemins_e)) ecart("c", sprintf("%s : %s absent d'Empreintes-fichiers", nom, x))
    mesures <- sha256(racine, chemins_e)
    if (!is.null(mesures)) for (j in seq_along(chemins_e)) {
      if (is.na(mesures[j])) ecart("c", sprintf("%s : %s cité dans Empreintes-fichiers, absent de l'arbre", nom, chemins_e[j]))
      else if (mesures[j] != attendus_e[j])
        ecart("c", sprintf("%s : SHA-256 de %s : %s mesuré, %s écrit", nom, chemins_e[j], mesures[j], attendus_e[j]))
      else cat(sprintf("     sha256 ok  %s\n", chemins_e[j]))
    }

    # (d) identité moteur : empreinte lue dans decalages_embarques(), la même
    # sur toutes les bandes de l'objet, égale à Empreinte-decalages ; bandes
    # rendues égales aux lignes du fichier.
    if (!is.null(catalogue_d)) {
      x <- catalogue_d[catalogue_d$nom == nom, , drop = FALSE]
      if (!nrow(x)) ecart("d", sprintf("%s : aucune bande dans decalages_embarques()", nom))
      else {
        rendues <- sprintf("%d,%s,%d", x$age_min, ifelse(is.na(x$age_max), "", sprintf("%d", x$age_max)), x$decalage)
        if (!identical(unique(x$representation), REPRESENTATION_DECALAGES) ||
            !identical(valeur(ch, "Representation"), REPRESENTATION_DECALAGES))
          ecart("d", sprintf("%s : Representation « %s », « %s » dans decalages_embarques()", nom, valeur(ch, "Representation"),
                             paste(unique(x$representation), collapse = ", ")))
        if (!identical(unique(x$empreinte), valeur(ch, "Empreinte-decalages")))
          ecart("d", sprintf("%s : empreinte des décalages %s rendue par le moteur, %s écrite (Empreinte-decalages)", nom,
                             paste(unique(x$empreinte), collapse = ", "), valeur(ch, "Empreinte-decalages")))
        else if (is.null(tab$defaut) && !identical(rendues, tab$bandes))
          ecart("d", sprintf("%s : bandes rendues par decalages_embarques() différentes des lignes du fichier", nom))
        else cat(sprintf("     empreinte des décalages ok  %s (%d bandes, de %d)\n", unique(x$empreinte), nrow(x), x$age_min[1L]))
      }
    }

    # (e) contre-vérification : transcription_b identique ligne à ligne ;
    # autres relevés comparés en multiensembles de lignes de bande, écarts
    # déclarés « <ligne du fichier>;<ligne du relevé> », un côté vide quand la
    # ligne n'existe que d'un côté (ADR 0019, point 7.2 ; spécification
    # d'actuary de #273, § 5.6) : égalité, de chaque côté, des lignes
    # constatées sans contrepartie et des lignes déclarées.
    if (is.null(tab$defaut)) for (nature in names(releves)) {
      f <- file.path(racine, releves[[nature]])
      if (!file.exists(f)) { ecart("a", sprintf("%s : relevé %s absent", nom, releves[[nature]])); next }
      r <- lire_bandes(f, releve = nature != "transcription_b")
      if (!is.null(r$defaut)) { ecart("b", sprintf("%s : %s : %s", nom, releves[[nature]], r$defaut)); next }
      if (nature == "transcription_b") {
        if (!identical(r$lignes, tab$lignes))
          ecart("e", sprintf("%s : transcription_b différente du fichier de décalages (lignes %s du fichier sans contrepartie)", nom,
                             paste(difference_multi(tab$bandes, r$bandes), collapse = " ; ")))
        else cat(sprintf("     transcription_b identique (%d bandes)\n", length(r$bandes)))
        next
      }
      champ <- if (nature == "couche_texte") "Controle-lecture-ecarts"
               else if (nature == "comparaison_acte") "Comparaison-acte-ecarts"
               else paste0("Seconde-source", if (nature == "seconde_source") "" else paste0("-", sub("^seconde_source_", "", nature)), "-ecarts")
      declares <- ecarts_declares(valeur(ch, champ))
      if (length(declares) == 1L && is.na(declares)) next  # champ absent, signalé en (b)
      forme <- grepl("^[^;]*;[^;]*$", declares) & declares != ";"
      for (x in declares[!forme]) ecart("b", sprintf("%s : écart déclaré mal formé « %s » (%s ; « <ligne du fichier>;<ligne du relevé> » attendu)", nom, x, champ))
      declares <- declares[forme]
      cote_a <- sub(";.*$", "", declares); cote_b <- sub("^[^;]*;", "", declares)
      cote_a <- sort(cote_a[nzchar(cote_a)], method = "radix"); cote_b <- sort(cote_b[nzchar(cote_b)], method = "radix")
      constates_a <- difference_multi(tab$bandes, r$bandes); constates_b <- difference_multi(r$bandes, tab$bandes)
      for (x in difference_multi(constates_a, cote_a)) ecart("e", sprintf("%s : ligne %s du fichier sans contrepartie dans %s, non déclarée (%s)", nom, x, nature, champ))
      for (x in difference_multi(cote_a, constates_a)) ecart("e", sprintf("%s : ligne %s du fichier déclarée en écart à %s (%s), non constatée", nom, x, nature, champ))
      for (x in difference_multi(constates_b, cote_b)) ecart("e", sprintf("%s : ligne %s de %s sans contrepartie dans le fichier, non déclarée (%s)", nom, x, nature, champ))
      for (x in difference_multi(cote_b, constates_b)) ecart("e", sprintf("%s : ligne %s de %s déclarée en écart (%s), non constatée", nom, x, nature, champ))
      if (identical(constates_a, cote_a) && identical(constates_b, cote_b))
        cat(sprintf("     %s : %d ligne(s) du fichier et %d du relevé sans contrepartie, égales aux écarts déclarés\n", nature,
                    length(constates_a), length(constates_b)))
    }
  }

  # (a) relevés et scripts rattachés.
  for (f in dans_releves) {
    chemin <- sprintf("%s/%s", DOSSIER_RELEVES, f)
    if (grepl("[.]csv$", f)) {
      if (!chemin %in% cites) ecart("a", sprintf("%s rattaché à aucune table déclarée (cité par aucun champ *-releve)", chemin))
    } else if (!chemin %in% empreintes_citees) ecart("a", sprintf("%s cité par aucun champ Empreintes-fichiers", chemin))
  }

  # (f) catalogue.
  if (!is.null(catalogue)) {
    if (!identical(catalogue$nom, decl$nom)) ecart("f", sprintf("tables_embarquees()$nom « %s », déclaration « %s »", paste(catalogue$nom, collapse = ", "), paste(decl$nom, collapse = ", ")))
    else {
      if (!identical(catalogue$sexe, decl$sexe)) ecart("f", "tables_embarquees()$sexe différent de la déclaration")
      if (!identical(catalogue$source, sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, decl$identifiant))) ecart("f", "tables_embarquees()$source différent des chemins de provenance")
      if (!identical(catalogue$axe_temporel, ifelse(decl$format == 2L, "generation", NA_character_))) ecart("f", "tables_embarquees()$axe_temporel différent de l'axe du format déclaré (1 : NA, 2 : generation)")
      for (nom in names(etats)) {
        e <- catalogue$etat[catalogue$nom == nom]
        if (!identical(e, etats[[nom]])) ecart("f", sprintf("%s : état « %s » dans tables_embarquees(), « %s » attendu par sa provenance", nom, e, etats[[nom]]))
      }
    }
  }

  if (!is.null(catalogue_d)) {
    if (!identical(unique(catalogue_d$nom), decl_d$nom))
      ecart("f", sprintf("decalages_embarques()$nom « %s », déclaration « %s »", paste(unique(catalogue_d$nom), collapse = ", "),
                         paste(decl_d$nom, collapse = ", ")))
    else {
      i <- match(catalogue_d$nom, decl_d$nom)
      if (!identical(catalogue_d$table, decl_d$table[i])) ecart("f", "decalages_embarques()$table différent de la déclaration")
      if (!identical(catalogue_d$source, sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, decl_d$identifiant[i])))
        ecart("f", "decalages_embarques()$source différent des chemins de provenance")
    }
  }

  # (g) installation depuis R CMD build, accès après suppression d'extdata.
  if (installation) controler_installation(racine, catalogue, utf8, catalogue_d)
  else cat("  (g) installation depuis R CMD build : non mesurée (--sans-installation)\n")
  invisible()
}

# Texte comparable du catalogue et de l'accès à chaque table, sous la session
# courante (aussi exécuté dans les sous-processus de (g)).
releve_acces <- function() {
  t <- tables_embarquees()
  acces <- vapply(t$nom, function(n) {
    x <- tryCatch(table_embarquee(n), refus_tablexp = function(r) r)
    if (inherits(x, "refus_tablexp")) paste("refus", x$motif) else sprintf("objet %d lignes", nrow(x))
  }, "")
  d <- decalages_embarques()
  c(sprintf("%s|%s|%s|%s|%s|%s|%s|%s|%s", t$nom, t$sexe, t$axe_temporel, t$forme_origine, t$source, t$etat,
            t$motif_refus, t$representation, t$empreinte), unname(acces),
    sprintf("%s|%s|%s|%s|%s|%s|%s|%s", d$nom, d$table, d$age_min, d$age_max, d$decalage, d$source, d$representation,
            d$empreinte))
}

controler_installation <- function(racine, catalogue, utf8, catalogue_d) {
  if (is.null(catalogue) || is.null(catalogue_d)) { ecart("g", "catalogue illisible : mesure d'installation sans objet"); return(invisible()) }
  attendu <- releve_acces()
  if (!nrow(catalogue)) cat("  (g) catalogue vide : la mesure porte sur l'arbre témoin (--temoin)\n")
  construction <- tempfile("tablexp_build_"); dir.create(construction)
  t0 <- Sys.time()
  b <- local({
    ancien <- setwd(construction); on.exit(setwd(ancien))
    suppressWarnings(system2(file.path(R.home("bin"), "R"), c("CMD", "build", "--no-build-vignettes", "--no-manual", shQuote(racine)),
                             stdout = TRUE, stderr = TRUE))
  })
  archive <- list.files(construction, pattern = "^tablexp_.*[.]tar[.]gz$", full.names = TRUE)
  cat(sprintf("  (g) R CMD build : %s (%s)\n", if (length(archive) == 1L) basename(archive) else "ECHEC", duree(t0)))
  if (length(archive) != 1L) { cat(b, sep = "\n"); ecart("g", "R CMD build en échec"); return(invisible()) }
  contenu <- utils::untar(archive, list = TRUE)
  for (k in seq_len(nrow(catalogue))) {
    for (f in sprintf("tablexp/%s/%s", DOSSIER_TABLES, c(sub("^.*/", "", catalogue$source[k]),
                                                        sub("[.]provenance[.]dcf$", ".csv", sub("^.*/", "", catalogue$source[k])))))
      if (!f %in% contenu) ecart("g", sprintf("%s absent de l'archive", f))
  }
  for (src in unique(catalogue_d$source))
    for (f in sprintf("tablexp/%s", c(src, sub("[.]provenance[.]dcf$", ".csv", src))))
      if (!f %in% contenu) ecart("g", sprintf("%s absent de l'archive", f))
  for (loc in c("C", utf8)) {
    lib <- tempfile("tablexp_lib_g_"); dir.create(lib)
    # Répertoire courant ailleurs que l'arbre : l'archive est dépaquetée par
    # R CMD INSTALL dans un dossier temporaire.
    i <- local({ ancien <- setwd(tempdir()); on.exit(setwd(ancien)); installer(archive, lib, environnement_locale(loc)) })
    if (!i$ok) { cat(i$sortie, sep = "\n"); ecart("g", sprintf("installation de l'archive sous LC_ALL=%s en échec", loc)); next }
    extdata <- file.path(lib, "tablexp", "extdata")
    if ((nrow(catalogue) || nrow(catalogue_d)) && !dir.exists(file.path(extdata, "tables")))
      ecart("g", sprintf("LC_ALL=%s : extdata/tables non installé", loc))
    unlink(extdata, recursive = TRUE)
    script <- tempfile("acces_", fileext = ".R")
    writeLines(c(sprintf("suppressPackageStartupMessages(library(tablexp, lib.loc = %s))", deparse(lib)),
                 paste(c("releve_acces <- ", deparse(releve_acces, width.cutoff = 500L)), collapse = "\n"),
                 "writeLines(enc2utf8(releve_acces()), stdout(), useBytes = TRUE)"), script)
    r <- avec_environnement(environnement_locale(loc),
                            suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), shQuote(script), stdout = TRUE, stderr = TRUE)))
    if (!is.null(attr(r, "status")) && attr(r, "status") != 0L) {
      cat(r, sep = "\n"); ecart("g", sprintf("LC_ALL=%s : accès aux tables après suppression d'extdata en échec", loc)); next
    }
    r <- as.character(r)
    Encoding(r) <- "UTF-8"
    if (!identical(r, attendu)) {
      ecart("g", sprintf("LC_ALL=%s : catalogue ou accès après suppression d'extdata différents de l'installation de référence", loc))
      cat("    attendu :", attendu, sep = "\n      "); cat("\n    obtenu :", r, sep = "\n      "); cat("\n")
    } else cat(sprintf("  (g) LC_ALL=%s : archive installée (%s), extdata supprimé, %d table(s) et %d objet(s) de décalages accessible(s), catalogues identiques\n",
                       loc, i$duree, nrow(catalogue), length(unique(catalogue_d$nom))))
  }
  invisible()
}

# --- témoin (point 6.2) ------------------------------------------------------------

# Tables d'essai du témoin : au format 1, l'une admise, l'autre refusée
# (paire 2-3) ; au format 2 (ADR 0019, point 7.5), l'une admise (« - » en
# tête de 1950, en queue de 1951), l'autre refusée (génération 1951, paire
# 1-2). `lignes` : contenu du fichier de table ; `ajout` : ligne de plus de
# la seconde source, déclarée en écart (`ecarts`) ; `paires` : Refus-paires
# (NULL : table admise).
ESSAIS <- list(
  list(nom = "ESSAI ADMISE", identifiant = "essai_admise", sexe = "ensemble", format = 1L,
       lignes = c("age,lx", sprintf("%d,%.0f", 50:55, c(90000, 89500, 88900, 88200, 87400, 86500))),
       ajout = "56,0", ecarts = "56,,0", paires = NULL, ages = "50 à 55"),
  list(nom = "ESSAI REFUSEE", identifiant = "essai_refusee", sexe = "F", format = 1L,
       lignes = c("age,lx", sprintf("%d,%.0f", 0:4, c(100000, 99500, 99400, 99450, 99300))),
       ajout = "5,0", ecarts = "5,,0", paires = "2-3", ages = "0 à 4"),
  list(nom = "ESSAI GENERATION ADMISE", identifiant = "essai_generation_admise", sexe = "H", format = 2L,
       lignes = c("age,1950,1951", "0,-,1000", "1,900,990", "2,850,980", "3,800,-"),
       ajout = "4,0,0", ecarts = c("4,1950,,0", "4,1951,,0"), paires = NULL, ages = "0 à 3"),
  list(nom = "ESSAI GENERATION REFUSEE", identifiant = "essai_generation_refusee", sexe = "F", format = 2L,
       lignes = c("age,1950,1951", "0,1000,1000", "1,990,995", "2,980,996", "3,970,990"),
       ajout = "4,0,0", ecarts = c("4,1950,,0", "4,1951,,0"), paires = "1951:1-2", ages = "0 à 3"))

# Décalages d'essai du témoin (format 3 ; ADR 0019, point 7.5), nom non
# ASCII comme ceux du catalogue (mesure (g) sous LC_ALL=C), visant la table
# d'essai admise. Seconde source : première borne 0 au lieu de 16 et une
# ligne imprimée deux fois, déclarées en écart (forme des écarts du BO,
# spécification d'actuary de #273, § 5.6).
ESSAI_DECALAGES <- list(nom = iconv("Décalages d'âge ESSAI", "UTF-8", "UTF-8"), identifiant = "decalages_essai", table = "ESSAI ADMISE",
                        lignes = c("age_min,age_max,decalage", "16,29,-3", "30,59,-2", "60,,0"),
                        seconde = c("age_min,age_max,decalage", "0,29,-3", "30,59,-2", "30,59,-2", "60,,0"),
                        ecarts = c("16,29,-3;0,29,-3", ";30,59,-2"),
                        # Repère ASCII des lignes ECART de l'essai : un sous-processus
                        # sous une locale non UTF-8 écrit le nom en octets échappés.
                        repere = "ge ESSAI : ")

# Chaînes réécrites en ASCII pour une source R : chaque octet UTF-8 non ASCII
# en séquence \\xhh (déclaration des décalages de l'arbre témoin).
octets_echappes <- function(x) vapply(enc2utf8(x), function(s) {
  o <- as.integer(charToRaw(s))
  paste0(ifelse(o < 128L, vapply(o, function(b) rawToChar(as.raw(b)), ""), sprintf("\\x%02x", o)), collapse = "")
}, "", USE.NAMES = FALSE)

ecrire_lignes <- function(lignes, f) { con <- file(f, "wb"); on.exit(close(con)); writeBin(charToRaw(paste0(lignes, "\n", collapse = "")), con) }

preparer_temoin <- function(racine, arbre, empreintes, decl, decl_d, empreinte_d) {
  dir.create(arbre)
  for (x in c("DESCRIPTION", "NAMESPACE", "LICENSE", ".Rbuildignore", "R", "inst", "docs/sources", DOSSIER_RELEVES)) {
    s <- file.path(racine, x)
    if (!file.exists(s)) next
    dir.create(dirname(file.path(arbre, x)), recursive = TRUE, showWarnings = FALSE)
    if (dir.exists(s)) file.copy(s, dirname(file.path(arbre, x)), recursive = TRUE) else file.copy(s, file.path(arbre, x))
  }
  dir.create(file.path(arbre, DOSSIER_TABLES), recursive = TRUE, showWarnings = FALSE)
  dir.create(file.path(arbre, DOSSIER_RELEVES), recursive = TRUE, showWarnings = FALSE)
  # Déclaration : celle de l'arbre, plus les deux tables d'essai.
  f <- file.path(arbre, "R", "donnees.R")
  s <- readLines(f, encoding = "UTF-8", warn = FALSE)
  debut <- grep("^DECLARATIONS_TABLES_EMBARQUEES <- data.frame\\($", s)
  fin <- debut - 1L + grep("stringsAsFactors = FALSE\\)$", s[debut:length(s)])[1L]
  if (length(debut) != 1L || is.na(fin)) stop("déclaration introuvable dans R/donnees.R de l'arbre témoin")
  q <- function(v) paste0("c(", paste0("\"", v, "\"", collapse = ", "), ")")
  s <- c(s[seq_len(debut - 1L)],
         "DECLARATIONS_TABLES_EMBARQUEES <- data.frame(",
         sprintf("  nom = %s,", q(c(decl$nom, vapply(ESSAIS, `[[`, "", "nom")))),
         sprintf("  identifiant = %s,", q(c(decl$identifiant, vapply(ESSAIS, `[[`, "", "identifiant")))),
         sprintf("  sexe = %s,", q(c(decl$sexe, vapply(ESSAIS, `[[`, "", "sexe")))),
         # Format déclaré (ADR 0019, point 5.1), sans valeur par défaut.
         sprintf("  format = c(%s),", paste0(c(decl$format, vapply(ESSAIS, `[[`, 0L, "format")), "L", collapse = ", ")),
         # Propriétés de la comparaison (#524 ; ADR 0018, annotation du
         # 10/12/2026, (b)) : celles de l'arbre, NA pour les tables d'essai.
         sprintf("  regle_comparaison = c(%s),", paste(c(ifelse(is.na(decl$regle_comparaison), "NA",
                                                                  paste0("\"", decl$regle_comparaison, "\"")),
                                                           rep("NA", length(ESSAIS))), collapse = ", ")),
         sprintf("  designation_sexe = c(%s),", paste(c(ifelse(is.na(decl$designation_sexe), "NA",
                                                                 paste0("\"", decl$designation_sexe, "\"")),
                                                          rep("NA", length(ESSAIS))), collapse = ", ")),
         "  stringsAsFactors = FALSE)", s[-seq_len(fin)])
  # Déclaration des décalages : celle de l'arbre, plus l'essai.
  debut <- grep("^DECLARATIONS_DECALAGES_EMBARQUES <- data.frame\\($", s)
  fin <- debut - 1L + grep("stringsAsFactors = FALSE\\)$", s[debut:length(s)])[1L]
  if (length(debut) != 1L || is.na(fin)) stop("déclaration des décalages introuvable dans R/donnees.R de l'arbre témoin")
  ed <- ESSAI_DECALAGES
  s <- c(s[seq_len(debut - 1L)],
         "DECLARATIONS_DECALAGES_EMBARQUES <- data.frame(",
         # Noms écrits comme dans R/donnees.R : octets UTF-8 échappés (ligne
         # ASCII), marqués UTF-8 par Encoding<-.
         sprintf("  nom = local({ x <- %s; Encoding(x) <- \"UTF-8\"; x }),", q(octets_echappes(c(decl_d$nom, ed$nom)))),
         sprintf("  identifiant = %s,", q(c(decl_d$identifiant, ed$identifiant))),
         sprintf("  table = %s,", q(c(decl_d$table, ed$table))),
         "  stringsAsFactors = FALSE)", s[-seq_len(fin)])
  writeLines(enc2utf8(s), f, useBytes = TRUE)
  f_table <- sprintf("%s/%s.csv", DOSSIER_TABLES, ed$identifiant)
  f_b <- sprintf("%s/%s.transcription_b.csv", DOSSIER_RELEVES, ed$identifiant)
  f_s <- sprintf("%s/%s.seconde_source_essai.csv", DOSSIER_RELEVES, ed$identifiant)
  ecrire_lignes(ed$lignes, file.path(arbre, f_table))
  ecrire_lignes(ed$lignes, file.path(arbre, f_b))
  ecrire_lignes(ed$seconde, file.path(arbre, f_s))
  sha <- sha256(arbre, c(f_table, f_b, f_s))
  prov <- c("Format: tablexp provenance 1", sprintf("Nom: %s", ed$nom), sprintf("Fichier: %s", f_table),
            sprintf("Table: %s", ed$table), "Intitule: décalages d'essai",
            "Bandes: 3 bandes, première borne 16, dernière bande ouverte (60 et plus) (témoin)",
            "Homologation: aucune (témoin)", "Porteurs-usages: aucun (témoin)", "Source: témoin",
            "Source-nature: témoin", "Source-URL: aucune", "Source-consultation: aucune", "Source-licence: aucune",
            "Source-pages: aucune", "Transcription-methode: écrite par le script témoin",
            "Transcription-date: 2026-11-14", sprintf("Transcription-B-releve: %s", f_b),
            "Transcription-B-methode: copie (témoin)", "Seconde-source-essai: témoin",
            "Seconde-source-essai-methode: borne basse 0 et ligne imprimée deux fois (témoin)",
            sprintf("Seconde-source-essai-releve: %s", f_s),
            "Seconde-source-essai-ecarts:", sprintf(" %s", ed$ecarts),
            "Controles-coherence: aucun (témoin)", "Ecarts-signales: borne basse et ligne en double de la seconde source (témoin)",
            "Empreintes-fichiers:", sprintf(" %s  %s", sha, c(f_table, f_b, f_s)),
            "Empreintes-hors-depot: aucune", sprintf("Representation: %s", REPRESENTATION_DECALAGES),
            sprintf("Empreinte-decalages: %s", empreinte_d), "Visa: 2026-11-14, mainteneur, témoin du script")
  ecrire_lignes(enc2utf8(prov), file.path(arbre, sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, ed$identifiant)))
  for (k in seq_along(ESSAIS)) {
    e <- ESSAIS[[k]]
    lignes <- e$lignes
    f_table <- sprintf("%s/%s.csv", DOSSIER_TABLES, e$identifiant)
    f_b <- sprintf("%s/%s.transcription_b.csv", DOSSIER_RELEVES, e$identifiant)
    f_s <- sprintf("%s/%s.seconde_source_essai.csv", DOSSIER_RELEVES, e$identifiant)
    ecrire_lignes(lignes, file.path(arbre, f_table))
    ecrire_lignes(lignes, file.path(arbre, f_b))
    seconde <- c(lignes, e$ajout)  # une ligne de plus, déclarée en écart
    ecrire_lignes(seconde, file.path(arbre, f_s))
    # Groupe facultatif (#284) : Controle-lecture-* au format 1 (relevé
    # couche_texte), Comparaison-acte-* au format 2 ; relevé copie de la table.
    nature_g <- if (e$format == 2L) "comparaison_acte" else "couche_texte"
    f_g <- sprintf("%s/%s.%s.csv", DOSSIER_RELEVES, e$identifiant, nature_g)
    ecrire_lignes(lignes, file.path(arbre, f_g))
    groupe <- if (e$format == 2L)
      c("Comparaison-acte: témoin", "Comparaison-acte-methode: copie (témoin)", sprintf("Comparaison-acte-releve: %s", f_g),
        "Comparaison-acte-ecarts: aucun")
    else c(sprintf("Controle-lecture-releve: %s", f_g), "Controle-lecture-ecarts: aucun", "Controle-lecture-methode: copie (témoin)")
    sha <- sha256(arbre, c(f_table, f_b, f_s, f_g))
    identite <- if (is.null(e$paires)) c("Representation: tablexp table 1", sprintf("Empreinte-table: %s", empreintes[[e$nom]]))
                else c("Refus-attendu: table_lx_non_decroissants", sprintf("Refus-paires: %s", e$paires))
    prov <- c("Format: tablexp provenance 1", sprintf("Nom: %s", e$nom), sprintf("Fichier: %s", f_table),
              sprintf("Sexe: %s", e$sexe), " table d'essai du témoin", "Forme-origine: lx",
              "Intitule: table d'essai", sprintf("Ages: %s", e$ages),
              if (e$format == 2L) "Generations: 1950 à 1951 ; aucune ligne imprimée sans valeur (témoin)",
              "Homologation: aucune (témoin)", "Porteurs-usages: aucun (témoin)", "Source: témoin",
              "Source-nature: témoin", "Source-URL: aucune", "Source-consultation: aucune", "Source-licence: aucune",
              "Source-pages: aucune", "Transcription-methode: écrite par le script témoin",
              "Transcription-date: 2026-11-13", sprintf("Transcription-B-releve: %s", f_b),
              "Transcription-B-methode: copie (témoin)", "Seconde-source-essai: témoin",
              "Seconde-source-essai-methode: copie augmentée d'une ligne (témoin)",
              sprintf("Seconde-source-essai-releve: %s", f_s),
              "Seconde-source-essai-ecarts:", sprintf(" %s", e$ecarts), groupe,
              "Controles-coherence: aucun (témoin)", "Ecarts-signales: ligne nulle propre à la seconde source (témoin)",
              "Empreintes-fichiers:", sprintf(" %s  %s", sha, c(f_table, f_b, f_s, f_g)),
              "Empreintes-hors-depot: aucune", identite, "Visa: 2026-11-13, mainteneur, témoin du script")
    ecrire_lignes(enc2utf8(prov), file.path(arbre, sprintf("%s/%s.provenance.dcf", DOSSIER_TABLES, e$identifiant)))
  }
  invisible(arbre)
}

temoin <- function(racine) {
  racine <- normalizePath(racine)
  cat(sprintf("Témoin du contrôle des tables embarquées (ADR 0018, point 6.2) : %s\n", racine))
  lib <- tempfile("tablexp_lib_"); dir.create(lib)
  utf8 <- locale_utf8()
  i <- installer(racine, lib, environnement_locale(utf8))
  if (!i$ok) { cat(i$sortie, sep = "\n"); cat("ECHEC : installation de l'arbre\n"); return(FALSE) }
  library(tablexp, lib.loc = lib)
  # Empreintes de table des essais admis, calculées par le moteur de l'arbre
  # sur le contenu qui sera lu dans l'arbre témoin (table_du_catalogue(),
  # contenu injecté ; l'empreinte ne dépend pas de la source).
  ns <- asNamespace("tablexp")
  admis <- Filter(function(x) is.null(x$paires), ESSAIS)
  empreintes <- stats::setNames(lapply(admis, function(x)
    get("empreinte_table", envir = ns)(get("table_du_catalogue", envir = ns)(x$nom, stats::setNames(
      list(list(identifiant = x$identifiant, sexe = x$sexe, format = x$format, lignes = x$lignes)), x$nom)))),
    vapply(admis, `[[`, "", "nom"))
  e <- ESSAIS[[1L]]
  decl <- get("DECLARATIONS_TABLES_EMBARQUEES", envir = asNamespace("tablexp"))
  # Empreinte des décalages d'essai, calculée de même (contenu injecté).
  ed <- ESSAI_DECALAGES
  decl_d <- get("DECLARATIONS_DECALAGES_EMBARQUES", envir = ns)
  empreinte_d <- get("empreinte_decalages", envir = ns)(get("decalages_du_catalogue", envir = ns)(ed$nom, stats::setNames(
    list(list(identifiant = ed$identifiant, table = ed$table, lignes = ed$lignes)), ed$nom)))
  unloadNamespace("tablexp")
  arbre <- file.path(tempfile("tablexp_temoin_"))
  preparer_temoin(racine, arbre, empreintes, decl, decl_d, empreinte_d)
  script <- normalizePath(gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)[1L])
  lancer <- function(args) {
    r <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(shQuote(script), args, shQuote(arbre)),
                                  stdout = TRUE, stderr = TRUE))
    list(statut = if (is.null(attr(r, "status"))) 0L else attr(r, "status"), sortie = as.character(r))
  }
  ok <- TRUE
  cat("\n== 1. arbre témoin intact (tables d'essai admise et refusée) : succès attendu, mesure (g) comprise\n")
  r1 <- lancer(character(0)); cat(r1$sortie, sep = "\n")
  if (r1$statut != 0L) { cat("ECHEC du témoin : l'arbre témoin intact est refusé\n"); ok <- FALSE }
  # Contrôle (h) exécuté : sans ces lignes, un appel retiré de
  # controler_identite() passerait sans message. Somme des catégories : nombre
  # de cellules de la grille ; écarts : nombre de lignes d'Identite-ecarts.
  id_u <- IDENTITE_TABLE_UNIQUE[["unique"]]
  if (id_u %in% decl$identifiant) {
    l_u <- readLines(file.path(arbre, DOSSIER_TABLES, paste0(id_u, ".csv")), warn = FALSE)
    n_u <- (length(l_u) - 1L) * (length(strsplit(l_u[1L], ",", fixed = TRUE)[[1L]]) - 1L)
    p_u <- lire_provenance(file.path(arbre, DOSSIER_TABLES, paste0(id_u, ".provenance.dcf")))$champs
    n_e <- length(ecarts_declares(valeur(p_u, "Identite-ecarts")))
    attendus1 <- c(sprintf("^  \\(h\\) identité de la table unique : deux_valeurs [0-9]+ ; h_tiret_seul [0-9]+ ; f_tiret_seul [0-9]+ ; deux_tirets [0-9]+ \\(somme %d\\)$", n_u),
                   sprintf("^     %d écart\\(s\\), égaux aux écarts déclarés$", n_e))
  } else attendus1 <- sprintf("^  \\(h\\) identité de la table unique : sans objet \\(%s non déclarée\\)$", id_u)
  absents1 <- attendus1[!vapply(attendus1, function(x) any(grepl(x, r1$sortie, useBytes = TRUE)), NA)]
  if (length(absents1)) {
    cat(sprintf("ECHEC du témoin : ligne(s) du contrôle (h) absente(s) de la sortie (motifs) : %s\n", paste(absents1, collapse = " ; ")))
    ok <- FALSE
  }
  # Un l_x changé d'une unité : première table admise déclarée au format 1
  # (table réelle si le catalogue en porte une, sinon l'essai admis),
  # troisième ligne.
  admises <- vapply(c(decl$identifiant[decl$format == 1L], e$identifiant), function(id)
    any(grepl("^Empreinte-table:", readLines(file.path(arbre, DOSSIER_TABLES, paste0(id, ".provenance.dcf")), warn = FALSE))), NA)
  id <- names(admises)[admises][1L]
  f <- file.path(arbre, DOSSIER_TABLES, paste0(id, ".csv"))
  l <- readLines(f)
  ancienne <- l[3L]
  l[3L] <- sprintf("%s,%.0f", sub(",.*$", "", l[3L]), as.double(sub("^.*,", "", l[3L])) + 1)
  ecrire_lignes(l, f)
  cat(sprintf("\n== 2. %s.csv, ligne 3 : « %s » devient « %s » : échec attendu sur (c), (d) et (e)\n", id, ancienne, l[3L]))
  r2 <- lancer("--sans-installation")
  # Échec attendu : sa ligne ::error n'est pas réécrite telle quelle, la CI en
  # ferait une annotation d'erreur.
  cat(sub("^::error", "(échec attendu) error", r2$sortie), sep = "\n")
  manquants <- c("c", "d", "e")[!vapply(c("c", "d", "e"), function(s) any(grepl(sprintf("ECART (%s) ", s), r2$sortie, fixed = TRUE)), NA)]
  if (r2$statut != 1L || length(manquants)) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu)%s\n", r2$statut,
                if (length(manquants)) sprintf(", aucun écart sur %s", paste(manquants, collapse = ", ")) else ""))
    ok <- FALSE
  }
  # Refus attendu discordant : l_x rétabli, Refus-paires de l'essai refusé
  # changé (« 2-3 » devient « 3-4 »).
  l[3L] <- ancienne
  ecrire_lignes(l, f)
  e2 <- ESSAIS[[2L]]
  f_p <- file.path(arbre, DOSSIER_TABLES, paste0(e2$identifiant, ".provenance.dcf"))
  p <- readLines(f_p, encoding = "UTF-8", warn = FALSE)
  p[p == "Refus-paires: 2-3"] <- "Refus-paires: 3-4"
  ecrire_lignes(p, f_p)
  cat(sprintf("\n== 3. %s.csv rétabli ; %s.provenance.dcf, « Refus-paires: 2-3 » devient « Refus-paires: 3-4 » : échec attendu sur (d)\n",
              id, e2$identifiant))
  r3 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r3$sortie), sep = "\n")
  ecarts3 <- grep("ECART (", r3$sortie, fixed = TRUE, value = TRUE)
  if (r3$statut != 1L || !length(ecarts3) || !all(grepl(sprintf("ECART (d) %s : ", e2$nom), ecarts3, fixed = TRUE))) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu), %d écart(s), tous attendus en (d) sur %s\n", r3$statut,
                length(ecarts3), e2$nom))
    ok <- FALSE
  }
  p[p == "Refus-paires: 3-4"] <- "Refus-paires: 2-3"
  ecrire_lignes(p, f_p)
  # Format 2 (ADR 0019, point 7.5) : une cellule de l'essai admis changée
  # d'une unité, puis, rétablie, Refus-paires de l'essai refusé changé.
  e3 <- ESSAIS[[3L]]; e4 <- ESSAIS[[4L]]
  f3 <- file.path(arbre, DOSSIER_TABLES, paste0(e3$identifiant, ".csv"))
  l3 <- e3$lignes
  l3[3L] <- "1,900,991"
  ecrire_lignes(l3, f3)
  cat(sprintf("\n== 4. %s.csv (format 2), ligne 3 : « %s » devient « %s » : échec attendu sur (c), (d) et (e)\n",
              e3$identifiant, e3$lignes[3L], l3[3L]))
  r4 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r4$sortie), sep = "\n")
  manquants <- c("c", "d", "e")[!vapply(c("c", "d", "e"), function(s)
    any(grepl(sprintf("ECART (%s) %s : ", s, e3$nom), r4$sortie, fixed = TRUE)), NA)]
  if (r4$statut != 1L || length(manquants)) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu)%s\n", r4$statut,
                if (length(manquants)) sprintf(", aucun écart sur %s", paste(manquants, collapse = ", ")) else ""))
    ok <- FALSE
  }
  ecrire_lignes(e3$lignes, f3)
  f_p4 <- file.path(arbre, DOSSIER_TABLES, paste0(e4$identifiant, ".provenance.dcf"))
  p4 <- readLines(f_p4, encoding = "UTF-8", warn = FALSE)
  p4[p4 == sprintf("Refus-paires: %s", e4$paires)] <- "Refus-paires: 1950:1-2"
  ecrire_lignes(p4, f_p4)
  cat(sprintf("\n== 5. %s.csv rétabli ; %s.provenance.dcf, « Refus-paires: %s » devient « Refus-paires: 1950:1-2 » : échec attendu sur (d)\n",
              e3$identifiant, e4$identifiant, e4$paires))
  r5 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r5$sortie), sep = "\n")
  ecarts5 <- grep("ECART (", r5$sortie, fixed = TRUE, value = TRUE)
  if (r5$statut != 1L || !length(ecarts5) || !all(grepl(sprintf("ECART (d) %s : ", e4$nom), ecarts5, fixed = TRUE))) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu), %d écart(s), tous attendus en (d) sur %s\n", r5$statut,
                length(ecarts5), e4$nom))
    ok <- FALSE
  }
  p4[p4 == "Refus-paires: 1950:1-2"] <- sprintf("Refus-paires: %s", e4$paires)
  ecrire_lignes(p4, f_p4)
  # Format 3 (ADR 0019, point 7.5 ; spécification d'actuary de #273,
  # § 5.9) : un décalage de l'essai changé d'une unité.
  f6 <- file.path(arbre, DOSSIER_TABLES, paste0(ed$identifiant, ".csv"))
  l6 <- ed$lignes
  l6[3L] <- "30,59,-1"
  ecrire_lignes(l6, f6)
  cat(sprintf("\n== 6. %s.provenance.dcf rétabli ; %s.csv (format 3), ligne 3 : « %s » devient « %s » : échec attendu sur (c), (d) et (e)\n",
              e4$identifiant, ed$identifiant, ed$lignes[3L], l6[3L]))
  r6 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r6$sortie), sep = "\n")
  manquants <- c("c", "d", "e")[!vapply(c("c", "d", "e"), function(s)
    any(grepl(sprintf("ECART (%s) ", s), r6$sortie, fixed = TRUE) & grepl(ed$repere, r6$sortie, fixed = TRUE)), NA)]
  if (r6$statut != 1L || length(manquants)) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu)%s\n", r6$statut,
                if (length(manquants)) sprintf(", aucun écart sur %s", paste(manquants, collapse = ", ")) else ""))
    ok <- FALSE
  }
  # Champs vides (#284) : décalage rétabli, puis, dans la provenance des essais
  # admis, Ages et Controle-lecture-ecarts (format 1), Generations et
  # Comparaison-acte-ecarts (format 2), Seconde-source-essai-ecarts (format 3)
  # vidés ; un champ vide passait la présence des champs requis, et un champ
  # -ecarts vide se lisait comme « aucun ». Attendu : ces cinq écarts (b), et,
  # au format 3 seul (les relevés des essais 1 et 2 sont des copies de la
  # table), les trois écarts (e) de la seconde source, devenus non déclarés
  # puisque le champ vide se lit comme aucun écart déclaré ; aucun autre.
  vider_champ <- function(f, motif, vide) {
    p <- readLines(f, encoding = "UTF-8", warn = FALSE)
    k <- grep(motif, p)
    if (length(k) != 1L) stop(sprintf("ligne « %s » introuvable (ou multiple) dans %s", motif, basename(f)))
    # Lignes de suite du champ retirées : le champ est vide, pas seulement sa première ligne.
    suite <- k + seq_len(length(p) - k)
    suite <- suite[cumsum(!grepl("^[ \t]+[^ \t]", p[suite])) == 0L]
    p[k] <- vide
    ecrire_lignes(if (length(suite)) p[-suite] else p, f)
  }
  ecrire_lignes(ed$lignes, f6)
  e1 <- ESSAIS[[1L]]
  f_p1 <- file.path(arbre, DOSSIER_TABLES, paste0(e1$identifiant, ".provenance.dcf"))
  f_p3 <- file.path(arbre, DOSSIER_TABLES, paste0(e3$identifiant, ".provenance.dcf"))
  f_pd <- file.path(arbre, DOSSIER_TABLES, paste0(ed$identifiant, ".provenance.dcf"))
  originales <- lapply(c(f_p1, f_p3, f_pd), readLines, encoding = "UTF-8", warn = FALSE)
  vider_champ(f_p1, "^Ages:", "Ages:")
  vider_champ(f_p3, "^Generations:", "Generations:")
  vider_champ(f_p1, "^Controle-lecture-ecarts:", "Controle-lecture-ecarts:")
  vider_champ(f_p3, "^Comparaison-acte-ecarts:", "Comparaison-acte-ecarts:")
  vider_champ(f_pd, "^Seconde-source-essai-ecarts:", "Seconde-source-essai-ecarts:")
  cat(sprintf("\n== 7. %s.csv rétabli ; « Ages: » vidé dans %s.provenance.dcf, « Generations: » vidé dans %s.provenance.dcf, ainsi que « Controle-lecture-ecarts: », « Comparaison-acte-ecarts: » et « Seconde-source-essai-ecarts: » (%s.provenance.dcf) : échec attendu sur (b), cinq écarts, et trois écarts (e) sur les décalages d'essai\n",
              ed$identifiant, e1$identifiant, e3$identifiant, ed$identifiant))
  r7 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r7$sortie), sep = "\n")
  ecarts7 <- grep("ECART (", r7$sortie, fixed = TRUE, value = TRUE)
  attendus7 <- c(sprintf("  ECART (b) %s : champ vide Ages", e1$nom),
                 sprintf("  ECART (b) %s : champ vide Controle-lecture-ecarts", e1$nom),
                 sprintf("  ECART (b) %s : champ vide Generations", e3$nom),
                 sprintf("  ECART (b) %s : champ vide Comparaison-acte-ecarts", e3$nom))
  # Décalages d'essai : nom non ASCII, repéré par ed$repere (sortie d'un
  # sous-processus sous une locale non UTF-8).
  du_format3 <- grepl(ed$repere, ecarts7, fixed = TRUE)
  # Un écart (e) par ligne en écart de la seconde source, soit chaque côté non
  # vide des écarts déclarés de ESSAI_DECALAGES$ecarts (« 16,29,-3;0,29,-3 » et
  # « ;30,59,-2 » : trois lignes), devenue non déclarée.
  n_e_f3 <- sum(nzchar(unlist(strsplit(ed$ecarts, ";", fixed = TRUE))))
  b_f3 <- ecarts7[du_format3 & grepl("^  ECART \\(b\\) ", ecarts7)]
  e_f3 <- ecarts7[du_format3 & grepl("^  ECART \\(e\\) ", ecarts7)]
  if (r7$statut != 1L || !setequal(ecarts7[!du_format3], attendus7) || sum(!du_format3) != length(attendus7) ||
      length(b_f3) != 1L || !endsWith(b_f3, " : champ vide Seconde-source-essai-ecarts") ||
      length(e_f3) != n_e_f3 || length(e_f3) + length(b_f3) != sum(du_format3)) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu), %d écart(s), attendus : %s ; et, sur les décalages d'essai, un écart (b) champ vide Seconde-source-essai-ecarts et trois écarts (e)\n",
                r7$statut, length(ecarts7), paste(sub("^ +", "", attendus7), collapse = " ; ")))
    ok <- FALSE
  }
  # Rétablissement des provenances (scénarios suivants).
  ecrire_lignes(originales[[1L]], f_p1); ecrire_lignes(originales[[2L]], f_p3); ecrire_lignes(originales[[3L]], f_pd)
  # Âges au-delà de .Machine$integer.max (#283), aux formats 1 et 2. Essais
  # admis (e1, e3) : trois âges consécutifs, le dernier au-delà de la borne
  # (2147483646 à 2147483648) : la suite des âges est valide, seule la borne du
  # moteur est en cause ; sans la borne au contrôle (b), l'écart n'apparaîtrait
  # qu'en (d) et (f), le moteur refusant. Essais refusés (e2, e4) : un âge hors
  # de la suite et au-delà de la borne sur la même ligne (0 puis 3000000000) :
  # le motif de la borne l'emporte sur celui de la suite, comme dans le moteur.
  # Attendu : un écart (b) par table, motif de la borne, à la ligne 4 (essais
  # admis) ou 3 (essais refusés).
  e2 <- ESSAIS[[2L]]; e4 <- ESSAIS[[4L]]
  f1 <- file.path(arbre, DOSSIER_TABLES, paste0(e1$identifiant, ".csv"))
  ecrire_lignes(c("age,lx", "2147483646,90000", "2147483647,89500", "2147483648,88900"), f1)
  ecrire_lignes(c("age,1950,1951", "2147483646,-,1000", "2147483647,900,990", "2147483648,850,980"), f3)
  ecrire_lignes(c("age,lx", "0,100000", "3000000000,99500"), file.path(arbre, DOSSIER_TABLES, paste0(e2$identifiant, ".csv")))
  ecrire_lignes(c("age,1950,1951", "0,1000,1000", "3000000000,990,995"), file.path(arbre, DOSSIER_TABLES, paste0(e4$identifiant, ".csv")))
  cat(sprintf("\n== 8. provenances rétablies ; %s.csv (format 1) et %s.csv (format 2) réécrits sur les âges 2147483646 à 2147483648, %s.csv (format 1) et %s.csv (format 2) sur les âges 0 puis 3000000000 : écart (b) attendu pour chacun, borne du moteur citée\n",
              e1$identifiant, e3$identifiant, e2$identifiant, e4$identifiant))
  r8 <- lancer("--sans-installation")
  cat(sub("^::error", "(échec attendu) error", r8$sortie), sep = "\n")
  attendus8 <- sprintf("  ECART (b) %s : %s/%s.csv : ligne %d : âge %s supérieur au plus grand entier du moteur (%d)",
                       c(e1$nom, e3$nom, e2$nom, e4$nom), DOSSIER_TABLES,
                       c(e1$identifiant, e3$identifiant, e2$identifiant, e4$identifiant),
                       c(4L, 4L, 3L, 3L), c("2147483648", "2147483648", "3000000000", "3000000000"), .Machine$integer.max)
  # Comparaison sur les octets : la sortie du sous-processus est en UTF-8, le
  # marquage d'encodage de ses lignes dépend de la locale du processus courant.
  presents8 <- vapply(attendus8, function(x) any(grepl(x, r8$sortie, fixed = TRUE, useBytes = TRUE)), NA)
  if (r8$statut != 1L || !all(presents8)) {
    cat(sprintf("ECHEC du témoin : code %d (1 attendu), écart(s) (b) attendus : %s\n", r8$statut,
                paste(sub("^ +", "", attendus8), collapse = " ; ")))
    ok <- FALSE
  }
  # Identite-ecarts de la table unique muni d'un écart fictif (âge 60,
  # génération 1950, cellules 1 et 2), tables d'essai rétablies : le contrôle
  # (h) de bout en bout, sur la provenance lue dans l'arbre, doit le donner
  # déclaré, non constaté, et seul.
  for (x in list(e1, e2, e3, e4)) ecrire_lignes(x$lignes, file.path(arbre, DOSSIER_TABLES, paste0(x$identifiant, ".csv")))
  if (id_u %in% decl$identifiant) {
    f_pu <- file.path(arbre, DOSSIER_TABLES, paste0(id_u, ".provenance.dcf"))
    vider_champ(f_pu, "^Identite-ecarts:", "Identite-ecarts: 60,1950,1,2")
    cat(sprintf("\n== 9. tables d'essai rétablies ; %s.provenance.dcf, Identite-ecarts réécrit « 60,1950,1,2 » : échec attendu sur (h), un seul écart\n", id_u))
    r9 <- lancer("--sans-installation")
    cat(sub("^::error", "(échec attendu) error", r9$sortie), sep = "\n")
    ecarts9 <- grep("ECART (", r9$sortie, fixed = TRUE, value = TRUE)
    # Comparaison sur les octets (sortie du sous-processus en UTF-8 ; enc2utf8()
    # échapperait la chaîne attendue sous une locale non UTF-8).
    attendu9 <- "  ECART (h) écart 60,1950,1,2 déclaré (Identite-ecarts), non constaté"
    if (r9$statut != 1L || length(ecarts9) != 1L || !identical(charToRaw(ecarts9), charToRaw(attendu9))) {
      cat(sprintf("ECHEC du témoin : code %d (1 attendu), %d écart(s), seul attendu : %s\n", r9$statut, length(ecarts9),
                  sub("^ +", "", attendu9)))
      ok <- FALSE
    }
    # Même champ, la ligne écrite deux fois : écart (b) de la boucle (b) de
    # controler() (controler_ecarts_identite(), indépendant de (h)), puis, de
    # (h), l'écart déclaré non constaté une seule fois ; aucun autre.
    vider_champ(f_pu, "^Identite-ecarts:", "Identite-ecarts: 60,1950,1,2\n 60,1950,1,2")
    cat(sprintf("\n== 9 bis. %s.provenance.dcf, Identite-ecarts : « 60,1950,1,2 » écrit deux fois : échec attendu, un écart (b) puis un écart (h)\n", id_u))
    r9b <- lancer("--sans-installation")
    cat(sub("^::error", "(échec attendu) error", r9b$sortie), sep = "\n")
    ecarts9b <- grep("ECART (", r9b$sortie, fixed = TRUE, value = TRUE)
    attendus9b <- c(sprintf("  ECART (b) %s : écart 60,1950,1,2 déclaré plus d'une fois (Identite-ecarts)", decl$nom[decl$identifiant == id_u]),
                    attendu9)
    if (r9b$statut != 1L || length(ecarts9b) != 2L || !identical(lapply(ecarts9b, charToRaw), lapply(attendus9b, charToRaw))) {
      cat(sprintf("ECHEC du témoin : code %d (1 attendu), %d écart(s), attendus : %s\n", r9b$statut, length(ecarts9b),
                  paste(sub("^ +", "", attendus9b), collapse = " ; ")))
      ok <- FALSE
    }
  } else cat(sprintf("\n== 9. %s non déclarée : écart fictif d'Identite-ecarts sans objet\n", id_u))
  unlink(arbre, recursive = TRUE)
  cat("\n== 10. contrôle (h) et champs attendus de (b), dans ce processus, sur des grilles et des noms de champs forgés\n")
  if (!temoin_identite()) ok <- FALSE
  cat("\n== 11. suite des âges (defaut_ages()), dans ce processus, sur des fichiers forgés d'âges de six chiffres\n")
  if (!temoin_ages()) ok <- FALSE
  if (ok) cat(paste("\nTémoin : arbre intact admis ; l_x changé d'une unité détecté sur (c), (d) et (e), code 1 ;",
                    "paires d'un refus attendu discordantes détectées sur (d), code 1 ; de même au format 2 ;",
                    "décalage changé d'une unité détecté sur (c), (d) et (e) au format 3, code 1 ;",
                    "champs Ages, Generations, Controle-lecture-ecarts, Comparaison-acte-ecarts et Seconde-source-essai-ecarts vidés détectés sur (b), code 1 ;",
                    "âge au-delà de .Machine$integer.max détecté sur (b) aux formats 1 et 2, code 1 ;",
                    "contrôle (h) exécuté sur l'arbre intact ; écart fictif d'Identite-ecarts détecté seul sur (h), code 1 ; écrit deux fois, détecté en (b) puis en (h), code 1 ;",
                    "âge de suite cité en chiffres (jamais « 2e+05 ») aux formats 1 et 2 ;",
                    "identité de la table unique (h) admise exacte, ses défauts (h1 à h4, écarts constatés ou déclarés) détectés ; Identite-* inconnus hors de la table unique,",
                    "requis pour elle et tenant lieu de seconde source.\nOK\n"))
  ok
}

# Témoin de defaut_ages(), dans ce processus : fichiers forgés dont l'âge de la
# ligne en défaut a six chiffres (200000 : as.character(200000) donne
# « 2e+05 »), aux formats 1 et 2 ; suite valide sans défaut ; borne du moteur.
temoin_ages <- function() {
  ok <- TRUE
  verifier <- function(obtenu, attendu, cas) {
    if (!identical(obtenu, attendu)) {
      cat(sprintf("ECHEC du témoin (âges) : %s\n    attendu : %s\n    obtenu : %s\n", cas, paste(attendu, collapse = " | "),
                  paste(obtenu, collapse = " | ")))
      ok <<- FALSE
    }
  }
  lire <- function(lignes, format) {
    f <- tempfile(fileext = ".csv"); on.exit(unlink(f))
    ecrire_lignes(lignes, f)
    lire_format(f, format)$defaut
  }
  verifier(lire(c("age,lx", "100000,100", "200000,90"), 1L), "ligne 3 : âge 200000 hors de la suite croissante et consécutive",
           "format 1, âge 200000 hors de la suite")
  verifier(lire(c("age,1950", "100000,1000", "200000,990"), 2L), "ligne 3 : âge 200000 hors de la suite croissante et consécutive",
           "format 2, âge 200000 hors de la suite")
  verifier(lire(c("age,lx", "100000,100", "100001,90"), 1L), NULL, "format 1, suite valide de six chiffres")
  verifier(lire(c("age,1950", "100000,1000", "100001,990"), 2L), NULL, "format 2, suite valide de six chiffres")
  verifier(lire(c("age,lx", "0,100", "3000000000,90"), 1L),
           sprintf("ligne 3 : âge 3000000000 supérieur au plus grand entier du moteur (%d)", .Machine$integer.max),
           "format 1, borne du moteur citée en chiffres")
  verifier(defaut_ages(c(2, 3, 5), c("2", "3", "5")), "ligne 4 : âge 5 hors de la suite croissante et consécutive",
           "defaut_ages(), suite rompue")
  verifier(defaut_ages(c(2, 3, 4), c("2", "3", "4")), NULL, "defaut_ages(), suite valide")
  if (ok) cat("  (âges) témoin : âge de suite cité en chiffres aux formats 1 et 2, suite valide admise, borne du moteur citée\n")
  ok
}

# Témoin du contrôle (h) et des champs attendus de (b) (spécification
# d'actuary-approfondi, étape (0')(b) de B23, § 2 et 3), dans ce processus.
# Grilles forgées, valeurs calculées à la main (règle (b), s = 3 H + 2 F) :
# âge 0, 3000 + 2000 = 5000, soit 1000 ; (1, 1950) 33 + 40 = 73, 14 reste 3,
# soit 15 ; (1, 1951) H « - » (0), F 5 : 10, soit 2 ; (1, 1952) 2700 + 1900 =
# 4600, soit 920 ; (2, 1950) H « - », F 1 : 2, 0 reste 2, soit 0 ; (2, 1951)
# « - » des deux côtés, « - » ; (2, 1952) 2400 + 1800 = 4200, soit 840.
# Catégories : 6 deux valeurs, 2 H « - » seul, 0 F « - » seul, 1 deux « - » ;
# arrondi différent de la troncature sur 1 cellule (73) des 8 à valeur ; H
# « - » seul calculée nulle : 1 (2, 1950). Cellules tenant lieu de A2 :
# (0, 1950) et (1, 1952), à valeur dans les trois grilles.
temoin_identite <- function() {
  grille <- function(l) lire_grille(l)
  a2 <- data.frame(age = c(0, 1), generation = c(1950, 1952))
  gh <- grille(c("age,1950,1951,1952", "0,1000,1000,1000", "1,11,-,900", "2,-,-,800"))
  gf <- grille(c("age,1950,1951,1952", "0,1000,1000,1000", "1,20,5,950", "2,1,-,900"))
  gu <- c("age,1950,1951,1952", "0,1000,1000,1000", "1,15,2,920", "2,0,-,840")
  ids <- IDENTITE_TABLE_UNIQUE
  # Les lignes ECART des essais sont réécrites « (écart attendu) » : un journal
  # vert ne montre aucun ECART nu ; le verdict porte sur le vecteur `ecarts`.
  essai <- function(u, h = gh, f = gf, declares = "aucun", a2_ = a2, formats = list(2L, 2L, 2L), sans_provenance = character(0)) {
    ecarts <<- character(0)
    g <- list(list(nom = "UNIQUE", format = formats[[1L]], tab = grille(u), champs = list(`Identite-ecarts` = declares)),
              list(nom = "H", format = formats[[2L]], tab = h, champs = list()),
              list(nom = "F", format = formats[[3L]], tab = f, champs = list()))
    names(g) <- ids
    if (is.null(f)) g[[ids[["f"]]]] <- NULL  # TGF05 non déclarée
    # Fichier de provenance absent : grille comme controler() la remplit.
    for (id in sans_provenance) g[[id]] <- list(nom = g[[id]]$nom, format = g[[id]]$format, tab = NULL, champs = list(), provenance = FALSE)
    sortie <- utils::capture.output(controler_identite(g, a2_))
    cat(sub("^  ECART ", "  (écart attendu) ", sortie), sep = "\n")
    e <- ecarts; ecarts <<- character(0); e
  }
  ok <- TRUE
  verifier <- function(obtenu, attendu, cas) {
    if (!identical(obtenu, attendu)) {
      cat(sprintf("ECHEC du témoin (h) : %s\n    attendu : %s\n    obtenu : %s\n", cas, paste(attendu, collapse = " | "),
                  paste(obtenu, collapse = " | ")))
      ok <<- FALSE
    }
  }
  h4 <- function(x) sprintf("(h) cellule(s) de A2 hors de la grille ou sans valeur dans l'une des trois grilles (h4) : %s", x)
  r <- identite_table_unique(grille(gu), gh, gf, a2)
  verifier(list(r$categories, r$ecarts, r$arrondi, r$h_tiret_nulles, r$defauts),
           list(c(deux_valeurs = 6L, h_tiret_seul = 2L, f_tiret_seul = 0L, deux_tirets = 1L), character(0),
                c(discriminant = 1L, valeurs = 8L), 1L, character(0)), "décomptes de l'identité exacte")
  verifier(essai(gu), character(0), "identité exacte refusée")
  gu_change <- replace(gu, 3L, "1,14,2,920")
  verifier(essai(gu_change), "(h) écart 1,1950,14,15 constaté, non déclaré (Identite-ecarts)", "cellule changée")
  verifier(essai(gu, declares = "1,1950,14,15"), "(h) écart 1,1950,14,15 déclaré (Identite-ecarts), non constaté",
           "écart déclaré non constaté")
  # Écart déclaré deux fois et ligne déclarée mal formée : écarts (b) de
  # controler_ecarts_identite(), indépendants de (h) (qui compare aux seules
  # lignes bien formées, l'écart déclaré deux fois étant constaté et déclaré).
  # Champ absent : aucun écart ni en (b) (champs_table() le signale) ni en (h).
  # Champ vide : (h) ne le voit pas, champs_vides() le refuse en (b) (R4).
  essai_b <- function(declares) {
    ecarts <<- character(0)
    sortie <- utils::capture.output(controler_ecarts_identite("UNIQUE", list(`Identite-ecarts` = declares)))
    cat(sub("^  ECART ", "  (écart attendu) ", sortie), sep = "\n")
    e <- ecarts; ecarts <<- character(0); e
  }
  doublon <- "1,1950,14,15\n1,1950,14,15"
  forme <- "1;1950;14;15"
  verifier(essai(gu_change, declares = doublon), character(0), "écart déclaré deux fois : (h) seul")
  verifier(essai_b(doublon), "(b) UNIQUE : écart 1,1950,14,15 déclaré plus d'une fois (Identite-ecarts)", "écart déclaré deux fois")
  verifier(essai(gu, declares = forme), character(0), "ligne déclarée mal formée : (h) seul")
  verifier(essai_b(forme),
           sprintf("(b) UNIQUE : écart déclaré mal formé « %s » (Identite-ecarts ; « <âge>,<génération>,<cellule table unique>,<cellule calculée> » attendu)", forme),
           "ligne déclarée mal formée")
  verifier(essai(gu_change, declares = forme), "(h) écart 1,1950,14,15 constaté, non déclaré (Identite-ecarts)",
           "ligne mal formée, écart constaté non déclaré")
  verifier(essai_b("aucun\n1,1950,14,15"),
           "(b) UNIQUE : écart déclaré mal formé « aucun » (Identite-ecarts ; « <âge>,<génération>,<cellule table unique>,<cellule calculée> » attendu)",
           "« aucun » mêlé à une ligne")
  verifier(essai_b("aucun"), character(0), "« aucun » seul")
  verifier(essai_b("1,1950,14,15\n2,1951,-,3"), character(0), "deux lignes bien formées, dont une cellule « - »")
  verifier(essai(gu, declares = NA_character_), character(0), "champ Identite-ecarts absent : aucun écart (h)")
  verifier(essai_b(NA_character_), character(0), "champ Identite-ecarts absent : aucun écart (b) de forme")
  verifier(essai(gu, declares = ""), character(0), "champ Identite-ecarts vide : (h) ne le voit pas")
  verifier(champs_vides(list(`Identite-ecarts` = ""), CHAMPS_IDENTITE), "Identite-ecarts", "champ Identite-ecarts vide : refusé en (b)")
  # (2, 1951) : H 5, F « - » (compté 0) : 15, soit 3. Cellule tenant lieu de
  # A2 : « - » dans TGF05 seule (h3 et h4).
  gh2 <- grille(c("age,1950,1951,1952", "0,1000,1000,1000", "1,11,-,900", "2,-,5,800"))
  verifier(essai(replace(gu, 4L, "2,0,3,840"), h = gh2),
           "(h) 1 cellule(s) où TGF05 porte « - » et TGH05 une valeur (0 attendu ; h3) : 2,1951", "« - » de TGF05 seul")
  verifier(essai(replace(gu, 4L, "2,0,3,840"), h = gh2, a2_ = data.frame(age = 2, generation = 1951)),
           c("(h) 1 cellule(s) où TGF05 porte « - » et TGH05 une valeur (0 attendu ; h3) : 2,1951", h4("2,1951")),
           "cellule de A2 à « - » dans TGF05 seule")
  # Cellule tenant lieu de A2 à « - » dans TGH05 seule (1, 1951), puis dans la
  # table unique seule (1, 1952 : « - » au lieu de 920, écart déclaré).
  verifier(essai(gu, a2_ = data.frame(age = 1, generation = 1951)), h4("1,1951"), "cellule de A2 à « - » dans TGH05 seule")
  verifier(essai(replace(gu, 3L, "1,15,2,-"), declares = "1,1952,-,920", a2_ = data.frame(age = 1, generation = 1952)),
           h4("1,1952"), "cellule de A2 à « - » dans la table unique seule")
  # (i) Table unique privée de sa dernière ligne, puis munie d'un âge de plus
  # que les sources : domaines différents (h2).
  verifier(essai(gu[-4L]), sprintf("(h) domaine de %s différent de celui de la table unique : âge 2 dans l'une seulement (h2)",
                                   c("TGH05", "TGF05")), "table unique privée de sa dernière ligne")
  verifier(essai(c(gu, "3,1,1,1")), sprintf("(h) domaine de %s différent de celui de la table unique : âge 3 dans l'une seulement (h2)",
                                           c("TGH05", "TGF05")), "table unique munie d'un âge de plus")
  # (ii) Table unique déclarée, TGH05 au format 1, TGF05 non déclarée : échec,
  # pas « sans objet » ; TGH05 sans format déclaré ; TGH05 illisible (h1).
  verifier(essai(gu, f = NULL, formats = list(2L, 1L, NULL)),
           c(sprintf("(h) %s déclarée au format 1, 2 attendu", ids[["h"]]), sprintf("(h) %s déclarée, %s non déclarée", ids[["unique"]], ids[["f"]])),
           "table unique déclarée sans ses deux sources au format 2")
  verifier(essai(gu, formats = list(2L, NULL, 2L)), sprintf("(h) %s déclarée au format absent, 2 attendu", ids[["h"]]),
           "TGH05 sans format déclaré")
  verifier(essai(gu, h = list(defaut = "illisible (témoin)")),
           sprintf("(h) %s : fichier de table illisible au format 2 (h1) : illisible (témoin)", ids[["h"]]), "TGH05 illisible")
  verifier(essai(gu, sans_provenance = ids[["h"]]),
           sprintf("(h) %s : fichier de provenance absent, (h) non exécuté", ids[["h"]]), "TGH05 sans fichier de provenance")
  # Cellules de A2 : hors de la grille (coordonnées de CELLULES_A2) ; « - »
  # dans les trois grilles (2, 1951) (h4).
  verifier(essai(gu, a2_ = CELLULES_A2), h4(paste(sprintf("117,%d", 1955:1965), collapse = " ; ")),
           "cellules de A2 hors de la grille")
  verifier(essai(gu, a2_ = data.frame(age = c(0, 2), generation = c(1950, 1951))), h4("2,1951"), "cellule de A2 sans valeur")
  # Champs attendus (champs_attendus(), par (identifiant, format)) : (iii)
  # Identite-* sur une table d'essai, ou sur l'identifiant de la table unique
  # au format 1 : champs inconnus, seconde source requise ; (iv) table unique
  # au format 2 sans Identite-* ni Seconde-source* : champs requis absents ;
  # avec Identite-* et sans Seconde-source* : admise (substitution, M486).
  base2 <- c(CHAMPS_REQUIS, CHAMPS_FORMAT2_REQUIS)
  essai_ss <- c("Seconde-source-essai", paste0("Seconde-source-essai", SUFFIXES_GROUPE))
  verifier(champs_table(c(base2, essai_ss, CHAMPS_IDENTITE), ESSAIS[[3L]]$identifiant, 2L)$defauts,
           sprintf("champ inconnu %s", CHAMPS_IDENTITE), "Identite-* sur une table d'essai")
  verifier(champs_table(c(CHAMPS_REQUIS, CHAMPS_IDENTITE), ids[["unique"]], 1L)$defauts,
           c("aucune seconde source (champs Seconde-source*)", sprintf("champ inconnu %s", CHAMPS_IDENTITE)),
           "Identite-* sur la table unique déclarée au format 1")
  verifier(champs_table(base2, ids[["unique"]], 2L)$defauts, sprintf("champ requis absent %s", CHAMPS_IDENTITE),
           "table unique sans Identite-* ni Seconde-source*")
  verifier(champs_table(c(base2, CHAMPS_IDENTITE), ids[["unique"]], 2L)$defauts, character(0),
           "table unique avec Identite-*, sans Seconde-source*")
  if (ok) cat(paste("  (h) témoin : identité exacte admise ; cellule changée, écart déclaré non constaté, écart déclaré deux fois (b),",
                    "ligne déclarée mal formée (b), champ Identite-ecarts absent sans second écart (h), vide refusé en (b), « - » de TGF05 seul, table unique privée de sa dernière ligne ou munie d'un âge",
                    "de plus, table unique sans ses deux sources au format 2, source sans format déclaré, sans fichier de provenance",
                    "ou illisible, cellules",
                    "de A2 hors de la grille ou à « - » dans une, ou dans les trois grilles détectés ; Identite-* inconnus hors",
                    "de la table unique au format 2, requis pour elle, tenant lieu de seconde source\n"))
  ok
}

# --- point d'entrée -------------------------------------------------------------

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  options_ <- args[startsWith(args, "--")]
  racine_ <- c(args[!startsWith(args, "--")], ".")[1L]
  if ("--temoin" %in% options_) {
    ok_ <- temoin(racine_)
    if (!ok_) { cat("::error title=Tables embarquées::témoin en échec\n"); quit(save = "no", status = 1L) }
  } else {
    controler(racine_, installation = !"--sans-installation" %in% options_)
    if (length(ecarts)) {
      cat(sprintf("\nECHEC : %d écart(s)\n", length(ecarts)))
      cat(sprintf("::error title=Tables embarquées::%d écart(s), dont %s\n", length(ecarts), ecarts[1L]))
      quit(save = "no", status = 1L)
    }
    cat("\nOK : tables embarquées conformes à l'ADR 0018\n")
  }
}
