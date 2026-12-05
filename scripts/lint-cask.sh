#!/usr/bin/env bash
# Vérifie le cask Homebrew comme dans un vrai tap : rendu avec une version fictive, copie dans un tap local
# temporaire, puis `brew style` et `brew audit --strict`. Usage : scripts/lint-cask.sh [version] [sha256]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-0.0.0}"
SHA256="${2:-$(printf '0%.0s' {1..64})}"
TAP="keepawake-ci/lint"

cleanup() {
    brew untrust "$TAP" >/dev/null 2>&1 || true
    brew untap --force "$TAP" >/dev/null 2>&1 || true
}
trap cleanup EXIT
cleanup

export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
brew tap-new --no-git "$TAP" >/dev/null
TAP_DIR="$(brew --repository "$TAP")"
mkdir -p "$TAP_DIR/Casks"
"$ROOT/scripts/render-cask.sh" "$VERSION" "$SHA256" > "$TAP_DIR/Casks/keepawake.rb"

brew style "$TAP_DIR/Casks/keepawake.rb"
# Homebrew 7 refuse de charger un tap non approuvé : le tap temporaire est le nôtre.
brew trust "$TAP" >/dev/null
brew audit --cask --strict "$TAP/keepawake"
echo "✅ Cask valide"
