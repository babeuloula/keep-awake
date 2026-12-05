#!/usr/bin/env bash
# Génère le cask Homebrew d'une version : scripts/render-cask.sh <version> <sha256> > keepawake.rb
set -euo pipefail

VERSION="${1:?Usage: $0 <version> <sha256>}"
SHA256="${2:?Usage: $0 <version> <sha256>}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]] || { echo "❌ Version invalide : $VERSION" >&2; exit 1; }
[[ "$SHA256" =~ ^[0-9a-f]{64}$ ]] || { echo "❌ SHA-256 invalide : $SHA256" >&2; exit 1; }

TEMPLATE="$(cd "$(dirname "$0")/.." && pwd)/packaging/homebrew/keepawake.rb.template"
sed -e "s/@VERSION@/$VERSION/" -e "s/@SHA256@/$SHA256/" "$TEMPLATE"
