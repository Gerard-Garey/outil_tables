#!/usr/bin/env bash
###############################################################################
#  .claude/outils/controle_escalades.sh  --  lignes de la section
#  « Escalades, relances et arrets » de la PR confrontees au bilan du journal
#  des agents colle dans la meme PR (issue #582)
#
#  Lit le corps de la PR designee et ses commentaires, comme
#  controle_bilan_journal.sh (#501), puis :
#    - releve les tableaux de bilan colles (sortie de bilan_journal.sh : ligne
#      d'en-tete « agent ... modele(s) servi(s) », lignes d'agent, jusqu'a la
#      ligne « periode : » ou la fin du bloc), dans tous les textes (bilan de
#      la branche et bilan hors branche) ;
#    - releve les lignes de liste (« - », « * », sous-puces comprises) des
#      sections dont le titre commence par « Escalades, relances et arr »,
#      dans tous les textes ;
#    - regle 1 : chaque agent d'un bilan (hors « ? ») est nomme dans au moins
#      une ligne de ces sections ; le nom est lu comme un mot entier, tiret
#      compris (« architect » ne vaut pas « architect-approfondi ») ;
#    - regle 2 : un agent servi par un modele Fable (« claude-fable » dans la
#      colonne des modeles) est nomme dans une ligne qui porte aussi le mot
#      « Fable » (docs/agents/routage.md, § 5.2 et § 7).
#  Le nombre de lignes qui nomment chaque agent est donne a cote du nombre de
#  consultations du bilan, pour information : une ligne peut grouper plusieurs
#  consultations (« audit x2 »), l'ecart n'est pas un echec.
#  Regle : docs/agents/routage.md, § 7, « Trace durable » ; etape 3 de
#  « Sortir du brouillon », docs/agents/handoff.md. Precedent : corps de la
#  PR #567 arrete a l'etape (4) de B63, quatrieme branche de suite (ecart (i)
#  de la consignation de fin de B63).
#
#  Ce controle ne juge ni la mission, ni le statut, ni la suite d'une ligne :
#  il dit seulement quel agent du bilan n'a aucune ligne. Aucun succes
#  silencieux : gh ou python absent, appel refuse ou reponse illisible
#  finissent en code 2 ; aucun bilan colle, ou aucune section d'escalades,
#  finit en code 1. Le script n'ecrit rien.
#
#  Usage : bash .claude/outils/controle_escalades.sh <numero de PR>
#  Codes : 0 chaque agent du bilan a sa ligne ; 1 agent sans ligne, bilan ou
#          section absents ; 2 erreur d'usage ou controle impossible.
###############################################################################
set -euo pipefail

DEPOT="Gerard-Garey/outil_tables"

usage() { echo "usage : $0 <numero de PR>" >&2; exit 2; }
[ $# -eq 1 ] || usage
case "$1" in ''|*[!0-9]*|0*) usage ;; esac
pr="$1"

command -v gh >/dev/null 2>&1 \
  || { echo "gh introuvable : controle impossible (aucun succes silencieux)." >&2; exit 2; }
py=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c "import json" >/dev/null 2>&1; then py="$c"; break; fi
done
[ -n "$py" ] || { echo "Python introuvable : controle impossible." >&2; exit 2; }

tmp="$(mktemp -d "${TMPDIR:-/tmp}/controle_escalades.XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

appel() {  # appel <chemin d'API> <fichier de sortie>
  if ! gh api "$1" > "$2" 2> "$tmp/err"; then
    echo "controle impossible : « gh api $1 » a echoue :" >&2
    sed 's/^/  /' "$tmp/err" >&2
    exit 2
  fi
}

appel "repos/$DEPOT/pulls/$pr" "$tmp/pr.json"
page=1
while :; do
  appel "repos/$DEPOT/issues/$pr/comments?per_page=100&page=$page" "$tmp/c$page.json"
  n="$("$py" -c 'import json,sys
