# -----------------------------------------------------------------------------
#  tests/controles/locale_c.R : tablexp installé et exécuté sous la locale C
#  (issue #66 ; ADR 0007, point 11 et annotation du 19/10/2026 ; M54, M59 (c))
#
#  Les batteries installent toujours tablexp en UTF-8 (installer_tablexp(),
#  tests/harnais.R) : sans ce contrôle, une régression qui n'apparaît que sous
#  la locale C (paquet installé en C, session en C) passerait la CI. Défauts
#  de cette nature déjà trouvés par lancement manuel : ecrire_fiche() refusée,
#  échecs unitaires, unite_exposition (revue finale de B4).
#
#  Déroulement :
#    1. R CMD INSTALL de l'arbre de travail dans deux bibliothèques
#       temporaires : l'une sous LC_ALL=C (LANG et LC_CTYPE=C aussi), l'autre
#       sous la première locale UTF-8 disponible (C.UTF-8, C.utf8,
#       en_US.UTF-8 : sondée comme le harnais) ;
#    2. dans un sous-processus par bibliothèque, sous la locale de son
#       installation, qui vérifie d'abord que la session est bien en C (resp.
#       en UTF-8) : pour tous les plans de plans_reference() (de
#       tests/reference/outils_reference.R, sur l'entrée de chaque plan :
#       jeu_reference() ; jeu_reference_defauts() pour R9 et R22 ;
#       agregats_reference() pour R13 (#169) et R17 ; stocks_reference() pour
#       R14 (#180) ; stocks_multi_reference() pour R30 et R34 (#644), multi_reference() pour
#       R31 (#190) et montants_reference() pour R32 (#627)
#       et R33 (#632, #633)), construire_table(), puis
#       ecrire_fiche(x$fiche) et ecrire_plan(x$fiche$plan), relus par
#       lire_fiche() et lire_plan() : aller-retour identical(), et réécriture
#       de l'objet relu identique octet à octet au texte écrit ; rapport figé
#       ecrire_rapport(x) (#87, C1) ; pour R1, rejouer_fiche() sur la fiche
#       relue : chaînes non ASCII du bilan marquées UTF-8 (#86), dont celles
#       des verdicts et des lignes 1 et 6 pour un nom non ASCII de la fiche,
#       une classe des données non ASCII, à LF ou à octet invalide et un nom
#       de fichier de provenance non ASCII (bilans_non_ascii(), #142), et
#       des empreintes du code et du résultat de forme non MD5 (#295), et
#       des cellules T1 à T8 et T12 à T15 de la citation d'une chaîne lue
#       (forme F307, lignes 10, 14, 15 et 16 ; #307) et de « NA, NA » (k = 1,
#       entre « … » ; C1 de l'audit de #307), des cellules P1, P3a, P3b,
#       N1, N2 et N11 des noms et valeurs des paires des lignes 11 et 12
#       et du mot NA réservé (#305) ; messages
#       de refus du rejeu et de objet_modifie (et citation d'une chaîne
#       latin-1) marqués UTF-8 et sur une ligne (#94) ; puis un refus par
#       module citant une valeur non ASCII native, latin-1 et UTF-8, et
#       trois refus de lire_texte() et deux type_incompatible sur un rôle
#       date (libellé « entières » de TYPES_ADMIS), et le refus
#       fermeture_transition_contrat (gabarit non ASCII, #461) : marqués UTF-8, sans
#       octet « <xx> » (#127), et un refus commun levé par suivre_experience(),
#       dont le message est reformulé (« le suivi est refusé ») ; pour R15 (table finale), refus d'intégrité
#       d'ecrire_rapport() et d'ecrire_table_finale() : lignes conservées
#       absentes, en liste, tronquées, privées d'une colonne de rôle
#       (objet_modifie), version de fiche autre (#572) ; TYPES_ADMIS,
#       LIBELLES_MOTIFS, catalogue_roles()$type_admis et
#       details$type_attendu marqués UTF-8 (#151) ; puis, sur l'entrée de
#       R1, une construction (positionnement par SMR, sans segmentation)
#       qui lit chacune des trois tables synthétiques (Gompertz-Makeham,
#       logistique, constante ; #156, M500), dont le nom et la source
#       doivent être marqués UTF-8 (sinon refus de table_reference(),
#       chaine_codage_indetermine, #417) : fiche, plan
#       et rapport figé, comme pour tous les plans de plans_reference() ;
#       enfin chaque table embarquée est lue et passe l'étape (d) de
#       controler_forme_tables() (TF 00-02 reste refusée sous son motif
#       connu), et la propriété « admis implique écrit et relu » des chaînes
#       de table_reference() (propriete_chaines_table(), #417) ; et les textes
#       du suivi d'expérience (textes_suivi(), #668) : pour tous les plans de
#       plans_suivi_reference(), fiche, plan, rapport figé, aller-retour
#       identical(), bilan du rejeu et avertissements ; messages de refus ;
#    3. les textes (fiche, plan et rapport figé de tous les plans de
#       plans_reference() et des trois constructions synthétiques, bilan du
#       rejeu et messages de refus de R1, refus d'intégrité de R15, messages
#       de refus par module, textes du suivi) écrits sous C et sous UTF-8 sont
#       comparés octet à octet. Aucune différence n'est admise : à entrées, rôles,
#       plan et graine identiques sur la même machine, la locale ne change
#       aucun octet de la fiche, du plan ni du rapport, empreinte du
#       code (MD5 du relevé des MD5 de R/*.R, fait à l'installation :
#       indépendant de la locale) et empreinte du résultat (« même machine »)
#       comprises.
#
#  Si une garde de chargement hors UTF-8 (#25) refuse un jour le chargement
#  sous C, ce contrôle portera sur le refus nommé plutôt que sur l'écriture.
#
#  Usage : Rscript tests/controles/locale_c.R [racine du dépôt]
#  Code de sortie 1 au moindre écart (message ECHEC sur la sortie standard,
#  ligne ::error sur la CI). Sourcé, le fichier ne fait que définir les
#  fonctions.
# -----------------------------------------------------------------------------

LOCALES_UTF8 <- c("C.UTF-8", "C.utf8", "en_US.UTF-8")  # comme tests/harnais.R
LOCALE_INVENTEE <- "xx_XX.UTF-8"  # comme tests/harnais.R (critère de #109)
IDENTIFIANTS_SYNTHETIQUES <- c("S_gm", "S_logistique", "S_constante")  # #156 : tables synthétiques lues par une construction
IDENTIFIANTS <- paste0("R", 1:36)  # R13 : #169, recette agrégats ; R14 : #180, recette stocks successifs ; R15 à R17 : #223, #225, #144, lissage ; R18 : #430, fermeture ; R19 : #431, fermeture de Kannisto ; R20 : #433, procédure de type Coale-Kisker ; R21 : #450, table unique par combinaison ; R22 : #491, #484, population regroupée ; R23 et R24 : #524, comparaison à des tables de référence (table finale fermée, puis non fermée) ; R25 à R27 : #530, #529, #485, marge de prudence (sur q_x, sur l'intensité avec une structure déclarée, neutre avec la fermeture des tables de comparaison) ; R28 et R29 : #588, #589, positionnement par les méthodes brass et glm_reference sur TD 88-90 embarquée ; R30 et R31 : #190, plusieurs contrats par tête, en stocks successifs et en lignes ; R32 : #627, taux bruts pondérés par les montants ; R33 : #632, #633, table finale pondérée par les montants ; R34 et R35 : #644, étape incertitude ; R36 : #531, marge par quantile du bootstrap
IDENTIFIANTS_SUIVI <- c("R37", "R38", "R39")  # #668 : plans de suivi (plans_suivi_reference()), textes de textes_suivi()

# Orchestration commune (installer, executer, avec_environnement, duree,
# ecart_octets : tests/controles/orchestration_locale.R, #117), chargée dans
# l'environnement courant. Dossiers cherchés : celui du script lancé (Rscript,
# --file=), son sous-dossier controles/ (contrôle sourcé depuis
# tests/test_unitaires.R), puis tests/controles/ sous le répertoire courant ;
# n'est retenu que celui qui contient aussi ce contrôle : on charge son voisin,
# jamais un homonyme placé à côté du script lanceur. Lue en UTF-8 quelle que
# soit la locale.
for (e_ in parse(encoding = "UTF-8", keep.source = FALSE, file = local({
  controle_ <- "locale_c.R"
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)), fixed = TRUE)[1L]
  d <- c(if (!is.na(f)) c(dirname(f), file.path(dirname(f), "controles")), file.path("tests", "controles"))
  d <- d[file.exists(file.path(d, controle_))]
  if (!length(d) || !file.exists(file.path(d[1L], "orchestration_locale.R")))
    stop("orchestration_locale.R introuvable à côté de ", controle_)
  file.path(d[1L], "orchestration_locale.R")
}))) eval(e_, environment())
rm(e_)

