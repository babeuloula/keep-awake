#!/usr/bin/env bash
# Garantit que KeepAwakeCore reste en Swift pur : seul `import Foundation` est autorisé
# (règle 5 de la spec). Tout autre import (AppKit, SwiftUI, IOKit…) fait échouer la CI.
set -euo pipefail

CORE_DIR="${1:-Packages/KeepAwakeKit/Sources/KeepAwakeCore}"
ALLOWED='^(@testable[[:space:]]+|@_exported[[:space:]]+|@preconcurrency[[:space:]]+)*import[[:space:]]+(struct[[:space:]]+|class[[:space:]]+|enum[[:space:]]+|protocol[[:space:]]+|func[[:space:]]+)?Foundation([.[:space:]]|$)'

[[ -d "$CORE_DIR" ]] || { echo "❌ Dossier introuvable : $CORE_DIR" >&2; exit 1; }

violations="$(grep -rnE '^[[:space:]]*(@[A-Za-z_]+[[:space:]]+)*import[[:space:]]' --include='*.swift' "$CORE_DIR" \
    | while IFS= read -r line; do
        statement="$(echo "${line#*:*:}" | sed -E 's/^[[:space:]]+//')"
        [[ "$statement" =~ $ALLOWED ]] || echo "$line"
    done)"

if [[ -n "$violations" ]]; then
    echo "❌ KeepAwakeCore ne doit importer que Foundation :"
    echo "$violations"
    exit 1
fi
echo "✅ KeepAwakeCore n'importe que Foundation"
