# -----------------------------------------------------------------------------
#  tests/unitaires/expressions_proscrites_suivi.R : expressions proscrites dans le
#  rapport figé du suivi d'expérience (ADR 0029, point 11.7 et seconde annotation,
#  (ad) et (ag) ; #661). Liste fermée de regulatory et d'actuary
#  (docs/recherche/2026-12-31-suivi-experience-rapport-textes-regulatory.md, § 4),
#  chargée par tests/unitaires/test_rapport_suivi.R ; aucune copie dans R/.
#
#  Un élément : numéro, motif PCRE, deux exemples que le motif refuse. Emploi :
#  proscrite(motif, texte), sur une chaîne marquée UTF-8 ; (*UCP)(?i) et perl = TRUE
#  donnent la même réponse sous les locales C et UTF-8, sans tolower().
#  Limite : une liste d'expressions ne détecte pas une paraphrase ; toute mention
#  nouvelle ou modifiée se relit.
# -----------------------------------------------------------------------------

# Espaces, insécables compris, réduits à une espace ; apostrophe typographique droite.
normaliser_texte <- function(x) gsub("\u2019", "'", gsub("[\u00a0\u202f\u2009[:space:]]+", " ", enc2utf8(x), perl = TRUE), fixed = TRUE)
# TRUE par élément de `texte` (normalisé) que le motif refuse.
proscrite <- function(motif, texte) grepl(paste0("(*UCP)(?i)", motif), texte, perl = TRUE)