# Octets tels quels (marque d'encodage retirée) pour cat() : sous la locale C,
# cat() écrit « <U+00E9> » pour une chaîne marquée UTF-8.
octets_bruts <- function(x) { Encoding(x) <- "unknown"; x }

# Première locale UTF-8 que Sys.setlocale accepte, "" si aucune. Copie à
# l'identique de locale_utf8_disponible() de tests/harnais.R (critère de #109 :
# un nom inventé que l'UCRT accepte est refusé ; voir le commentaire de cette
# fonction).
locale_utf8_disponible <- function(candidats = LOCALES_UTF8) {
  ancienne <- vapply(c("LC_CTYPE", "LC_MONETARY"), Sys.getlocale, "")
  on.exit(for (n in names(ancienne)) Sys.setlocale(n, ancienne[[n]]))
  devise <- function(l) if (nzchar(suppressWarnings(Sys.setlocale("LC_MONETARY", l))))
    Sys.localeconv()[["int_curr_symbol"]]
  inventee <- devise(LOCALE_INVENTEE)
  for (l in candidats) {
    if (!nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", l)))) next
    if (!is.null(inventee) && identical(devise(l), inventee)) next
    return(l)
  }
  ""
}

environnement_locale <- function(locale) c(LC_ALL = locale, LANG = locale, LC_CTYPE = locale)

# --- sous-processus : tous les plans de plans_reference(), fiche et plan --------------

# Cellules du bilan du rejeu qui mêlent un gabarit non ASCII du moteur à un nom
# ou une valeur citée de la fiche ou des données (revue finale de B24, constats
# mineurs ; #142, #86, #127) : nom non ASCII marqué UTF-8 et non marqué ajouté à
# fiche$versions (ligne 11) et à fiche$empreintes (ligne 13), nom non ASCII
# présent d'un seul côté de champs_differents() (« absent de la fiche reçue »),
# classe des données non ASCII, à caractère de contrôle et à octet invalide
# (ligne 1), nom de fichier non ASCII de la provenance, un et deux fichiers, fiche
# en objet et relue (ligne 6 ; #296). Les attendus
# sont écrits octet par octet (la session peut être en C) ; `d` consigne les
# défauts. Rend les cellules vérifiées, pour la comparaison entre
# installations. Sous la locale C avec le paquet installé sous C, un gabarit
# non marqué collé par paste() ou sprintf() à une citation marquée UTF-8
# s'écrit « diff<c3><a9>rente » (mesuré avant correction).
bilans_non_ascii <- function(jeu, p, fr, d) {
  u <- function(...) intToUtf8(c(...))
  E <- u(0xe9); C <- u(0xe7); O <- u(0xf4)
  rendu <- function(expr) tryCatch(expr, error = function(e) e)
  differente <- paste0("diff", E, "rente : ")
  cellules <- character(0)
  verifie <- function(nom, obtenu, attendu) {
    cellules <<- c(cellules, obtenu)
    if (!identical(charToRaw(obtenu), charToRaw(attendu)))
      d(sprintf("%s : « %s » au lieu de « %s »", nom, octets_bruts(obtenu), octets_bruts(attendu)))
    if (!identical(Encoding(obtenu), "UTF-8")) d(sprintf("%s : cellule non marquée UTF-8", nom))
    if (!validUTF8(obtenu) || grepl("[\n\v\f\r]", obtenu, useBytes = TRUE))
      d(sprintf("%s : cellule invalide ou sur plusieurs lignes : %s", nom, octets_bruts(obtenu)))
  }
  q1 <- u(0xab); q2 <- u(0xbb)  # guillemets « et »
  nom_u8 <- E
  nom_brut <- rawToChar(as.raw(c(0xc3, 0xa9)))  # mêmes octets, codage non déclaré
  for (cas in list(list("marqué UTF-8", nom_u8), list("non marqué", nom_brut))) {
    for (cont in c("versions", "empreintes")) {
      fb <- fr; z <- fb[[cont]]; z[[cas[[2L]]]] <- "1"; fb[[cont]] <- z
      r <- rendu(rejouer_fiche(jeu$donnees, fb, tables_reference = tables_du_plan(p)))
      nom <- sprintf("verdict, nom %s ajouté à fiche$%s", cas[[1L]], cont)
      if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
      verifie(nom, r$bilan$verdict[if (cont == "versions") 11L else 13L],
              paste0(differente, if (cont == "empreintes") "empreintes/", E, " (absent de la fiche rendue)"))
    }
  }
  verifie("verdict_chemins(), nom non ASCII absent de la fiche reçue",
          tablexp:::verdict_chemins(stats::setNames(list(1, 2), c("a", E)), list(a = 1), "fiche"),
          paste0(differente, E, " (absent de la fiche re", C, "ue)"))
  verifie("verdict_chemins(), nom non ASCII dont la valeur diffère",
          tablexp:::verdict_chemins(stats::setNames(list(1, 2), c("a", E)), stats::setNames(list(1, 3), c("a", E)), "fiche"),
          paste0(differente, E))
  # Segments de chemin à séparateur (#298 ; critères D1, D2, D5 et D6) : clé
  # « tv/forme_origine, tables_reference/tv » d'une table embarquée dont la
  # source est altérée (lignes 8, 13 et 16), noms libres de la fiche
  # « blas, lapack » (ligne 12) et « graine/x » (ligne 13), verdict_chemins()
  # sur des noms réservés ; octets des cellules comparés ensuite entre les deux
  # installations. Données et plan propres au cas (quatre lignes).
  d1 <- as.Date
  bd <- data.frame(
    contrat = c("C1", "C2", "C3", "C4"), tete = c("T1", "T2", "T3", "T3"), sexe = c("H", "F", "H", "H"),
    naissance = d1(c("1950-03-15", "1960-07-01", "1945-06-06", "1945-06-06")),
    entree = d1(c("2016-01-01", "2020-03-01", "2016-01-01", "2019-01-01")),
    sortie = d1(c("2019-12-31", NA, "2022-03-01", "2022-03-01")),
    cause = c("rachat", "en_cours", "deces", "deces"), stringsAsFactors = FALSE)
  rd <- c(id_contrat = "contrat", id_tete = "tete", sexe = "sexe", date_naissance = "naissance",
          date_entree = "entree", date_sortie = "sortie", cause_sortie = "cause")
  Kc <- "tv/forme_origine, tables_reference/tv"
  pk <- list(transition = list(depart = "vivant", arrivee = "deces"),
             periode = list(debut = d1("2015-01-01"), fin = d1("2024-12-31")), delai_declaration = 0,
             segmentation = character(0),
             validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
             etapes = list(donnees = list(exclusions = character(0)),
                           exposition = list(convention = "plus_fine", par_annee = FALSE),
                           brut = list(estimateurs = "poisson", niveau = 0.95),
                           positionnement = list(methode = "smr", table_reference = Kc, plage_ages = c(60, 80),
                                                 niveau = 0.95)))
  xk <- rendu(construire_table(bd, rd, pk, tables_reference = stats::setNames(list(table_embarquee("TV 88-90")), Kc)))
  if (inherits(xk, "error")) d(sprintf("clé à séparateur : construction refusée (%s)", conditionMessage(xk)))
  else {
    fk <- lire_fiche(ecrire_fiche(xk$fiche))
    fk$tables_reference[[Kc]]$source <- "ma source"
    rk <- rendu(rejouer_fiche(bd, fk))
    if (!inherits(rk, "rejeu")) d(sprintf("clé à séparateur : rejeu non rendu (%s)", conditionMessage(rk)))
    else {
      ck <- paste0(q1, " ", Kc, " ", q2)
      emp <- fk$tables_reference[[Kc]]$empreinte
      verifie("D1 ligne 13, clé à séparateur", rk$bilan$verdict[13L], paste0(differente, "tables_reference/", ck, "/source"))
      verifie("D1 ligne 16, verdict", rk$bilan$verdict[16L], paste0(differente, "tables_reference/", ck, "/source"))
      verifie("D1 ligne 16, lu", rk$bilan$lu[16L], paste0(ck, "/source : ", q1, " ma source ", q2))
      verifie("D1 ligne 16, attendu", rk$bilan$attendu[16L],
              paste0(ck, "/source : ", q1, " inst/extdata/tables/tv_88-90.provenance.dcf ", q2, " (catalogue du package install", E, ")"))
      verifie("D2 ligne 8, lu", rk$bilan$lu[8L], paste0(ck, " : ", emp))
      verifie("D2 ligne 8, attendu", rk$bilan$attendu[8L], paste0(ck, " : ", emp, " (relue dans le package)"))
      # Empreinte du code de forme non MD5 sur la même fiche (#295, C3) :
      # ligne 10 « non déterminable », régime de la ligne 16 qui en suit.
      fz <- fk; fz$empreintes$code <- "zz"
      rz <- rendu(rejouer_fiche(bd, fz))
      if (!inherits(rz, "rejeu")) d(sprintf("#295 C3 : rejeu non rendu (%s)", conditionMessage(rz)))
      else {
        verifie("#295 C3 ligne 10, verdict", rz$bilan$verdict[10L], paste0("non d", E, "terminable"))
        verifie("#295 C3 ligne 16, statut", rz$bilan$statut[16L],
                paste0("comparaison exacte ; empreinte du code non d", E, "terminable (temoin_code) : origine de l'",
                       E, "cart non d", E, "terminable"))
      }
    }
  }
  # Empreintes du code et du résultat de forme non MD5 (#295, C1, C2 et C7) :
  # « zz » et chaîne latin-1 « zzé » ; colonne lu des lignes 10 et 14 citée
  # avec le motif, verdict « non déterminable ».
  latin <- rawToChar(as.raw(c(0x7a, 0x7a, 0xe9))); Encoding(latin) <- "latin1"
  motif <- paste0(" ", q2, " (forme invalide : empreinte MD5 de 32 caract", u(0xe8), "res hexad", E,
                  "cimaux minuscules attendue)")
  for (champ in c("code", "resultat")) for (cas in list(list("zz", "zz"), list(latin, paste0("zz", E)))) {
    fb <- fr; fb$empreintes[[champ]] <- cas[[1L]]
    r <- rendu(rejouer_fiche(jeu$donnees, fb, tables_reference = tables_du_plan(p)))
    nom <- sprintf("#295 empreintes/%s « %s »", champ, cas[[2L]])
    if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
    k <- if (champ == "code") 10L else 14L
    verifie(paste(nom, "lu"), r$bilan$lu[k], paste0(q1, " ", cas[[2L]], motif))
    verifie(paste(nom, "verdict"), r$bilan$verdict[k], paste0("non d", E, "terminable"))
  }
  # Citation d'une chaîne lue (forme F307, #307, T11 de la spécification) :
  # cellules T1 à T5 (lignes 10 et 14), T12 à T15 et C1 (ligne 15), T6 à T8 (ligne
  # 16, sur la fiche de clé Kc) ; « < », « et » d'une valeur citée écrits
  # <U+003C>, <U+00AB>, <U+00BB> ; octets comparés entre les deux
  # installations.
  entre <- function(s) paste0(q1, " ", s, " ", q2)
  motif307 <- paste0(" (forme invalide : empreinte MD5 de 32 caract", u(0xe8), "res hexad", E,
                     "cimaux minuscules attendue)")
  repere <- paste0("<cha", u(0xee), "ne d'encodage bytes>")
  octets_bytes <- rawToChar(as.raw(c(0xe9, 0x74, 0xe9))); Encoding(octets_bytes) <- "bytes"
  for (cas in list(list("T1", "code", paste0("x ", q2, motif307, " ", q1, " y"),
                        paste0(entre(paste0("x <U+00BB>", motif307, " <U+00AB> y")), motif307)),
                   list("T2", "code", "<U+0001>", paste0(entre("<U+003C>U+0001>"), motif307)),
                   list("T3", "code", "<ff>", paste0(entre("<U+003C>ff>"), motif307)),
                   list("T4", "code", repere, paste0(entre(paste0("<U+003C>cha", u(0xee), "ne d'encodage bytes>")), motif307)),
                   list("T4 bytes", "code", octets_bytes, paste0(entre(repere), motif307)),
                   list("T5", "resultat", paste0(q1, " z ", q2), paste0(entre("<U+00AB> z <U+00BB>"), motif307)),
                   list("T12", "fichier", "NA", entre("NA")), list("T13", "fichier", "NULL", entre("NULL")),
                   list("T14", "fichier", paste0(entre("a"), ", ", entre("b")), entre("<U+00AB> a <U+00BB>, <U+00AB> b <U+00BB>")),
                   list("T15", "fichier", c("a", NA), paste0(entre("a"), ", NA")),
                   list("C1", "fichier", "NA, NA", entre("NA, NA")))) {
    fb <- fr; fb$empreintes[cas[[2L]]] <- list(cas[[3L]])
    r <- rendu(rejouer_fiche(jeu$donnees, fb, tables_reference = tables_du_plan(p)))
    nom <- sprintf("#307 %s empreintes/%s", cas[[1L]], cas[[2L]])
    if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
    verifie(nom, r$bilan$lu[c(code = 10L, resultat = 14L, fichier = 15L)[[cas[[2L]]]]], cas[[4L]])
  }
  if (!inherits(xk, "error")) {
    ck <- paste0(q1, " ", Kc, " ", q2)
    for (cas in list(list("T6", paste0("a ", q2, " ; tv/forme_origine : ", q1, " b"),
                          entre("a <U+00BB> ; tv/forme_origine : <U+00AB> b")),
                     list("T7", "<U+0001>", entre("<U+003C>U+0001>")),
                     list("T8", repere, entre(paste0("<U+003C>cha", u(0xee), "ne d'encodage bytes>"))))) {
      fs <- lire_fiche(ecrire_fiche(xk$fiche)); fs$tables_reference[[Kc]]$source <- cas[[2L]]
      r <- rendu(rejouer_fiche(bd, fs))
      nom <- sprintf("#307 %s source, ligne 16", cas[[1L]])
      if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
      verifie(nom, r$bilan$lu[16L], paste0(ck, "/source : ", cas[[3L]]))
    }
  }
  for (cas in list(list("plateforme", 12L, "blas, lapack"), list("fiche", 13L, "graine/x"))) {
    fb <- fr
    if (identical(cas[[1L]], "plateforme")) { z <- fb$plateforme; z[[cas[[3L]]]] <- "y"; fb$plateforme <- z }
    else fb[[cas[[3L]]]] <- "y"
    r <- rendu(rejouer_fiche(jeu$donnees, fb, tables_reference = tables_du_plan(p)))
    nom <- sprintf("D5 ligne %d, nom libre %s", cas[[2L]], cas[[3L]])
    if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
    verifie(nom, r$bilan$verdict[cas[[2L]]], paste0(differente, q1, " ", cas[[3L]], " ", q2, " (absent de la fiche rendue)"))
  }
  # Noms et valeurs des paires des lignes 11 et 12, mot NA réservé (#305 ;
  # spécifications Q2, cellules P1 et P3, et Q3, cellules N1, N2 et N11) :
  # chaque cellule contient un guillemet « ou » (marque UTF-8 exigée par
  # verifie()) ; préfixe de la ligne 11 et ligne 12 intacte relus sur la fiche
  # de R1 ; octets comparés entre les deux installations.
  r0 <- rendu(rejouer_fiche(jeu$donnees, fr, tables_reference = tables_du_plan(p)))
  if (!inherits(r0, "rejeu")) d(sprintf("#305 : rejeu de la fiche intacte non rendu (%s)", conditionMessage(r0)))
  else if (length(fr$versions) != 2L) d(sprintf("#305 : fiche$versions de longueur %d, 2 attendue", length(fr$versions)))
  else {
    pre11 <- paste0(names(fr$versions)[1L], "=", fr$versions[[1L]], " ; ")
    v2 <- fr$versions[[2L]]; n2 <- names(fr$versions)[2L]; l12 <- r0$bilan$lu[12L]
    rj <- function(f) rendu(rejouer_fiche(jeu$donnees, f, tables_reference = tables_du_plan(p)))
    nom2 <- function(nom) { f <- fr; names(f$versions)[2L] <- nom; f }
    plat <- function(nom, v) { f <- fr; f$plateforme <- c(f$plateforme, stats::setNames(list(v), nom)); f }
    fna <- fr; fna[["NA"]] <- 1
    for (cas in list(list("P1 ligne 11, nom 2 a=b ; c", nom2("a=b ; c"), "lu", 11L,
                          paste0(pre11, entre("a=b ; c"), "=", v2)),
                     list("P3a ligne 12, plateforme + nom a=b ; c de valeur d", plat("a=b ; c", "d"), "lu", 12L,
                          paste0(l12, " ; ", entre("a=b ; c"), "=d")),
                     list("P3b ligne 12, plateforme + nom a de valeur b ; c=d", plat("a", "b ; c=d"), "lu", 12L,
                          paste0(l12, " ; a=", entre("b ; c=d"))),
                     list("N1 ligne 11, nom 2 NA (cha\u00eene)", nom2("NA"), "lu", 11L, paste0(pre11, entre("NA"), "=", v2)),
                     list("N2 verdict 11, nom 2 NA (cha\u00eene)", nom2("NA"), "verdict", 11L,
                          paste0(differente, n2, " (absent de la fiche re", C, "ue), ", entre("NA"),
                                 " (absent de la fiche rendue)")),
                     list("N11 verdict 13, champ NA ajout\u00e9 \u00e0 la fiche", fna, "verdict", 13L,
                          paste0(differente, entre("NA"), " (absent de la fiche rendue)")))) {
      r <- rj(cas[[2L]])
      nom <- sprintf("#305 %s", cas[[1L]])
      if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
      verifie(nom, r$bilan[[cas[[3L]]]][cas[[4L]]], cas[[5L]])
    }
  }
  for (cas in list(list("notation tapée", "a<U+000B>b", paste0(q1, " a<U+003C>U+000B>b ", q2)),
                   list("caractère de contrôle", "a\vb", "a<U+000B>b"),
                   list("guillemets", paste0(q1, "a", q2), paste0(q1, " <U+00AB>a<U+00BB> ", q2)),
                   list("espace de tête", " tv", paste0(q1, "  tv ", q2)),
                   list("séparateurs de cellule", "x : y ; z", paste0(q1, " x : y ; z ", q2))))
    verifie(sprintf("D6 verdict_chemins(), nom %s", cas[[1L]]),
            tablexp:::verdict_chemins(stats::setNames(list(1), cas[[2L]]), stats::setNames(list(2), cas[[2L]]), "fiche"),
            paste0(differente, cas[[3L]]))
  # Classes des données (ligne 1) : le texte attendu est celui de la fiche
  # intacte, où « classe data.frame » devient la classe citée.
  intact <- rejouer_fiche(jeu$donnees, fr, tables_reference = tables_du_plan(p))$bilan$lu[1L]
  for (cas in list(list("non ASCII", paste0("cl", E), paste0("cl", E)),
                   list("à LF", "ma\nclasse", "ma<U+000A>classe"),
                   list("à octet invalide", rawToChar(as.raw(c(0x63, 0x6c, 0xe9))), "cl<e9>"))) {
    dn <- jeu$donnees; class(dn) <- c(cas[[2L]], "data.frame")
    r <- rendu(rejouer_fiche(dn, fr, tables_reference = tables_du_plan(p)))
    nom <- sprintf("ligne 1, classe des données %s", cas[[1L]])
    if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
    verifie(nom, r$bilan$lu[1L], sub("classe data.frame", paste0("classe ", cas[[3L]], "/data.frame"), intact, fixed = TRUE))
  }
  # Nom de fichier de la provenance non ASCII (ligne 6 : « étapes », « rôles »),
  # un puis deux fichiers (#181), fiche en objet puis relue de son texte (#296).
  for (k in 1:2) for (mode in c("objet", "texte")) {
    if (mode == "objet") {
      pr <- list(fichier = c(paste0("a", E, ".csv"), "b.csv")[seq_len(k)],
                 empreinte = rep("0123456789abcdef0123456789abcdef", k), algorithme = rep("md5", k))
      xp <- construire_table(jeu$donnees, jeu$roles, p$plan, pr, tables_du_plan(p))
    }
    r <- rendu(rejouer_fiche(jeu$donnees, if (mode == "objet") xp$fiche else lire_fiche(ecrire_fiche(xp$fiche)),
                             tables_reference = tables_du_plan(p)))
    nom <- sprintf("ligne 6, provenance non ASCII de %d fichier(s), fiche en %s", k, mode)
    if (!inherits(r, "rejeu")) { d(sprintf("%s : rejeu non rendu (%s)", nom, conditionMessage(r))); next }
    l6 <- r$bilan$lu[6L]
    fin <- if (k == 1L) paste0("; provenance : a", E, ".csv$")
           else paste0("; provenance : ", q1, " a", E, ".csv ", q2, ", ", q1, " b.csv ", q2, "$")
    for (m in list(list("préfixe", paste0("^", E, "tapes : ")), list("rôles", paste0("; r", O, "les : ")),
                   list("fin", fin)))
      if (!grepl(m[[2L]], octets_bruts(l6), useBytes = TRUE))
        d(sprintf("%s : %s absent : %s", nom, m[[1L]], octets_bruts(l6)))
    verifie(nom, l6, l6)
  }
  cellules
}

travailleur <- function(args) {
  lib <- args[1L]; attendu <- args[2L]; sortie <- args[3L]; racine <- args[4L]
  library(tablexp, lib.loc = lib)
  for (e in parse(file.path(racine, "tests", "reference", "outils_reference.R"),
                  encoding = "UTF-8", keep.source = FALSE)) eval(e, globalenv())
  utf8 <- isTRUE(l10n_info()[["UTF-8"]])
  cat(sprintf("  session : LC_CTYPE = %s ; UTF-8 : %s\n", Sys.getlocale("LC_CTYPE"), utf8))
  if (!identical(utf8, identical(attendu, "utf8"))) {
    cat(sprintf("ECHEC : session %s, attendue %s : le contrôle ne porterait pas sur la locale visée\n",
                if (utf8) "UTF-8" else "hors UTF-8", if (identical(attendu, "utf8")) "UTF-8" else "hors UTF-8"))
    quit(save = "no", status = 1L)
  }
  defauts <- character(0)
  # Une entrée par plan (`entree`, ADR 0009, point 4.1 amendé), chaque entrée
  # distincte tirée une seule fois.
  entrees <- entrees_des_plans(plans_reference())
  # Constructions suivies par un plan de suivi (#668), gardées pour textes_suivi().
  suivies <- unlist(lapply(plans_suivi_reference(), `[[`, "construction_suivie"))
  constructions <- list()
  # IDENTIFIANTS (comparaison octet à octet du processus principal) couvre
  # tous les plans de plans_reference() : un plan ajouté sans mise à jour de
  # IDENTIFIANTS serait construit ici et jamais comparé.
  ids_plans <- vapply(plans_reference(), function(p) p$identifiant, "")
  if (!identical(unname(ids_plans), IDENTIFIANTS))
    defauts <- c(defauts, sprintf("plans_reference() (%s) different de IDENTIFIANTS (%s)",
                                  paste(ids_plans, collapse = ", "), paste(IDENTIFIANTS, collapse = ", ")))
  # De même pour les plans de suivi (#668).
  ids_suivi <- vapply(plans_suivi_reference(), function(p) p$identifiant, "")
  if (!identical(unname(ids_suivi), IDENTIFIANTS_SUIVI))
    defauts <- c(defauts, sprintf("plans_suivi_reference() (%s) different de IDENTIFIANTS_SUIVI (%s)",
                                  paste(ids_suivi, collapse = ", "), paste(IDENTIFIANTS_SUIVI, collapse = ", ")))
  for (p in plans_reference()) {
    id <- p$identifiant
    jeu <- entrees[[p$entree]]
    d <- function(m) defauts <<- c(defauts, sprintf("%s : %s", id, octets_bruts(m)))
    r <- tryCatch({
      x <- construire_table(jeu$donnees, jeu$roles, p$plan, tables_reference = tables_du_plan(p))
      if (id %in% suivies) constructions[[id]] <- x
      f <- x$fiche
      tf <- ecrire_fiche(f); tp <- ecrire_plan(f$plan)
      if (!is.raw(tf) || !is.raw(tp)) stop("texte non écrit en octets (raw)")
      writeBin(tf, file.path(sortie, paste0(id, ".fiche.txt")))
      writeBin(tp, file.path(sortie, paste0(id, ".plan.txt")))
      # Rapport figé (#87, C1) : octets comparés ensuite entre les deux installations.
      tr <- ecrire_rapport(x)
      if (!is.raw(tr)) stop("rapport figé non écrit en octets (raw)")
      writeBin(tr, file.path(sortie, paste0(id, ".rapport.txt")))
      if (!identical(lire_fiche(tf), f)) d("fiche : lire_fiche(ecrire_fiche(f)) n'est pas identical() à f")
      if (!identical(lire_plan(tp), f$plan)) d("plan : lire_plan(ecrire_plan(p)) n'est pas identical() au plan")
      if (!identical(ecrire_fiche(lire_fiche(tf)), tf)) d("fiche : réécriture de la fiche relue différente du texte écrit")
      if (!identical(ecrire_plan(lire_plan(tp)), tp)) d("plan : réécriture du plan relu différente du texte écrit")
      # Bilan du rejeu outillé de R1 (#86, T10) : chaînes non ASCII marquées
      # UTF-8 ; octets des cinq colonnes, une cellule par ligne, comparés
      # ensuite entre les deux installations.
      if (identical(id, "R1")) {
        v <- unlist(rejouer_fiche(jeu$donnees, lire_fiche(tf))$bilan, use.names = FALSE)
        if (any(grepl("[^\001-\177]", v, useBytes = TRUE) & Encoding(v) != "UTF-8"))
          d("bilan du rejeu : chaîne non ASCII non marquée UTF-8")
        # Bilans de fiches et de données à nom ou classe non ASCII (ci-dessus) :
        # leurs cellules s'ajoutent au texte comparé entre les deux installations.
        v <- c(v, bilans_non_ascii(jeu, p, lire_fiche(tf), d))
        writeBin(unlist(lapply(v, function(s) c(charToRaw(s), as.raw(10L)))), file.path(sortie, "R1.bilan.txt"))
        # Messages de refus du rejeu et de objet_modifie (#94, critère 3) :
        # marqués UTF-8 sous la locale C, sur une ligne ; citation latin-1
        # (« âge ») convertie et marquée UTF-8 ; octets comparés ensuite entre
        # les deux installations.
        refus_msg <- function(expr) tryCatch({ force(expr); NA_character_ },
                                             refus_tablexp = function(r) conditionMessage(r))
        u <- function(...) intToUtf8(c(...))
        fr <- lire_fiche(tf)
        f1 <- fr; f1$empreintes$algorithme <- u(0x6d, 0x64, 0x0b, 0xe9)
        f2 <- fr; f2$version_fiche <- 3L; f2$versions$tablexp <- u(0x61, 0x2028, 0x62)
        y1 <- x; y1$fiche$empreintes$resultat <- u(0xe9)
        y2 <- x; attr(y2$etapes, "truc") <- 1
        l1 <- rawToChar(as.raw(c(0xe2, 0x67, 0x65))); Encoding(l1) <- "latin1"
        m <- c(refus_msg(rejouer_fiche(jeu$donnees, f1)), refus_msg(rejouer_fiche(jeu$donnees, f2)),
               refus_msg(ecrire_rapport(y1)), refus_msg(ecrire_rapport(y2)), tablexp:::citer(l1))
        if (anyNA(m)) d("refus attendu non levé (rejeu ou objet_modifie)")
        else {
          if (any(Encoding(m) != "UTF-8")) d("message de refus ou citation non marqué UTF-8")
          if (any(grepl("[\n\v\f]", m, useBytes = TRUE))) d("message de refus sur plusieurs lignes")
          if (!identical(charToRaw(m[5L]), as.raw(c(0xc3, 0xa2, 0x67, 0x65)))) d("citation latin-1 non convertie en UTF-8")
          writeBin(unlist(lapply(m, function(s) c(charToRaw(s), as.raw(10L)))), file.path(sortie, "R1.refus.txt"))
        }
      }
      # Refus des contrôles d'intégrité partagés par ecrire_rapport() et
      # ecrire_table_finale() (#572, point 1 ; ADR 0025, point 3.2) sur R15,
      # construction à table finale : copie lignes_conservees absente,
      # remplacée par une liste, tronquée d'une ligne, privée d'une colonne
      # de rôle (objet_modifie), et version de fiche autre
      # (version_fiche_non_admise), pour chacun des deux livrables. Gabarits
      # non ASCII du moteur : sous une installation C, un littéral écrit joint
      # par paste() à un littéral échappé s'écrit « <c3><a9> » (reprise de
      # #437, R/rapport.R:1105, 336 octets au lieu de 330). Messages marqués
      # UTF-8, sur une ligne, sans octet écrit « <xx> » ; octets comparés
      # ensuite entre les deux installations.
      if (identical(id, "R15")) {
        refus_motif <- function(expr) tryCatch({ force(expr); NA_character_ },
                                               refus_tablexp = function(r) c(r$motif, conditionMessage(r)))
        lc <- x$etapes$donnees$resultat$lignes_conservees
        alterations <- list(
          absente = function(y) { y$etapes$donnees$resultat$lignes_conservees <- NULL; y },
          liste = function(y) { y$etapes$donnees$resultat$lignes_conservees <- list(1); y },
          tronquee = function(y) { y$etapes$donnees$resultat$lignes_conservees <- lc[-1L, , drop = FALSE]; y },
          colonne = function(y) { y$etapes$donnees$resultat$lignes_conservees[[unname(y$fiche$roles)[1L]]] <- NULL; y },
          version = function(y) { y$fiche$version_fiche <- y$fiche$version_fiche - 1L; y })
        livrables <- list(rapport = ecrire_rapport, export = ecrire_table_finale)
        m <- character(0)
        for (a_ in names(alterations)) for (l_ in names(livrables)) {
          r_ <- refus_motif(livrables[[l_]](alterations[[a_]](x)))
          nom <- sprintf("refus %s, %s", l_, a_)
          attendu_ <- if (a_ == "version") "version_fiche_non_admise" else "objet_modifie"
          if (anyNA(r_)) { d(sprintf("%s : refus attendu non levé", nom)); next }
          if (!identical(r_[1L], attendu_)) d(sprintf("%s : refus de motif « %s » au lieu de « %s »", nom, r_[1L], attendu_))
          s_ <- r_[2L]
          # Message en octets bruts dans le diagnostic : joint tel quel au gabarit
          # natif, sa marque UTF-8 ferait traduire le gabarit en « <xx> » sous C.
          if (!identical(Encoding(s_), "UTF-8")) d(sprintf("%s : message non marqué UTF-8", nom))
          if (grepl("<[0-9a-f]{2}>", s_, useBytes = TRUE)) d(sprintf("%s : octets écrits <xx> : %s", nom, octets_bruts(s_)))
          if (grepl("[\n\v\f]", s_, useBytes = TRUE)) d(sprintf("%s : message sur plusieurs lignes", nom))
          m <- c(m, s_)
        }
        writeBin(unlist(lapply(m, function(s) c(charToRaw(s), as.raw(10L)))), file.path(sortie, "R15.refus.txt"))
      }
      NULL
    }, error = function(e) e)
    if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", paste(class(r)[1L], collapse = "/"), conditionMessage(r)))
    cat(sprintf("  %s : %s\n", id, if (length(defauts) && any(startsWith(defauts, paste0(id, " :")))) "ECHEC" else "ok"))
  }
  # Plans de suivi (#668) : fiche, plan, rapport figé, bilan du rejeu et refus.
  defauts <- c(defauts, textes_suivi(sortie, constructions, octets_bruts))
  # Tables synthétiques lues par une construction (#156 ; M500) : le nom et la
  # source des trois constructeurs sont des textes du moteur marqués UTF-8
  # (texte_moteur()) ; non marqués, ils sont refusés sous la locale C par
  # table_reference() (motif_ecriture chaine_codage_indetermine ; #417). Même
  # entrée que R1,
  # positionnement par SMR sur la table synthétique (clé « tv », sexe
  # « ensemble », sans segmentation) ; fiche, plan et rapport figé écrits, relus
  # (aller-retour identical()), octets comparés ensuite entre les deux
  # installations.
  jeu_s <- entrees[["reference"]]
  plan_s <- plan_reference(segmentation = character(0),
                           positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(20, 90), niveau = 0.95))
  tables_s <- list(
    S_gm = tablexp:::table_gompertz_makeham(2e-4, 2.5e-5, 1.1, 0:120),
    S_logistique = tablexp:::table_logistique(2e-4, 2.5e-5, log(1.1), 0:120),
    S_constante = tablexp:::table_constante(0.01, 0:120, "rachat constant"))
  for (id in IDENTIFIANTS_SYNTHETIQUES) {
    d <- function(m) defauts <<- c(defauts, sprintf("%s : %s", id, octets_bruts(m)))
    r <- tryCatch({
      x <- construire_table(jeu_s$donnees, jeu_s$roles, plan_s, tables_reference = list(tv = tables_s[[id]]))
      f <- x$fiche
      tf <- ecrire_fiche(f); tp <- ecrire_plan(f$plan); tr <- ecrire_rapport(x)
      if (!is.raw(tf) || !is.raw(tp) || !is.raw(tr)) stop("texte non écrit en octets (raw)")
      writeBin(tf, file.path(sortie, paste0(id, ".fiche.txt")))
      writeBin(tp, file.path(sortie, paste0(id, ".plan.txt")))
      writeBin(tr, file.path(sortie, paste0(id, ".rapport.txt")))
      if (!identical(lire_fiche(tf), f)) d("fiche : lire_fiche(ecrire_fiche(f)) n'est pas identical() à f")
      if (!identical(lire_plan(tp), f$plan)) d("plan : lire_plan(ecrire_plan(p)) n'est pas identical() au plan")
      if (!identical(ecrire_fiche(lire_fiche(tf)), tf)) d("fiche : réécriture de la fiche relue différente du texte écrit")
      if (!identical(ecrire_plan(lire_plan(tp)), tp)) d("plan : réécriture du plan relu différente du texte écrit")
      t_ <- f$tables_reference$tv
      if (!identical(t_$statut, "synthetique")) d("fiche : table lue sans le statut synthetique")
      if (!identical(Encoding(t_$source), "UTF-8")) d("fiche : source de la table non marquée UTF-8")
      if (id != "S_constante" && !identical(Encoding(t_$nom), "UTF-8")) d("fiche : nom de la table non marqué UTF-8")
      if (id != "S_constante" && grepl("[0-9]", t_$nom)) d(sprintf("fiche : nom de la table à chiffre : %s", t_$nom))
      NULL
    }, error = function(e) e)
    if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", paste(class(r)[1L], collapse = "/"), conditionMessage(r)))
    cat(sprintf("  %s : %s\n", id, if (length(defauts) && any(startsWith(defauts, paste0(id, " :")))) "ECHEC" else "ok"))
  }
  # Tables embarquées (#417 : le nom et la source d'un paquet installé sous
  # cette locale passent la règle de l'écrivain) et propriété des chaînes de
  # table_reference(). TF 00-02 : refus connu, sans rapport avec le codage.
  local({
    d <- function(m) defauts <<- c(defauts, sprintf("chaines des tables : %s", octets_bruts(m)))
    r <- tryCatch({
      for (n in tables_embarquees()$nom) {
        t_ <- tryCatch(table_embarquee(n), refus_tablexp = function(r) r)
        if (inherits(t_, "refus_tablexp")) {
          if (!identical(t_$motif, "table_lx_non_decroissants") || !identical(n, "TF 00-02"))
            d(sprintf("table embarquee %s refusee (%s)", n, t_$motif))
        } else tablexp:::controler_forme_tables(list(a = t_))
      }
      p_ <- propriete_chaines_table()
      for (x in p_$defauts) d(x)
      cat(sprintf("  #417 : %d tables de chaines admises puis ecrites et relues, %d refusees a la construction\n",
                  p_$admises, p_$refusees))
      NULL
    }, error = function(e) e)
    if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", paste(class(r)[1L], collapse = "/"), conditionMessage(r)))
    cat(sprintf("  chaines des tables (#417) : %s\n",
                if (any(startsWith(defauts, "chaines des tables"))) "ECHEC" else "ok"))
  })
  # Messages de refus par module (#127, critère 2 ; ADR 0007, annotation du
  # 05/11/2026, (c) et (f)) : un refus par module qui cite une valeur reçue
  # non ASCII (« âge ») de codage natif non marqué, latin-1 et UTF-8, le refus
  # portant le module et le motif attendus de l'entrée (neuf modules, dont
  # validation : #127, B13 ; positionnement : #167 ; homogeneite : #168, dont
  # aucun refus ne cite de valeur reçue : la valeur non ASCII y est passée en
  # tranches_age, refusée par sa forme, et le texte « âge » contrôlé est celui
  # du gabarit, marqué UTF-8 par formuler()) ; puis
  # les trois refus de lire_texte() de tests/unitaires/test_serialisation.R
  # (première ligne inconnue, type inconnu, valeur illisible ; entrées en
  # octets bruts). Chaque message : marqué UTF-8, sur une ligne, sans octet
  # écrit « <xx> » (gabarit échappé par sprintf() sous C, régression de #94),
  # la citation gardée en octets UTF-8 (c3 a2 67 65, ou c3 a9). Octets
  # comparés ensuite entre les deux installations.
  d <- function(m) defauts <<- c(defauts, sprintf("refus par module : %s", octets_bruts(m)))
  r <- tryCatch({
    refus_msg <- function(expr) tryCatch({ force(expr); NA_character_ },
                                         refus_tablexp = function(r) conditionMessage(r))
    brut_age <- as.raw(c(0xc3, 0xa2, 0x67, 0x65))
    natif <- rawToChar(brut_age)
    latin1 <- rawToChar(as.raw(c(0xe2, 0x67, 0x65))); Encoding(latin1) <- "latin1"
    utf8_ <- rawToChar(brut_age); Encoding(utf8_) <- "UTF-8"
    valeurs <- list(natif = natif, latin1 = latin1, utf8 = utf8_)
    modules <- list(
      donnees = function(v) tablexp:::controler_roles(data.frame(x = 1), c(sexe = v), character(0)),
      exposition = function(v) tablexp:::controler_parametres_exposition(v, FALSE),
      brut = function(v) tablexp:::controler_parametres_brut(v, 0.95, FALSE),
      simulation = function(v) tablexp:::controler_defauts(
        list(graine = 1L, declarations = list(list(type = v, cible = "deces", taux = 0.1))), 2L),
      rapport = function(v) tablexp:::ecrire_valeurs(structure(1, class = v), "texte", "r"),
      construire_table = function(v) valider_plan(stats::setNames(list(1), v)),
      positionnement = function(v) tablexp:::controler_entrees_validation(
        list(annee = 1), v, tablexp:::CONVENTIONS_VALIDATION[1L], character(0), c(0, 1), "positionnement"),
      validation = function(v) tablexp:::controler_entrees_validation(
        list(annee = 1), v, tablexp:::CONVENTIONS_VALIDATION[1L], character(0), c(0, 1), "validation"),
      homogeneite = function(v) tablexp:::controler_parametres_homogeneite(c(0, 1), v, 1, "sexe"))
    # Motif attendu de chaque refus : sans lui, un refus voisin du même module
    # (autre garde, même citation) passerait.
    motifs_attendus <- c(donnees = "colonne_absente", exposition = "convention_invalide", brut = "estimateur_inconnu",
                         simulation = "defauts_invalides", rapport = "type_non_canonique",
                         construire_table = "champ_inconnu", positionnement = "table_annee_non_admise",
                         validation = "table_annee_non_admise", homogeneite = "tranches_age_invalides")
    msgs <- character(0); noms <- character(0)
    for (mo in names(modules)) for (en in names(valeurs)) {
      cond <- tryCatch({ force(modules[[mo]](valeurs[[en]])); NULL }, refus_tablexp = function(r) r)
      nom <- sprintf("%s (%s)", mo, en)
      if (is.null(cond)) { d(sprintf("%s : refus attendu non levé", nom)); next }
      m <- conditionMessage(cond)
      if (!identical(cond$module, mo)) d(sprintf("%s : refus du module « %s » au lieu de « %s »", nom, cond$module, mo))
      if (!identical(cond$motif, motifs_attendus[[mo]]))
        d(sprintf("%s : refus de motif « %s » au lieu de « %s »", nom, cond$motif, motifs_attendus[[mo]]))
      if (!grepl(rawToChar(brut_age), octets_bruts(m), fixed = TRUE, useBytes = TRUE))
        d(sprintf("%s : citation absente ou altérée : %s", nom, m))
      msgs <- c(msgs, m); noms <- c(noms, nom)
    }
    # type_incompatible sur un rôle date (M1 de la revue finale de #127) : le
    # libellé TYPES_ADMIS["date"] (« valeurs entières finies »), constante du
    # moteur non ASCII, est inséré par %s ; sans texte_moteur(), sprintf()
    # l'écrit « enti<c3><a8>res » sous C. Colonne de type character, puis de
    # classe (chaîne d'encodage bytes, Date) ; octets « è » (c3 a8) du
    # libellé exigés dans chaque message.
    classe_bytes <- rawToChar(as.raw(c(0x63, 0x61, 0x66, 0xe9))); Encoding(classe_bytes) <- "bytes"
    col_date <- structure(18262, class = c(classe_bytes, "Date"))
    dates <- list("type_incompatible, rôle date, colonne character" = data.frame(d = "2020-01-01"),
                  "type_incompatible, rôle date, classe bytes" = structure(list(d = col_date), class = "data.frame",
                                                                          row.names = 1L))
    for (nom in names(dates)) {
      cond <- tryCatch({ force(tablexp:::controler_roles(dates[[nom]], c(date_entree = "d"), character(0))); NULL },
                       refus_tablexp = function(r) r)
      if (is.null(cond)) { d(sprintf("%s : refus attendu non levé", nom)); next }
      m <- conditionMessage(cond)
      # details$type_attendu (#151) : même libellé, marqué UTF-8 comme le message.
      ta <- cond$details$type_attendu
      if (!identical(Encoding(ta), "UTF-8")) d(sprintf("%s : details$type_attendu non marqué UTF-8", nom))
      if (!grepl(rawToChar(as.raw(c(0x65, 0x6e, 0x74, 0x69, 0xc3, 0xa8, 0x72, 0x65, 0x73))), octets_bruts(m),
                 fixed = TRUE, useBytes = TRUE))
        d(sprintf("%s : libellé « entières » absent ou altéré : %s", nom, m))
      msgs <- c(msgs, m); noms <- c(noms, nom)
    }
    # fermeture_transition_contrat (#461, reprise : octets du gabarit selon la
    # locale d'installation) : plan fermé sous en_cours -> rachat ; gabarit
    # non ASCII (« âges », « ω ») dont les octets UTF-8 sont exigés, sans
    # citation non ASCII (états du catalogue) ; octets comparés ensuite entre
    # les deux installations avec les autres messages.
    fermeture_461 <- list(methode = "denuit_goderniaux", niveau = 0.95, cle_sexe = c("H", "F"),
                          cle_segment = character(0), age_raccordement = c(86, 88), age_fin_table = c(110, 115),
                          provenance_age_fin_table = c("a", "b"), age_min_ajustement = c(80, 82),
                          age_max_ajustement = c(90, 90), ages_sensibilite = c(60, 85), taux_techniques = c(0, 0.02),
                          convention_paiement = "a_echoir", variantes_age_fin_table = numeric(0),
                          variante_methode = "aucune")
    plan_461 <- list(transition = list(depart = "en_cours", arrivee = "rachat"),
                     periode = list(debut = as.Date("2015-01-01"), fin = as.Date("2024-12-31")), delai_declaration = 0,
                     segmentation = "sexe",
                     validite_usage = list(date_certification = as.Date(character(0)), echeance_validite = as.Date(character(0)), usage_declare = character(0)),
                     etapes = list(donnees = list(exclusions = character(0)),
                                   exposition = list(convention = "dernier_anniversaire", par_annee = FALSE),
                                   positionnement = list(methode = "smr", table_reference = "tv", plage_ages = c(40, 90),
                                                         niveau = 0.95),
                                   fermeture = fermeture_461))
    nom <- "fermeture_transition_contrat (#461)"
    cond <- tryCatch({ force(valider_plan(plan_461)); NULL }, refus_tablexp = function(r) r)
    if (is.null(cond)) d(sprintf("%s : refus attendu non levé", nom)) else {
      m <- conditionMessage(cond)
      if (!identical(cond$motif, "fermeture_transition_contrat"))
        d(sprintf("%s : refus de motif « %s »", nom, cond$motif))
      for (o in list(c(0x67, 0x72, 0x61, 0x6e, 0x64, 0x73, 0x20, 0xc3, 0xa2, 0x67, 0x65, 0x73), c(0x71, 0x5f, 0xcf, 0x89)))
        if (!grepl(rawToChar(as.raw(o)), octets_bruts(m), fixed = TRUE, useBytes = TRUE))
          d(sprintf("%s : gabarit altéré : %s", nom, m))
      msgs <- c(msgs, m); noms <- c(noms, nom)
    }
    # Refus commun levé par suivre_experience() (reformuler_refus()) : agrégats
    # découpés par année sans rôle annee ; « le suivi est refusé » attendu, « la
    # construction est refusée » absente. Motif et remplacement non ASCII, écrits
    # dans R/ : non marqués par texte_moteur(), gsub() lève « 'pattern' is invalid
    # UTF-8 » avec un paquet installé et exécuté sous la locale C (mesuré).
    vide_ <- as.Date(character(0))
    plan_suivi_ <- list(transition = list(depart = "vivant", arrivee = "deces"),
                        periode = list(debut = as.Date("2020-01-01"), fin = as.Date("2023-12-31")), delai_declaration = 0,
                        segmentation = "sexe",
                        etapes = list(donnees = list(exclusions = character(0)),
                                      exposition = list(convention = "dernier_anniversaire", par_annee = TRUE)),
                        suivi = list(table = list(origine = "reference", cle = "tv", avant_marge = character(0), marge = "sans_marge"),
                                     recouvrement = "aucun", tranches_age = c(0, 50), niveau = 0.95, replications = 99),
                        declarations = list(usage_suivi = character(0), date_extraction = vide_, date_certification = vide_,
                                            echeance_validite = vide_, periode_construction = list(debut = vide_, fin = vide_),
                                            statistiques_demandees = character(0), changement_selection = character(0)),
                        graine = 1L)
    nom <- "suivre_experience(), refus reformulé"
    cond <- tryCatch({ force(suivre_experience(data.frame(sexe = "H", age = 60, evenements = 1, exposition_centrale = 10),
                                               c(sexe = "sexe", age = "age", evenements = "evenements",
                                                 exposition_centrale = "exposition_centrale"), plan_suivi_)); NULL },
                     refus_tablexp = function(r) r)
    if (is.null(cond)) d(sprintf("%s : refus attendu non levé", nom)) else {
      m <- conditionMessage(cond)
      if (!identical(cond$motif, "par_annee_sans_annee")) d(sprintf("%s : refus de motif « %s »", nom, cond$motif))
      if (!grepl(rawToChar(c(charToRaw("le suivi est refus"), as.raw(c(0xc3, 0xa9)))), octets_bruts(m), fixed = TRUE, useBytes = TRUE) ||
          grepl("la construction est refus", octets_bruts(m), fixed = TRUE, useBytes = TRUE))
        d(sprintf("%s : message non reformulé : %s", nom, octets_bruts(m)))
      msgs <- c(msgs, m); noms <- c(noms, nom)
    }
    # Constantes non ASCII du module donnees (#151, M355 (a)) : toute chaîne non
    # ASCII de TYPES_ADMIS, de LIBELLES_MOTIFS et de catalogue_roles()$type_admis
    # est marquée UTF-8, sous la locale C comme sous la locale UTF-8 ; non
    # ASCII attendus : « entières » (TYPES_ADMIS["date"]), libellés accentués.
    non_ascii <- function(x) grepl("[^\001-\177]", x, useBytes = TRUE)
    constantes <- list(TYPES_ADMIS = tablexp:::TYPES_ADMIS, LIBELLES_MOTIFS = tablexp:::LIBELLES_MOTIFS,
                       "catalogue_roles()$type_admis" = catalogue_roles()$type_admis)
    for (nom in names(constantes)) {
      x <- unname(constantes[[nom]])
      if (!any(non_ascii(x))) d(sprintf("%s : aucune chaîne non ASCII (témoin du contrôle)", nom))
      if (any(non_ascii(x) & Encoding(x) != "UTF-8"))
        d(sprintf("%s : %d chaîne(s) non ASCII non marquée(s) UTF-8", nom, sum(non_ascii(x) & Encoding(x) != "UTF-8")))
    }
    u8 <- function(...) { x <- rawToChar(as.raw(c(...))); Encoding(x) <- "UTF-8"; x }
    e_acute <- c(0xc3, 0xa9)
    tete_ <- charToRaw("tablexp plan 1\n@noms\tcharacter\t1\t\"a\"\n")
    lectures <- list(
      "première ligne inconnue" = c(charToRaw("tablexp plan 1"), as.raw(e_acute), as.raw(c(0x0b, 0x0a)), tete_[-(1:15)]),
      "type inconnu" = c(tete_, charToRaw("a\ttyp"), as.raw(e_acute), charToRaw("\t1\t1\n")),
      "valeur illisible" = c(tete_, charToRaw("a\tinteger\t1\t1"), as.raw(e_acute), charToRaw("\n")))
    for (nom in names(lectures)) {
      m <- refus_msg(lire_plan(lectures[[nom]]))
      if (is.na(m)) { d(sprintf("lire_plan, %s : refus attendu non levé", nom)); next }
      if (!grepl(u8(e_acute), m, fixed = TRUE)) d(sprintf("lire_plan, %s : citation absente ou altérée : %s", nom, m))
      msgs <- c(msgs, m); noms <- c(noms, paste("lire_plan,", nom))
    }
    for (i in seq_along(msgs)) {
      if (!identical(Encoding(msgs[i]), "UTF-8")) d(sprintf("%s : message non marqué UTF-8", noms[i]))
      if (grepl("<[0-9a-f]{2}>", msgs[i], useBytes = TRUE)) d(sprintf("%s : octets écrits <xx> : %s", noms[i], octets_bruts(msgs[i])))
      if (grepl("[\n\v\f]", msgs[i], useBytes = TRUE)) d(sprintf("%s : message sur plusieurs lignes", noms[i]))
    }
    writeBin(unlist(lapply(msgs, function(s) c(charToRaw(s), as.raw(10L)))), file.path(sortie, "modules.refus.txt"))
    cat(sprintf("  refus par module (#127) : %d messages, %s\n", length(msgs),
                if (any(startsWith(defauts, "refus par module"))) "ECHEC" else "ok"))
    NULL
  }, error = function(e) e)
  if (inherits(r, "error")) d(sprintf("erreur [%s] : %s", class(r)[1L], conditionMessage(r)))
  if (length(defauts)) { cat(paste0("  DEFAUT ", defauts, "\n"), sep = ""); quit(save = "no", status = 1L) }
  invisible(TRUE)
}