d=json.load(open(sys.argv[1],encoding="utf-8"))
if not isinstance(d,list): sys.exit(1)
print(len(d))' "$tmp/c$page.json")" \
    || { echo "controle impossible : page $page des commentaires illisible (liste JSON attendue)." >&2; exit 2; }
  [ "$n" -eq 100 ] || break
  page=$((page + 1))
done

"$py" - "$pr" "$tmp" "$page" <<'PY'
import json, re, sys
pr, tmp, pages = sys.argv[1], sys.argv[2], int(sys.argv[3])
try:
    d = json.load(open(tmp + "/pr.json", encoding="utf-8"))
    if not isinstance(d, dict) or "body" not in d:
        raise ValueError
except Exception:
    print("controle impossible : reponse illisible pour la PR #%s." % pr, file=sys.stderr)
    sys.exit(2)
textes = [d.get("body") or ""]
for p in range(1, pages + 1):
    for c in json.load(open("%s/c%d.json" % (tmp, p), encoding="utf-8")):
        textes.append(c.get("body") or "")

entete = re.compile(r"^\s*agent\s+modele\(s\) servi\(s\)\s+n\s+reprises\b")
ligne_agent = re.compile(r"^\s*(\S+)\s+(\S+)\s+([0-9]+)\s+([0-9]+)\s+[0-9]+\s")
titre = re.compile(r"^#{1,6}\s+Escalades, relances et arr")
autre_titre = re.compile(r"^#{1,6}\s+")
puce = re.compile(r"^\s*[-*]\s+")

bilan = {}      # agent -> [consultations, ensemble des modeles]
lignes = []     # lignes de liste des sections d'escalades
n_bilans = n_sections = 0
for t in textes:
    dans_bilan = dans_section = False
    for l in t.splitlines():
        if entete.match(l):
            dans_bilan = True; n_bilans += 1; continue
        if dans_bilan:
            m = ligne_agent.match(l)
            if m:
                a = bilan.setdefault(m.group(1), [0, set()])
                a[0] += int(m.group(3)); a[1].add(m.group(2))
                continue
            dans_bilan = False
        if titre.match(l):
            dans_section = True; n_sections += 1; continue
        if dans_section and autre_titre.match(l):
            dans_section = False
        if dans_section and puce.match(l):
            lignes.append(l)

if n_bilans == 0:
    print("Controle des escalades (PR #%s) : aucun bilan du journal colle (en-tete « agent ... modele(s) servi(s) » absent du corps et des %d commentaire(s)) ; voir controle_bilan_journal.sh." % (pr, len(textes) - 1))
    sys.exit(1)
if n_sections == 0:
    print("Controle des escalades (PR #%s) : aucune section « Escalades, relances et arrets » dans le corps ni dans les %d commentaire(s)." % (pr, len(textes) - 1))
    sys.exit(1)

def nomme(agent, l):
    return re.search(r"(?<![\w-])" + re.escape(agent) + r"(?![\w-])", l) is not None

manquants, sans_fable = [], []
print("Controle des escalades (PR #%s) : %d bilan(s), %d section(s), %d ligne(s) de liste." % (pr, n_bilans, n_sections, len(lignes)))
for agent in sorted(bilan):
    if agent == "?":
        print("  ?  : agent non identifie au bilan, non controle")
        continue
    n, modeles = bilan[agent]
    k = sum(1 for l in lignes if nomme(agent, l))
    etat = "ok" if k else "SANS LIGNE"
    print("  %-24s %3d consultation(s) au bilan, %3d ligne(s) qui le nomment : %s" % (agent, n, k, etat))
    if not k:
        manquants.append(agent)
    if any("claude-fable" in m for m in modeles) and not any(nomme(agent, l) and "Fable" in l for l in lignes):
        sans_fable.append(agent)
for a in sans_fable:
    print("  %s : servi par Fable au bilan, aucune ligne ne le nomme avec « Fable »" % a)
if manquants or sans_fable:
    print("Lignes d'escalade incompletes : %d agent(s) sans ligne, %d sans ligne Fable." % (len(manquants), len(sans_fable)))
    sys.exit(1)
print("Lignes d'escalade completes au regard du bilan.")
sys.exit(0)
PY
