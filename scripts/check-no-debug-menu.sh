#!/usr/bin/env bash
# Échoue si le menu développeur (KA-28), réservé au debug, est présent dans un des binaires donnés.
# Usage : scripts/check-no-debug-menu.sh binaire [...]   (testé par scripts/test-check-no-debug-menu.sh)
#
# Pas de `strings | grep -q` : grep s'arrête à la première occurrence, strings reçoit SIGPIPE et, avec `pipefail`,
# le tube échoue justement quand le menu est trouvé (KA-40). La sortie est donc lue en entier avant la recherche.
set -euo pipefail

(( $# > 0 )) || { echo "Usage : $0 binaire [...]" >&2; exit 2; }

for binary in "$@"; do
    [[ -f "$binary" ]] || { echo "❌ Binaire introuvable : $binary" >&2; exit 1; }
    content="$(strings -a "$binary")"
    if [[ "$content" == *DeveloperMenu* ]]; then
        echo "❌ Le menu développeur est présent dans $binary" >&2
        exit 1
    fi
done
echo "✅ Pas de menu développeur"