# --- orchestration (installer(), executer() : orchestration_locale.R) ----------

principal <- function(args = commandArgs(trailingOnly = TRUE)) {
  script <- normalizePath(gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L]), fixed = TRUE))
  if (length(args) && identical(args[1L], "--travailleur")) return(travailleur(args[-1L]))
  racine <- normalizePath(if (length(args)) args[1L] else dirname(dirname(dirname(script))))
  t_debut <- Sys.time()
  defauts <- character(0)
  echec <- function() {
    cat(paste0("  ECHEC : ", defauts, "\n"), sep = "")
    if (identical(Sys.getenv("GITHUB_ACTIONS"), "true"))
      cat("::error title=Locale C::", paste(gsub("\n", " ", defauts), collapse = " ; "), "\n", sep = "")
    quit(save = "no", status = 1L)
  }
  cat("tablexp sous la locale C (installation et exécution) :", racine, "\n")
  utf8 <- locale_utf8_disponible()
  if (!nzchar(utf8)) {
    defauts <- sprintf("aucune locale UTF-8 disponible parmi %s : comparaison impossible", paste(LOCALES_UTF8, collapse = ", "))
    echec()
  }
  tmp <- tempfile("locale_c_"); dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  cas <- list(list(nom = "C", locale = "C", attendu = "c"),
              list(nom = utf8, locale = utf8, attendu = "utf8"))
  for (k in seq_along(cas)) {
    cas[[k]]$lib <- file.path(tmp, paste0("lib", k)); cas[[k]]$sortie <- file.path(tmp, paste0("sortie", k))
    dir.create(cas[[k]]$lib); dir.create(cas[[k]]$sortie)
  }
  for (c_ in cas) {
    i <- installer(racine, c_$lib, environnement_locale(c_$locale))
    cat(sprintf("  R CMD INSTALL sous LC_ALL=%s : %s (%s)\n", c_$locale, if (i$ok) "ok" else "ECHEC", i$duree))
    if (!i$ok) { cat(i$sortie, sep = "\n"); defauts <- c(defauts, sprintf("installation sous LC_ALL=%s en échec", c_$locale)) }
  }
  if (length(defauts)) echec()
  for (c_ in cas) {
    cat(sprintf("  %s, fiche, plan et rapport figé, sous LC_ALL=%s :\n",
                paste(c(IDENTIFIANTS, IDENTIFIANTS_SUIVI), collapse = ", "), c_$locale))
    e <- executer(script, racine, c_$lib, environnement_locale(c_$locale), c_$attendu, c_$sortie)
    cat(paste0("  ", e$sortie), sep = "\n")
    cat(sprintf("  durée : %s\n", e$duree))
    if (!e$ok) defauts <- c(defauts, sprintf("sous-processus sous LC_ALL=%s en échec (voir ci-dessus)", c_$locale))
  }
  if (length(defauts)) echec()
  # Comparaison octet à octet : textes écrits sous C contre sous UTF-8.
  n_comparees <- 0L
  for (id in c(IDENTIFIANTS, IDENTIFIANTS_SYNTHETIQUES)) for (nature in c("fiche", "plan", "rapport")) {
    nom <- sprintf("%s.%s.txt", id, nature)
    f <- file.path(vapply(cas, `[[`, "", "sortie"), nom)
    if (!all(file.exists(f))) { defauts <- c(defauts, sprintf("%s : texte absent (%s)", nom, paste(basename(dirname(f))[!file.exists(f)], collapse = ", "))); next }
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("%s : texte écrit sous C différent de celui écrit sous %s (%s)", nom, utf8, ecart_octets(a, b)))
  }
  # Bilan du rejeu de R1 (#86, T10) : octets des cinq colonnes.
  f <- file.path(vapply(cas, `[[`, "", "sortie"), "R1.bilan.txt")
  if (!all(file.exists(f))) defauts <- c(defauts, "R1.bilan.txt : bilan du rejeu absent") else {
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("R1.bilan.txt : bilan du rejeu sous C différent de celui sous %s (%s)", utf8, ecart_octets(a, b)))
  }
  # Messages de refus du rejeu et de objet_modifie, citation latin-1 (#94).
  f <- file.path(vapply(cas, `[[`, "", "sortie"), "R1.refus.txt")
  if (!all(file.exists(f))) defauts <- c(defauts, "R1.refus.txt : messages de refus absents") else {
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("R1.refus.txt : messages de refus sous C différents de ceux sous %s (%s)", utf8, ecart_octets(a, b)))
  }
  # Refus d'intégrité d'ecrire_rapport() et d'ecrire_table_finale() sur R15 (#572).
  f <- file.path(vapply(cas, `[[`, "", "sortie"), "R15.refus.txt")
  if (!all(file.exists(f))) defauts <- c(defauts, "R15.refus.txt : messages de refus d'intégrité absents") else {
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("R15.refus.txt : refus d'intégrité du rapport et de l'export sous C différents de ceux sous %s (%s)",
                                    utf8, ecart_octets(a, b)))
  }
  # Messages de refus par module et de lire_texte() (#127, critère 2).
  f <- file.path(vapply(cas, `[[`, "", "sortie"), "modules.refus.txt")
  if (!all(file.exists(f))) defauts <- c(defauts, "modules.refus.txt : messages de refus par module absents") else {
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("modules.refus.txt : messages de refus par module sous C différents de ceux sous %s (%s)",
                                    utf8, ecart_octets(a, b)))
  }
  # Textes du suivi (#668).
  noms_suivi <- c(sprintf("%s.%s.txt", rep(IDENTIFIANTS_SUIVI, each = 4L), c("fiche", "plan", "rapport", "bilan")),
                  "suivi.refus.txt")
  for (nom in noms_suivi) {
    f <- file.path(vapply(cas, `[[`, "", "sortie"), nom)
    if (!all(file.exists(f))) { defauts <- c(defauts, sprintf("%s : texte du suivi absent", nom)); next }
    a <- readBin(f[1L], "raw", file.size(f[1L])); b <- readBin(f[2L], "raw", file.size(f[2L]))
    n_comparees <- n_comparees + 1L
    if (!length(a) || !identical(a, b))
      defauts <- c(defauts, sprintf("%s : texte du suivi écrit sous C différent de celui écrit sous %s (%s)", nom, utf8, ecart_octets(a, b)))
  }
  if (n_comparees != 3L * (length(IDENTIFIANTS) + length(IDENTIFIANTS_SYNTHETIQUES)) + 4L + length(noms_suivi) && !length(defauts))
    defauts <- "nombre de textes comparés inattendu"
  if (length(defauts)) echec()
  cat(sprintf("  OK : %d textes (fiche, plan et rapport figé de %s, bilan du rejeu et messages de refus de R1, refus d'intégrité du rapport et de l'export sur R15, messages de refus par module ; suivi : fiche, plan, rapport figé et bilan du rejeu de %s, messages de refus) identiques octet à octet sous C et sous %s ; aller-retour identical() ; durée totale %s.\n",
              n_comparees, paste(c(IDENTIFIANTS, IDENTIFIANTS_SYNTHETIQUES), collapse = ", "),
              paste(IDENTIFIANTS_SUIVI, collapse = ", "), utf8, duree(t_debut)))
  invisible(TRUE)
}

if (sys.nframe() == 0L) principal()
