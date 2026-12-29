# -----------------------------------------------------------------------------
#  tests/contre_verification/releve_couche_texte_joue.R : relevé figé de la
#  couche texte des extraits du Journal officiel de l'Union européenne
#  (directive 2009/138/CE, art. 76 et 77 ; règlement délégué (UE) 2015/35,
#  art. 22), pour les tests de citation (issue #544 ; ADR 0002, troisième et
#  cinquième annotations, M741 ; E2.26)
#
#  HORS CI ET HORS BATTERIE : lancé à la main, depuis la racine du dépôt, sur
#  un poste muni de pdftotext (poppler) ; la CI n'a pas cet outil et lit le
#  relevé versé (tests/contre_verification/releve_couche_texte_joue.csv), après
#  avoir contrôlé l'empreinte des deux PDF par sha256sum, repli en R base en
#  son absence (M16 de tests/unitaires/test_marge.R, sha256_joue()). La couche
#  texte ne sert qu'à la comparaison (E2.26) : elle n'est pas une source ; la
#  lecture de référence est l'image du fac-similé (pdftoppm), contrôlée par
#  regulatory.
#
#  Pièces (docs/sources/, SHA-256 contrôlés en R base avant lecture ; ce sont
#  ceux de docs/sources/README.md) :
#    - joue_2009-12-17_L335_directive-2009-138_art76-77.pdf (3 p. : L 335/1,
#      L 335/45, L 335/46) ;
#    - joue_2015-01-17_L12_rd-2015-35_art22.pdf (2 p. : L 12/1, L 12/32).
#
#  Passages relevés (décision du mainteneur B7 (a)) : directive, art. 76, § 4 ;
#  art. 77, § 1 ; art. 77, § 2, premier (#531, M1270) et deuxième alinéas en entier ; règlement délégué,
#  art. 22, § 1 en entier (phrase introductive, points a) à e), alinéa final)
#  et § 2. Une ligne par passage (une ligne par point pour l'art. 22, § 1).
#  Les titres (p. 1) et l'art. 21 ne sont pas relevés.
#
#  Règles de relevé (lecture de regulatory, #544, B60 (0')(i)) :
#    1. pdftotext en mode par défaut, page par page (-f p -l p), jamais
#       -layout : la directive est sur deux colonnes, -layout les entrelace ;
#    2. les lignes d'un passage sont jointes par une espace ; le tiret
#       conditionnel U+00AD de fin de ligne est retiré sans espace
#       (« pru / dente » -> « prudente ») ; aucun U+00AD ne doit rester ;
#    3. les apostrophes sont relevées brutes : la couche texte rend U+2019
#       pour la directive et U+0027 pour le règlement délégué, alors que
#       l'image imprime U+2019 dans les deux pièces (limite connue de la
#       couche texte) ; toute normalisation est faite et déclarée par le test
#       qui lit le relevé, jamais ici ;
#    4. les espaces doubles sont réduites à une (le décompte des réductions
#       est écrit sur la sortie standard) ; aucune autre normalisation ;
#    5. le numéro de paragraphe (« 2. », ligne seule, ou « 1. » en tête de
#       ligne) et l'étiquette de point (« (a) ») ne font pas partie du texte :
#       ils sont des colonnes du relevé.
#  Un passage est délimité par une ligne de début et une ligne de fin
#  (expressions régulières, dans la région de la page qui suit, s'il y en a
#  une, la ligne d'ancrage) ; le début doit se trouver une fois exactement,
#  la fin au moins une fois à partir du début ; le folio JO de la page est
#  contrôlé sur la couche texte. Tout écart arrête le script (code 1).
#
#  Sortie : tests/contre_verification/releve_couche_texte_joue.csv (ou le
#  chemin donné en argument) : en-tête en lignes « # » (script, date, version
#  de R et de pdftotext, SHA-256 des PDF, commande, règles), ligne de titres
#  de colonnes, puis une ligne par passage :
#    piece, sha256, page_extrait, folio_jo, article, paragraphe,
#    alinea_ou_point, texte
#  `texte` entre guillemets (un guillemet doublé), UTF-8, fins de ligne LF.
#  `alinea_ou_point` : unique, alinea_1, alinea_2, introduction, point_a à point_e,
#  alinea_final.
#
#  Usage : Rscript tests/contre_verification/releve_couche_texte_joue.R [sortie]
# -----------------------------------------------------------------------------

