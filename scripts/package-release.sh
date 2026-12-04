#!/usr/bin/env bash
# Construit l'archive distribuable de KeepAwake pour une version donnée.
#
#   scripts/package-release.sh 1.2.3
#
# Étapes : génération du projet → archive Release universelle (arm64 + x86_64) avec la version injectée →
# signature ad hoc (extension d'abord, puis app, chacune avec ses entitlements, sans --deep) →
# vérifications → build/release/KeepAwake-<version>.zip et sa somme SHA-256.
set -euo pipefail

VERSION="${1:?Usage: $0 <version X.Y.Z>}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || { echo "❌ Version invalide : $VERSION" >&2; exit 1; }
# CFBundleVersion n'accepte que des entiers séparés par des points : on retire l'éventuel suffixe (-beta.1…).
BUNDLE_VERSION="${VERSION%%-*}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build/release"
ARCHIVE="$OUT/KeepAwake.xcarchive"
APP="$OUT/KeepAwake.app"
APPEX="$APP/Contents/PlugIns/KeepAwakeControl.appex"
ZIP="$OUT/KeepAwake-$VERSION.zip"

cd "$ROOT"
/bin/rm -rf "$OUT"
mkdir -p "$OUT"

xcodegen generate --quiet

xcodebuild archive \
    -project KeepAwake.xcodeproj \
    -scheme KeepAwake \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -archivePath "$ARCHIVE" \
    -derivedDataPath "$ROOT/build/DerivedData" \
    MARKETING_VERSION="$VERSION" \
    CURRENT_PROJECT_VERSION="$BUNDLE_VERSION" \
    -quiet

ditto "$ARCHIVE/Products/Applications/KeepAwake.app" "$APP"

# Signature ad hoc explicite, de l'intérieur vers l'extérieur (--deep ignorerait les entitlements de l'extension).
codesign --force --sign - --timestamp=none \
    --entitlements ControlExtension/KeepAwakeControl.entitlements "$APPEX"
codesign --force --sign - --timestamp=none \
    --entitlements App/KeepAwake.entitlements "$APP"

scripts/verify-app.sh "$APP"

actual_version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
[[ "$actual_version" == "$VERSION" ]] || { echo "❌ Version du bundle : $actual_version (attendu : $VERSION)" >&2; exit 1; }
echo "✅ Version $actual_version"

ditto -c -k --keepParent "$APP" "$ZIP"
(cd "$OUT" && shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256")

echo "📦 $ZIP"
cat "$ZIP.sha256"
