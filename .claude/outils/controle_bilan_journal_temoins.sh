#!/usr/bin/env bash
###############################################################################
#  .claude/outils/controle_bilan_journal_temoins.sh  --  temoins de
#  .claude/outils/controle_bilan_journal.sh (issue #501)
#
#  Simule l'API GitHub par un gh factice place en tete du PATH : il lit
#  $TEMOIN_DIR/pr.json et $TEMOIN_DIR/c<page>.json, et echoue si
#  $TEMOIN_DIR/echec existe. N'ecrit que sous un repertoire temporaire,
#  supprime en sortie. Chaque temoin donne le code de sortie et un extrait du
#  message attendus ; code de sortie non nul si un temoin echoue.
#
#  Usage : bash .claude/outils/controle_bilan_journal_temoins.sh
###############################################################################
set -uo pipefail
script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/controle_bilan_journal.sh"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/temoins_bilan.XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/d"
export TEMOIN_DIR="$tmp/d"
cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
[ "$1" = api ] || exit 9
[ ! -e "$TEMOIN_DIR/echec" ] || { echo "HTTP 403 (simule)" >&2; exit 1; }
case "$2" in
  */pulls/*) cat "$TEMOIN_DIR/pr.json" ;;
  */comments\?*page=*) p="${2##*page=}"; if [ -e "$TEMOIN_DIR/c$p.json" ]; then cat "$TEMOIN_DIR/c$p.json"; else echo '[]'; fi ;;
  *) exit 9 ;;
esac
GH
chmod +x "$tmp/bin/gh"
PATH_FAUX="$tmp/bin:$PATH"

js() { python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1"; }
corps() { printf '{"number":7,"body":%s}' "$(js "$1")" > "$TEMOIN_DIR/pr.json"; }
comms() {  # comms <page> <texte>... : page de commentaires
  local p="$1"; shift; local out="[" i=0
  for t in "$@"; do [ $i -eq 0 ] || out="$out,"; out="$out{\"id\":$((p*1000+i)),\"body\":$(js "$t")}"; i=$((i+1)); done
  printf '%s]' "$out" > "$TEMOIN_DIR/c$p.json"
}
raz() { rm -f "$TEMOIN_DIR"/*; }

CMD='bash .claude/outils/bilan_journal.sh --depuis 2026-12-08T05:10:00Z'
SORTIE='periode : lignes datees a partir de 2026-12-08T05:10:00Z (UTC) ; lignes sans date exclues : 0'
GABARIT='- [ ] Bilan du journal des agents (`bash .claude/outils/bilan_journal.sh --depuis <date et heure UTC de création de la branche>`)'

echecs=0; n=0
temoin() {  # temoin <libelle> <code attendu> <extrait attendu> [args...]
  local lib="$1" code="$2" extrait="$3"; shift 3
  n=$((n+1))
  out="$(PATH="$PATH_FAUX" bash "$script" "$@" 2>&1)"; c=$?
  if [ "$c" -eq "$code" ] && printf '%s' "$out" | grep -qF -- "$extrait"; then
    echo "OK    $lib"
  else
    echo "ECHEC : $lib (code $c, attendu $code ; sortie : $out)"; echecs=$((echecs+1))
  fi
}

raz; corps "$CMD"$'\n```\n'"$SORTIE"$'\n```'
temoin "bilan au corps" 0 "corps de la PR" 7
raz; corps "$GABARIT"; comms 1 "rien" "$CMD"$'\n'"$SORTIE"
temoin "bilan en commentaire" 0 "commentaire 1001" 7
raz; corps "$GABARIT"
temoin "ligne du modele de PR seule (date gabarit)" 1 "Bilan du journal absent" 7
raz; corps "$GABARIT"; comms 1 "$CMD"
temoin "commande sans sortie" 1 "commande sans sortie du bilan" 7
raz; corps "$SORTIE"
temoin "sortie sans commande" 1 "sortie du bilan sans commande datee" 7
raz; corps "$CMD"; comms 1 "$SORTIE"
temoin "commande et sortie dans deux textes distincts" 1 "Bilan du journal absent" 7
raz; corps "bilan_journal.sh --depuis 2026-12-8T05:10"$'\n'"$SORTIE"
temoin "date hors format (mois ou jour sur un chiffre)" 1 "Bilan du journal absent" 7
raz; corps "$CMD"$'\n'"Journal vide ou absent : /x/.claude/journal-agents.jsonl"
temoin "journal vide (admis, signale)" 0 "a confirmer" 7
raz; corps "x"; comms 1 $(for i in $(seq 1 100); do echo "c$i"; done); comms 2 "$CMD"$'\n'"$SORTIE"
temoin "bilan en deuxieme page de commentaires" 0 "commentaire 2000" 7
raz; corps '{"null":1}' ; printf '{"number":7,"body":null}' > "$TEMOIN_DIR/pr.json"
temoin "corps vide (null)" 1 "Bilan du journal absent" 7
raz; printf '{"message":"Not Found"}' > "$TEMOIN_DIR/pr.json"
temoin "reponse de PR sans corps" 2 "reponse illisible" 7
raz; corps "x"; printf '{"message":"x"}' > "$TEMOIN_DIR/c1.json"
temoin "page de commentaires qui n'est pas une liste" 2 "illisible" 7
raz; corps "$CMD"$'\n'"$SORTIE"; : > "$TEMOIN_DIR/echec"
temoin "appel gh refuse" 2 "controle impossible" 7
raz; corps "$CMD"$'\n'"$SORTIE"
n=$((n+1)); out="$(PATH="/usr/bin/false-inexistant" /bin/bash "$script" 7 2>&1)"; c=$?
if [ "$c" -eq 2 ] && printf '%s' "$out" | grep -qF "gh introuvable"; then echo "OK    gh absent"; else echo "ECHEC : gh absent (code $c ; $out)"; echecs=$((echecs+1)); fi
temoin "sans argument" 2 "usage" 
temoin "argument non numerique" 2 "usage" abc
temoin "deux arguments" 2 "usage" 7 8
temoin "numero commencant par 0" 2 "usage" 07

echo "$n temoins, $echecs echec(s)."
[ "$echecs" -eq 0 ]
