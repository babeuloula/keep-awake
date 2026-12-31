#!/usr/bin/env bash
# Teste scripts/check-no-debug-menu.sh avec de faux binaires volumineux : le contrôle doit vraiment échouer quand le
# menu développeur est présent (KA-40). Usage : scripts/test-check-no-debug-menu.sh
set -euo pipefail

CHECK="$(cd "$(dirname "$0")" && pwd)/check-no-debug-menu.sh"
DIR="$(mktemp -d)"
trap '/bin/rm -rf "$DIR"' EXIT

failures=0

# expect <ok|ko> <description> <arguments du contrôle…>
expect() {
    local expected="$1" description="$2" actual=ok
    shift 2
    "$CHECK" "$@" >/dev/null 2>&1 || actual=ko
    if [[ "$actual" == "$expected" ]]; then
        echo "✅ $description"
    else
        echo "❌ $description : attendu $expected, obtenu $actual" >&2
        failures=$((failures + 1))
    fi
}

# Bien plus que le tampon d'un tube : c'est ce qui masquait la détection.
filler() { seq -f 'filler string number %.0f' 1 20000; }

filler > "$DIR/clean"
{ echo "DeveloperMenu"; filler; } > "$DIR/menu-first"
{ filler; echo "DeveloperMenu"; } > "$DIR/menu-last"

expect ok "Sans menu développeur : accepté" "$DIR/clean"
expect ko "Menu développeur au début du binaire : refusé" "$DIR/menu-first"
expect ko "Menu développeur à la fin du binaire : refusé" "$DIR/menu-last"
expect ko "Menu développeur dans le second fichier : refusé" "$DIR/clean" "$DIR/menu-first"
expect ko "Binaire introuvable : refusé" "$DIR/missing"
expect ko "Aucun binaire donné : refusé"

exit "$((failures > 0))"
