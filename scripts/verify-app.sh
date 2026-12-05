#!/usr/bin/env bash
# Vérifie qu'un KeepAwake.app est distribuable : extension embarquée, binaires universels,
# signature valide. Usage : scripts/verify-app.sh chemin/vers/KeepAwake.app
set -euo pipefail

APP="${1:?Usage: $0 chemin/vers/KeepAwake.app}"
APPEX="$APP/Contents/PlugIns/KeepAwakeControl.appex"
EXPECTED_ARCHS="arm64 x86_64"

fail() { echo "❌ $*" >&2; exit 1; }

[[ -d "$APP" ]] || fail "Application introuvable : $APP"
[[ -d "$APPEX" ]] || fail "Extension de commande absente : $APPEX"

check_archs() {
    local binary="$1"
    local archs
    archs="$(lipo -archs "$binary" | tr ' ' '\n' | sort | xargs)"
    [[ "$archs" == "$EXPECTED_ARCHS" ]] || fail "Architectures inattendues pour $binary : '$archs' (attendu : '$EXPECTED_ARCHS')"
    echo "✅ $(basename "$binary") : $archs"
}

check_archs "$APP/Contents/MacOS/KeepAwake"
check_archs "$APPEX/Contents/MacOS/KeepAwakeControl"

[[ -f "$APP/Contents/Resources/AppIcon.icns" ]] || fail "Icône de l'app absente"
echo "✅ Icône de l'app"

codesign --verify --deep --strict --verbose=2 "$APP" || fail "Signature invalide"
echo "✅ Signature valide"

# L'extension WidgetKit doit être sandboxée, sinon le système refuse de la charger.
codesign -d --entitlements - --xml "$APPEX" 2>/dev/null | grep -q "com.apple.security.app-sandbox" \
    || fail "L'extension n'a pas l'entitlement app-sandbox"
echo "✅ Extension sandboxée"

# Le menu développeur (KA-28) ne doit jamais être compilé dans une build distribuée.
if [[ "${ALLOW_DEBUG_MENU:-0}" != "1" ]] && strings -a "$APP/Contents/MacOS/KeepAwake" | grep -q "DeveloperMenu"; then
    fail "Le menu développeur est présent dans la build"
fi
echo "✅ Pas de menu développeur"