PROSCRITES_SUIVI <- list(
  c("I01", "\\btables? (?:est |sont |a été |ont été |reste |soit )?(?:bien )?validées?\\b|\\bvalid(?:e|ent) (?:la table|les tables|l'hypothèse|les hypothèses|les provisions|la meilleure estimation)", "La table est validée par le suivi.", "Le suivi valide l’hypothèse de mortalité."),
  c("I02", "\\btables? (?:est |sont |doit être |doivent être )?(?:non )?rejetées?\\b|\\brejet(?:er|te|tent)? (?:de )?la table\\b", "La table est rejetée.", "Ce test conduit à rejeter la table."),
  c("I03", "\\btables? (?:est |sont |reste |paraît |semble )(?:bien |donc |encore )?(?:justes?|exactes?|fausses?|confirmées?|justifiées?|adaptées?|appropriées?|adéquates?|pertinentes?)\\b", "La table reste adaptée.", "La table est donc confirmée."),
  c("I04", "\\bprobabilité que (?:la|cette) table soit\\b", "La probabilité que la table soit juste est de 0,23.", "probabilité que cette table soit exacte"),
  c("I05", "\\bintervalles? de confiance (?:à [0-9]+ % )?(?:de|sur) la table\\b", "Intervalle de confiance de la table : 0,90 à 1,10.", "intervalle de confiance à 95 % de la table"),
  c("I06", "\\bcertification (?:est |reste |peut être |doit être )?(?:donc )?(?:maintenue|abandonnée|retirée|suspendue|perdue|échue|valable|valide)\\b", "La certification est maintenue.", "certification échue"),
  c("I07", "\\b(?:tables?|hypothèses?|marges?|provisions?) (?:est |sont |reste |restent |paraît |semble )?(?:trop |peu |assez |suffisamment )?(?:prudentes?|imprudentes?|suffisantes?|insuffisantes?|réalistes?)\\b", "La table est prudente.", "marge insuffisante"),
  c("I08", "\\b(?:suivi|résultats?|écarts?|rapport o/a) (?:est |sont )?(?:très |jugé |jugés )?(?:satisfaisants?|acceptables?|favorables?|défavorables?|rassurants?|inquiétants?)\\b", "Le suivi est satisfaisant.", "écarts acceptables"),
  c("I09", "\\bécarts? (?:est |sont |semble |semblent |paraît |paraissent |non )?(?:non )?(?:systématiques?|durables?|passagers?|provisoires?|temporaires?|structurels?|persistants?)\\b|\\baberrations? (?:provisoires?|temporaires?)\\b", "L'écart est systématique.", "Il s'agit d'une aberration provisoire."),
  c("I10", "\\bécarts? (?:est |sont |non )?(?:non )?(?:statistiquement )?(?:significatifs?|significativement)\\b", "Écart significatif chez les femmes.", "L'écart est non significatif."),
  c("I11", "\\bseuils? (?:réglementaires?|officiels?|prudentiels?|(?:fixés? par |de )?l'(?:acpr|eiopa|orientation|institut))\\b", "Le seuil réglementaire est dépassé.", "seuil de l’ACPR"),
  c("I12", "\\b(?:répond|répondent|satisfait|satisfont) (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|le règlement|l'exigence|règlement|exigences|orientations)\\b|\\bconformes? (?:à|aux|au) (?:l'orientation|l'article|la notice|la directive|la réglementation|règlement|exigences|orientations|textes)\\b|\\b(?:suivi|table|résultats?|document|calculs?) (?:est |sont )?conformes?\\b", "Ce document répond à l'orientation 87.", "Suivi conforme."),
  c("I13", "\\bécart (?:total )?(?:qu'exige|que demande|exigé par|demandé par|requis par|prévu par|au sens de) l'orientation 87\\b", "L'écart exigé par l'orientation 87 est calculé.", "écart total qu'exige l'orientation 87"),
  c("I14", "\\b(?:notice|orientation 87|acpr|eiopa) (?:impose|exige|fixe|requiert)\\b", "La notice impose un suivi annuel.", "L'orientation 87 exige cette ventilation."),
  c("I15", "\\bsinistres? (?:prévus?|attendus?|effectivement observés?)\\b|\\bécart total entre (?:les )?sinistres\\b", "Sinistres prévus : 90.", "Écart total entre sinistres et prévisions"),
  c("I16", "\\bdécès (?:prévus?|projetés?|prédits?)\\b", "Décès prévus : 90.", "95 décès pour 100 décès projetés"),
  c("I17", "\\b(?:ventil\\w+|répart\\w+|décompos\\w+|écarts?)(?: de l'écart| total| l'écart)* (?:par|en|selon) (?:ses |les |des )?(?:principales )?sources?\\b|\\bsources? (?:principales? )?(?:de l'écart|d'écart)\\b", "Ventilation de l'écart par sources principales.", "Source principale de l'écart : le segment A."),
  c("I18", "\\bécarts? (?:est dû|sont dus|s'explique|s'expliquent|provient|proviennent|résulte|résultent|a pour (?:cause|origine))\\b|\\b(?:causes?|raisons?|origines?) (?:principales? )?(?:de l'|de cet |des |d')écarts? ?(?:est|sont|:)", "L'écart est dû au segment A.", "Cause de l'écart : le segment A."),
  c("I19", "\\bdonnées de marché (?:ont été |sont |a été )?(?:prises en compte|intégrées|considérées)\\b|\\b(?:tient|tenant) compte (?:des données de marché|des tendances)\\b", "Les données de marché ont été prises en compte.", "Le suivi tient compte des tendances."),
  c("I20", "\\b(?:il convient|il est recommandé|il y a lieu|il est conseillé|nous recommandons) (?:de |d')|\\b(?:tables?|hypothèses?) (?:doit|doivent|devrait|devraient|est à|sont à) (?:être )?(?:modifi|ajust|révis|relev|abaiss|maint|remplac|revoir)\\w*", "Il convient de modifier l'hypothèse.", "La table doit être révisée."),
  c("I21", "\\b(?:augment|diminu|rédui|accroî|accroiss|alourdi|allèg)\\w* (?:les|la|le) (?:prestations?|provisions?|engagements?|charge|meilleure estimation|coût)\\b|\\b(?:gain|perte|profit) (?:technique|de mortalité|de longévité)\\b", "Moins de décès que prévu augmente les prestations.", "Gain technique : 5 décès."),
  c("I22", "\\brapports? (?:annuel )?de suivi\\b", "Rapport de suivi 2026.", "rapport annuel de suivi"),
  c("I23", "\\bback-?testing\\b|\\bmonitoring\\b", "Backtesting de la table.", "monitoring annuel"),
  c("N1", "\\b(?:exigée?s?|imposée?s?|prescrite?s?|requise?s?|fixée?s?) par (?:la notice|l'orientation|l'acpr|l'eiopa)\\b", "Suivi exigé par la notice ACPR.", "Ce suivi est imposé par l'EIOPA."),
  c("N2", "\\b(?:vaut|valent|tient lieu de|tiennent lieu de) (?:validation|rapport)\\b|\\bvalidation (?:de l'hypothèse|des hypothèses|de la table|des provisions|de la meilleure estimation)\\b", "Ce document vaut rapport de la fonction actuarielle.", "Validation de l'hypothèse de mortalité : satisfaite."),
  c("N3", "\\bobligations? (?:annuelles? )?(?:de (?:suivi|comparaison) )?(?:est |sont )?(?:remplies?|satisfaites?|respectées?)\\b", "L'obligation annuelle de comparaison est remplie.", "obligation de suivi respectée"),
  c("N4", "\\b(?:absence de recouvrement|recouvrement) (?:est |a été )?(?:établie?|vérifiée?|écartée?|exclue?|démontrée?)\\b", "L'absence de recouvrement est vérifiée.", "Recouvrement écarté."),
  c("N5", "\\btables? (?:est|sont|reste|restent|demeure|demeurent) (?:donc |toujours |encore )?(?:homologuées?|certifiées?)\\b", "La table est homologuée.", "La table reste certifiée."),
  c("N6", "\\b(?:validité|échéance|certification) (?:est |a été )?(?:donc |toujours |encore )?(?:expirée?|dépassée?|atteinte|en cours|acquise|renouvelée?)\\b", "L'échéance est dépassée.", "Certification en cours."),
  c("N7", "\\bdéviations? de la table\\b|\\btables? (?:dérive|dérivent|dévie|dévient|se dégrade|se dégradent)\\b", "La déviation de la table est faible.", "La table dérive."),
  c("N8", "\\bniveaux? (?:de confiance )?(?:réglementaires?|normatifs?|officiels?|usuels?|de place)\\b|\\bdegrés? de liberté\\b", "Niveau de confiance usuel.", "60 degrés de liberté"),
  c("N9", "\\ba\\.? ?335-1\\b", "Code des assurances, A335-1.", "article A. 335-1"),
  c("N10", "\\b(?:tables?|hypothèses?|marges?|provisions?|certifications?|suivis?|résultats?|écarts?) (?:n'est|ne sont|n'a|n'ont|ne semble|ne semblent|ne paraît|ne paraissent|ne reste|ne restent) (?:pas |plus |nullement |guère )?(?:été )?(?:jugée?s? |statistiquement )?(?:validée?s?|rejetée?s?|justes?|exactes?|adaptée?s?|appropriée?s?|adéquate?s?|pertinente?s?|prudente?s?|suffisante?s?|réalistes?|maintenue?s?|valables?|valides?|satisfaisante?s?|acceptables?|systématiques?|durables?|passagers?|provisoires?|temporaires?|significatifs?|conformes?)\\b", "L'écart n'est pas significatif.", "La table n'est plus adaptée."))
