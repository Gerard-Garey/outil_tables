#!/usr/bin/env bash
###############################################################################
#  .claude/outils/controle_handoff.sh  --  handoff a jour avant la sortie du
#  brouillon
#
#  Controle que le commit designe (par defaut HEAD, le dernier commit de la
#  branche de travail) est un commit de handoff :
#    - un seul parent ou aucun (commit racine) : pas un commit de fusion ;
#    - docs/handoff.md ajoute, ou modifie dans son contenu (un changement de
#      mode seul ne suffit pas), et aucun autre chemin touche, pointeurs de
#      sous-modules compris ;
#    - docs/handoff.md fichier ordinaire a cette revision (ni lien symbolique,
#      ni sous-module ; un changement de type est refuse), au contenu non
#      vide et non reduit a des blancs.
#  La PR de la branche de travail ne sort du brouillon que si ce controle
#  passe ; la session principale en cite la sortie. Regle :
#  docs/agents/handoff.md.
#
#  Le depot controle est celui du repertoire courant, pas celui ou le script
#  est range. Le script n'ecrit aucun fichier et ne lance aucune commande git
#  qui modifie le depot ; seule reserve, un clone partiel (--filter=blob:none),
#  ou git recupere a la lecture le contenu de docs/handoff.md s'il manque et
#  l'ajoute a .git/objects.
#
#  Usage : bash .claude/outils/controle_handoff.sh [revision]
#  Codes : 0 handoff a jour ; 1 handoff pas a jour (raisons affichees) ;
#          2 erreur d'usage (hors d'un depot git, revision inconnue, argument
#          en trop ou option) ou controle impossible (clone superficiel,
#          greffe, echec d'une commande git).
###############################################################################
set -euo pipefail

# Chemin controle, relatif a la racine du depot : comparaison exacte (ni
# docs/handoff.md.bak, ni autre/docs/handoff.md).
CHEMIN="docs/handoff.md"

# Les references de remplacement (git replace) sont ignorees : elles peuvent
# masquer une fusion ou substituer un parent.
export GIT_NO_REPLACE_OBJECTS=1

# Tout echec d'une commande git en cours de route (objet manquant, depot
# abime) finit en code 2, jamais en 0 ni en 1.
echec() {
  echo "controle impossible : une commande git a echoue (ligne $1 du script), voir son message ci-dessus." >&2
  exit 2
}
trap 'echec $LINENO' ERR

usage() { echo "usage : $0 [revision]" >&2; exit 2; }
[ $# -le 1 ] || usage
rev="${1-HEAD}"
case "$rev" in -*) usage ;; esac

# Depot : celui du repertoire courant. Aucune racine n'est calculee et aucun
# pathspec n'est passe a git : diff-tree donne des chemins relatifs a la
# racine du depot, quel que soit le sous-repertoire d'ou le script est lance,
# et le contenu se lit par l'identifiant de son blob.
command -v git >/dev/null 2>&1 || { echo "git introuvable : controle impossible." >&2; exit 2; }
if ! err="$(git rev-parse --git-dir 2>&1 >/dev/null)"; then
  echo "hors d'un depot git : $PWD" >&2
  echo "  $err" >&2
  exit 2
fi
sha="$(git rev-parse --verify --quiet "$rev^{commit}" 2>/dev/null)" \
  || { echo "revision inconnue (ou qui ne designe pas un commit) : $rev" >&2; exit 2; }
court="$(git rev-parse --short "$sha")"
objet="$(git log -1 --no-show-signature --format=%s "$sha" --)"
libelle="$court (« $objet »)"

# Parents reels, lus dans l'en-tete de l'objet commit. Un commit de fusion
# n'est pas un commit de handoff, meme s'il n'apporte que docs/handoff.md.
brut="$(git cat-file commit "$sha")"
reels=""
while IFS= read -r ligne; do
  case "$ligne" in
    "parent "*) reels="$reels ${ligne#parent }" ;;
    "") break ;;
  esac
done < <(printf '%s\n' "$brut")
set -- $reels
if [ $# -gt 1 ]; then
  echo "Handoff pas a jour : le commit $libelle est un commit de fusion ($# parents)."
  exit 1
fi

# Parents que git emploie pour le diff : ils different des parents reels dans
# un clone superficiel (le commit de bord parait sans parent, son diff serait
# celui d'un commit racine) et sous une greffe (.git/info/grafts).
vus="$(git rev-list --parents -n 1 "$sha" --)"
if [ "${vus#"$sha"}" != "$reels" ]; then
  echo "controle impossible : le parent du commit $libelle n'est pas celui que git emploie (clone superficiel : git fetch --unshallow, puis relancer ; ou greffe : .git/info/grafts)." >&2
  exit 2
fi

# Chemins touches par le commit, au format brut (modes, blobs avant et apres,
# statut, chemin). --root : un commit racine est compare a l'arbre vide ;
# --no-renames : un renommage apparait comme une suppression et un ajout ;
# --ignore-submodules=none : un sous-module marque ignore = all reste liste.
# Un chemin a caracteres speciaux sort entre guillemets et ne peut pas etre
# pris pour le chemin controle.
modifs="$(git -c core.quotePath=false diff-tree -r --root --no-renames --no-abbrev --ignore-submodules=none --no-commit-id --raw "$sha" --)"
statut_h=""
mode_h=""
avant_h=""
apres_h=""
autres=""
while IFS=$'\t' read -r meta chemin; do
  [ -n "$meta" ] || continue
  if [ "$chemin" = "$CHEMIN" ]; then
    set -- $meta
    mode_h="$2"; avant_h="$3"; apres_h="$4"; statut_h="$5"
  else
    autres="$autres      ${meta##* }  $chemin"$'\n'
  fi
done < <(printf '%s\n' "$modifs")

raisons=""
[ -z "$autres" ] || raisons="  - il touche d'autres chemins que $CHEMIN :"$'\n'"$autres"
case "$statut_h" in
  A|M)
    if [ "$statut_h" = M ] && [ "$avant_h" = "$apres_h" ]; then
      raisons="$raisons  - il ne change que le mode de $CHEMIN, pas son contenu"$'\n'
    else
      # Present a cette revision : fichier ordinaire, et pas seulement des blancs
      case "$mode_h" in
        100644|100755)
          contenu="$(git cat-file blob "$apres_h")"
          case "$contenu" in
            *[![:space:]]*) ;;
            *) raisons="$raisons  - $CHEMIN est vide (ou reduit a des blancs) a cette revision"$'\n' ;;
          esac ;;
        *) raisons="$raisons  - $CHEMIN n'est pas un fichier ordinaire a cette revision (lien symbolique ou sous-module)"$'\n' ;;
      esac
    fi ;;
  "") raisons="$raisons  - il ne touche pas $CHEMIN"$'\n' ;;
  D)  raisons="$raisons  - il supprime ou renomme $CHEMIN"$'\n' ;;
  *)  raisons="$raisons  - il change le type de $CHEMIN (statut git $statut_h)"$'\n' ;;
esac

if [ -n "$raisons" ]; then
  printf 'Handoff pas a jour : le commit %s\n%s' "$libelle" "$raisons"
  exit 1
fi
echo "Handoff a jour : le commit $libelle ne modifie que $CHEMIN."