local({

args <- commandArgs(trailingOnly = TRUE)
SORTIE <- if (length(args)) args[1L] else file.path("tests", "contre_verification", "releve_couche_texte_joue.csv")
DIR_SOURCES <- file.path("docs", "sources")

DIRECTIVE <- "joue_2009-12-17_L335_directive-2009-138_art76-77.pdf"
REGLEMENT <- "joue_2015-01-17_L12_rd-2015-35_art22.pdf"
EMPREINTES <- c(DIRECTIVE = "3a7c0cad9bf9b01ead6a1ffff773c9fd38918130c1133bb33cb7612bd004070a",
                REGLEMENT = "349bd9b97b39198be4b86fc8ef9664019d748577a8fa8f41a6357a6f471fc662")
names(EMPREINTES) <- c(DIRECTIVE, REGLEMENT)

# Les motifs sont ASCII (« . » tient lieu de lettre accentuée ou d'apostrophe) ;
# les sorties sont des octets UTF-8, quelle que soit la locale.
echec <- function(msg) {
  writeLines(enc2utf8(paste0("ECHEC : ", msg)), stderr(), useBytes = TRUE)
  quit(save = "no", status = 1L)
}
if (!isTRUE(l10n_info()[["UTF-8"]])) echec("locale non UTF-8 (lancer sous LC_ALL=C.UTF-8)")

# --- SHA-256 (FIPS 180-4) en R base : exemplaire unique sha256_r_base.R ---------
# Le lanceur de R remplace chaque espace des arguments par « ~+~ » dans --file=.
script_ <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)
if (length(script_) != 1L) echec("sha256_r_base.R : dossier du script introuvable (lancer par Rscript)")
sha_ <- file.path(dirname(script_), "tables", "sha256_r_base.R")
if (!file.exists(sha_)) echec(sprintf("%s : fichier absent", sha_))
source(sha_, local = TRUE)

for (p in names(EMPREINTES)) {
  f <- file.path(DIR_SOURCES, p)
  if (!file.exists(f)) echec(sprintf("%s : pièce absente (lancer depuis la racine du dépôt)", f))
  m <- sha256(readBin(f, "raw", file.size(f)))
  if (!identical(m, unname(EMPREINTES[p]))) echec(sprintf("%s : SHA-256 %s au lieu de %s", p, m, EMPREINTES[p]))
}

# --- pdftotext, mode par défaut, une page --------------------------------------
version <- system2("pdftotext", "-v", stdout = TRUE, stderr = TRUE)
version <- sub("^pdftotext version ", "", version[1L])
page_texte <- function(piece, page) {
  r <- suppressWarnings(system2("pdftotext", c("-f", page, "-l", page, shQuote(file.path(DIR_SOURCES, piece)), "-"),
                                stdout = TRUE, stderr = FALSE))
  if (!is.null(attr(r, "status"))) echec(sprintf("pdftotext en échec sur %s, p. %d", piece, page))
  Encoding(r) <- "UTF-8"
  if (!all(validUTF8(r))) echec(sprintf("%s, p. %d : sortie de pdftotext non UTF-8", piece, page))
  gsub("\f", "", r, fixed = TRUE)
}

# --- passages ------------------------------------------------------------------
# piece, page de l'extrait, folio JO, article, paragraphe, alinéa ou point,
# début, fin, ancre (NA : toute la page), préfixe à retirer du début (NA : aucun).
P <- function(piece, page, folio, article, par, alinea, debut, fin, ancre = NA_character_, retirer = NA_character_)
  list(piece = piece, page = page, folio = folio, article = article, par = par, alinea = alinea,
       debut = debut, fin = fin, ancre = ancre, retirer = retirer)
RD <- function(alinea, debut, fin, par = "1", retirer = NA_character_)
  P(REGLEMENT, 2L, "L 12/32", "22", par, alinea, debut, fin, ancre = "^Article 22$", retirer = retirer)
POINT <- function(x, fin) RD(paste0("point_", x), sprintf("^\\(%s\\) ", x), fin, retirer = sprintf("^\\(%s\\) ", x))
PASSAGES <- list(
  P(DIRECTIVE, 2L, "L 335/45", "76", "4", "unique",
    "^Les provisions techniques sont calcul", "^dente, fiable et objective\\.$"),
  P(DIRECTIVE, 2L, "L 335/45", "77", "1", "unique",
    "^1\\. La valeur des provisions techniques est", "aux paragraphes 2 et 3\\.$", retirer = "^1\\. "),
  P(DIRECTIVE, 3L, "L 335/46", "77", "2", "alinea_1",
    "^La meilleure estimation correspond", "^risque pertinents\\.$"),
  P(DIRECTIVE, 3L, "L 335/46", "77", "2", "alinea_2",
    "^Le calcul de la meilleure estimation est fond", "pertinentes\\.$"),
  RD("introduction", "^Des hypoth.ses ne sont consid", "suivantes:$"),
  POINT("a", "pertinentes existantes;$"),
  POINT("b", "identifi.es;$"),
  POINT("c", "d.tenant le portefeuille;$"),
  POINT("d", "sans changements arbitraires;$"),
  POINT("e", "flux de tr.sorerie\\.$"),
  RD("alinea_final", "^Aux fins du point c\\)", "sans utiliser ces informations\\.$"),
  RD("unique", "^Seules des hypoth.ses conformes au paragraphe 1", "2009/138/CE\\.$", par = "2")
)

pages <- list()
page_de <- function(piece, page) {
  cle <- paste(piece, page)
  if (is.null(pages[[cle]])) pages[[cle]] <<- page_texte(piece, page)
  pages[[cle]]
}
reductions <- 0L
U00AD <- "\u00ad"
lire <- function(p) {
  l <- page_de(p$piece, p$page)
  if (!any(l == p$folio)) echec(sprintf("%s, p. %d : folio « %s » introuvable", p$piece, p$page, p$folio))
  region <- seq_along(l)
  if (!is.na(p$ancre)) {
    a <- grep(p$ancre, l)
    if (length(a) != 1L) echec(sprintf("%s, p. %d : ancre « %s » trouvée %d fois", p$piece, p$page, p$ancre, length(a)))
    region <- region[region > a]
  }
  d <- region[grepl(p$debut, l[region])]
  if (length(d) != 1L) echec(sprintf("art. %s, § %s, %s : début « %s » trouvé %d fois", p$article, p$par, p$alinea, p$debut, length(d)))
  f <- region[region >= d & grepl(p$fin, l[region])]
  if (!length(f)) echec(sprintf("art. %s, § %s, %s : fin « %s » introuvable", p$article, p$par, p$alinea, p$fin))
  s <- l[d:f[1L]]
  if (!is.na(p$retirer)) s[1L] <- sub(p$retirer, "", s[1L])
  # Jonction : U+00AD de fin de ligne retiré sans espace, sinon une espace.
  texte <- s[1L]
  for (x in s[-1L]) texte <- if (endsWith(texte, U00AD)) paste0(substr(texte, 1L, nchar(texte) - 1L), x) else paste(texte, x)
  if (grepl(U00AD, texte, fixed = TRUE)) echec(sprintf("art. %s, § %s, %s : U+00AD hors fin de ligne", p$article, p$par, p$alinea))
  if (grepl(" {2,}", texte)) {
    reductions <<- reductions + lengths(regmatches(texte, gregexpr(" {2,}", texte)))
    texte <- gsub(" {2,}", " ", texte)
  }
  if (grepl("^ | $", texte) || !nzchar(texte)) echec(sprintf("art. %s, § %s, %s : texte vide ou espace en bordure", p$article, p$par, p$alinea))
  c(p$piece, EMPREINTES[[p$piece]], as.character(p$page), p$folio, p$article, p$par, p$alinea,
    paste0("\"", gsub("\"", "\"\"", texte, fixed = TRUE), "\""))
}
lignes <- vapply(PASSAGES, function(p) paste(lire(p), collapse = ","), "")

# --- en-tête et écriture -------------------------------------------------------
entete <- c(
  "# relevé figé de la couche texte des extraits du JOUE (issue #544)",
  "# script : tests/contre_verification/releve_couche_texte_joue.R (hors CI)",
  sprintf("# date : %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S UTC", tz = "UTC")),
  sprintf("# R : %s", R.version.string),
  sprintf("# pdftotext : version %s (poppler)", version),
  "# commande : pdftotext -f <page> -l <page> <pièce> - (mode par défaut, jamais -layout), une page à la fois",
  sprintf("# pièce : %s ; SHA-256 %s", DIRECTIVE, EMPREINTES[[DIRECTIVE]]),
  sprintf("# pièce : %s ; SHA-256 %s", REGLEMENT, EMPREINTES[[REGLEMENT]]),
  "# règles : lignes jointes par une espace ; U+00AD de fin de ligne retiré sans espace ; apostrophes brutes",
  "#   (U+2019 pour la directive, U+0027 pour le règlement délégué ; l'image imprime U+2019 dans les deux pièces,",
  "#   limite connue de la couche texte) ; espaces doubles réduites ; numéro de paragraphe et étiquette de point",
  "#   hors du texte (colonnes) ; aucune autre normalisation (la normalisation des apostrophes est déclarée par le test)",
  sprintf("# espaces doubles réduites : %d", reductions),
  "# statut : la couche texte ne sert qu'à la comparaison (E2.26) ; contrôle contre l'image : regulatory",
  "# lecture : les lignes « # » sont à ignorer ; le texte est entre guillemets, un guillemet est doublé",
  "piece,sha256,page_extrait,folio_jo,article,paragraphe,alinea_ou_point,texte")
octets <- charToRaw(paste0(enc2utf8(c(entete, lignes)), "\n", collapse = ""))
con <- file(SORTIE, "wb")
writeBin(octets, con)
close(con)
writeLines(enc2utf8(sprintf("%s : %d passages ; espaces doubles réduites : %d ; pdftotext %s",
                            SORTIE, length(lignes), reductions, version)), useBytes = TRUE)

})
