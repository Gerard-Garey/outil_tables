#!/usr/bin/env bash
###############################################################################
#  .claude/outils/controle_escalades_temoins.sh  --  temoins de
#  .claude/outils/controle_escalades.sh (issue #582)
#
#  Simule l'API GitHub par un gh factice place en tete du PATH : il lit
#  $TEMOIN_DIR/pr.json et $TEMOIN_DIR/c<page>.json, et echoue si
#  $TEMOIN_DIR/echec existe. N'ecrit que sous un repertoire temporaire,
#  supprime en sortie. Chaque temoin donne le code de sortie et un extrait du
#  message attendus ; code de sortie non nul si un temoin echoue.
#
#  Usage : bash .claude/outils/controle_escalades_temoins.sh
###############################################################################
set -uo pipefail
script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/controle_escalades.sh"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/temoins_escalades.XXXXXX")" || exit 2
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

ENTETE='agent                    modele(s) servi(s)               n reprises  appels    ctx moyen      ctx max duree moy'
L_AUDIT='audit                    claude-opus-5-5                  2        0      50       100000       100000      100s'
L_ARCHA='architect-approfondi     claude-opus-5-5                  1        0      62       246327       246327     1147s'
L_ARCH='architect                claude-opus-5-5                  1        0      43       130801       130801      622s'
L_FABLE='architect-approfondi     claude-fable-5-2                 1        0      52       284742       284742     3328s'
L_INC='?                        ?                                1        0       3         1000         1000        1s'
PIED='periode : lignes datees a partir de 2026-12-16T15:34:57Z (UTC) ; lignes sans date exclues : 0'
bilan() { local b=$'```\n'"$ENTETE"; for l in "$@"; do b="$b"$'\n'"$l"; done; printf '%s' "$b"$'\n'"$PIED"$'\n```'; }
TITRE='## Escalades, relances et arrêts'
E_AUDIT='- (1) #572 / `audit` / modèle de la fiche / — / conforme / `abc1234`'
E_ARCHA='- Point d'"'"'étape / `architect-approfondi` / modèle de la fiche / jugement / revue requise / `786b361`'
E_ARCH='- Consignation / `architect` de base / Opus / — / complet / `def5678`'

raz; corps "$(bilan "$L_AUDIT" "$L_ARCHA")"$'\n\n'"$TITRE"$'\n\n'"$E_AUDIT"$'\n'"$E_ARCHA"
temoin "chaque agent du bilan a sa ligne" 0 "completes" 7
raz; corps "$(bilan "$L_AUDIT" "$L_ARCHA")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"
temoin "agent du bilan sans ligne" 1 "audit                      2 consultation(s) au bilan,   0 ligne(s) qui le nomment : SANS LIGNE" 7
raz; corps "$(bilan "$L_ARCH" "$L_ARCHA")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"
temoin "fiche de base nommee seulement par sa variante -approfondi" 1 "architect                  1 consultation(s) au bilan,   0 ligne(s)" 7
raz; corps "$(bilan "$L_ARCH" "$L_ARCHA")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"$'\n'"$E_ARCH"
temoin "fiche de base et variante, chacune sa ligne" 0 "completes" 7
raz; corps "$(bilan "$L_FABLE")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"
temoin "agent servi par Fable sans ligne Fable" 1 "servi par Fable au bilan" 7
raz; corps "$(bilan "$L_FABLE")"$'\n\n'"$TITRE"$'\n\n- ADR (0″) / `architect-approfondi` / **Fable** / § 4.1 / revue requise / ADR proposé'
temoin "agent servi par Fable avec ligne Fable" 0 "completes" 7
raz; corps "$TITRE"$'\n\n'"$E_AUDIT"$'\n'"$E_ARCHA"; comms 1 "rien" "$(bilan "$L_AUDIT")"
temoin "bilan en commentaire, lignes au corps" 0 "completes" 7
raz; corps "$(bilan "$L_AUDIT")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"$'\n\n## Contrôles\n\n- [ ] `audit` revue finale'
temoin "agent nomme seulement hors de la section" 1 "SANS LIGNE" 7
raz; corps "$(bilan "$L_AUDIT")"$'\n\n'"$TITRE"$'\n\n- Revue finale :\n  - `audit` effort `high`, conforme'
temoin "sous-puce comptee" 0 "completes" 7
raz; corps "$(bilan "$L_AUDIT" "$L_INC")"$'\n\n'"$TITRE"$'\n\n'"$E_AUDIT"
temoin "agent « ? » non controle" 0 "non controle" 7
raz; corps "$(bilan "$L_AUDIT")"$'\n\n'"$TITRE"$'\n\n'"$E_ARCHA"; comms 1 "$(bilan "$L_ARCH")"
temoin "agents de deux bilans (branche et hors branche) reunis" 1 "Lignes d'escalade incompletes : 2 agent(s) sans ligne" 7
raz; corps "$TITRE"$'\n\n'"$E_AUDIT"
temoin "aucun bilan colle" 1 "aucun bilan du journal colle" 7
raz; corps "$(bilan "$L_AUDIT")"$'\n\n## Objet\n\n'"$E_AUDIT"
temoin "aucune section d'escalades" 1 "aucune section" 7
raz; corps "x"; comms 1 $(for i in $(seq 1 100); do echo "c$i"; done); comms 2 "$(bilan "$L_AUDIT")"$'\n\n'"$TITRE"$'\n\n'"$E_AUDIT"
temoin "bilan et section en deuxieme page de commentaires" 0 "completes" 7
raz; printf '{"number":7,"body":null}' > "$TEMOIN_DIR/pr.json"
temoin "corps vide (null)" 1 "aucun bilan" 7
raz; printf '{"message":"Not Found"}' > "$TEMOIN_DIR/pr.json"
temoin "reponse de PR sans corps" 2 "reponse illisible" 7
raz; corps "x"; printf '{"message":"x"}' > "$TEMOIN_DIR/c1.json"
temoin "page de commentaires qui n'est pas une liste" 2 "illisible" 7
raz; corps "x"; : > "$TEMOIN_DIR/echec"
temoin "appel gh refuse" 2 "controle impossible" 7
raz; corps "x"
n=$((n+1)); out="$(PATH="/usr/bin/false-inexistant" /bin/bash "$script" 7 2>&1)"; c=$?
if [ "$c" -eq 2 ] && printf '%s' "$out" | grep -qF "gh introuvable"; then echo "OK    gh absent"; else echo "ECHEC : gh absent (code $c ; $out)"; echecs=$((echecs+1)); fi
temoin "sans argument" 2 "usage"
temoin "argument non numerique" 2 "usage" abc
temoin "deux arguments" 2 "usage" 7 8
temoin "numero commencant par 0" 2 "usage" 07

echo "$n temoins, $echecs echec(s)."
[ "$echecs" -eq 0 ]
