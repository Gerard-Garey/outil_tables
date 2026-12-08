#!/usr/bin/env bash
###############################################################################
#  .claude/outils/controle_bilan_journal.sh  --  bilan du journal des agents
#  colle dans la PR avant la sortie du brouillon (issue #501)
#
#  Controle qu'au corps de la PR designee, ou dans l'un de ses commentaires,
#  un meme texte porte :
#    - une ligne qui cite « bilan_journal.sh --depuis <date> », la date au
#      format admis par bilan_journal.sh (AAAA-MM-JJ ou
#      AAAA-MM-JJTHH:MM[:SS][Z]) : la ligne du modele de PR, ou la date est
#      un gabarit (« <date et heure UTC ...> »), ne compte pas ;
#    - une ligne de sortie du bilan borne : « periode : lignes datees a
#      partir de » (journal non vide), ou « Journal vide ou absent » (signale,
#      admis : une session sans agent a un journal vide).
#  Regle : docs/agents/routage.md, § 7 (M68, M613) ; etape 3 de « Sortir du
#  brouillon », docs/agents/handoff.md. Precedent : PR #493 fusionnee sans
#  bilan, journal perdu avec le conteneur (M823).
#
#  Lecture par « gh api » (REST), commentaires pagines par page=N (le
#  --paginate de gh peut s'arreter apres la premiere page par le proxy de
#  session). Aucun succes silencieux : gh ou python absent, appel refuse ou
#  reponse illisible finissent en code 2. Le script n'ecrit rien.
#
#  Usage : bash .claude/outils/controle_bilan_journal.sh <numero de PR>
#  Codes : 0 bilan present ; 1 bilan absent ; 2 erreur d'usage ou controle
#          impossible.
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

tmp="$(mktemp -d "${TMPDIR:-/tmp}/controle_bilan.XXXXXX")" || exit 2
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
textes = [("corps de la PR", d.get("body") or "")]
for p in range(1, pages + 1):
    for c in json.load(open("%s/c%d.json" % (tmp, p), encoding="utf-8")):
        textes.append(("commentaire %s" % c.get("id"), c.get("body") or ""))
date = r"[0-9]{4}-[0-9]{2}-[0-9]{2}(T[0-9]{2}:[0-9]{2}(:[0-9]{2})?Z?)?"
commande = re.compile(r"bilan_journal\.sh\s+--depuis\s+" + date + r"(?![0-9T:Z])")
sortie_pleine = "periode : lignes datees a partir de"
sortie_vide = "Journal vide ou absent"
trouves, incomplets = [], []
for ou, t in textes:
    a_commande = bool(commande.search(t))
    a_sortie = sortie_pleine in t or sortie_vide in t
    if a_commande and a_sortie:
        trouves.append((ou, sortie_pleine not in t))
    elif a_commande or a_sortie:
        incomplets.append((ou, "commande sans sortie du bilan" if a_commande else "sortie du bilan sans commande datee"))
if trouves:
    for ou, vide in trouves:
        print("Bilan du journal present (PR #%s) : %s%s." % (pr, ou,
              " -- journal vide ou absent : a confirmer (session sans agent ?)" if vide else ""))
    sys.exit(0)
print("Bilan du journal absent (PR #%s) : aucun texte (corps ou %d commentaire(s)) ne porte a la fois la commande « bilan_journal.sh --depuis <date> » et la sortie du bilan." % (pr, len(textes) - 1))
for ou, r in incomplets:
    print("  - %s : %s" % (ou, r))
sys.exit(1)
PY
