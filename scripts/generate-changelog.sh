#!/usr/bin/env bash
# Génère le changelog à partir des commits de `main` (titres de PR squashées, au format Conventional Commits).
#
#   scripts/generate-changelog.sh                 # CHANGELOG.md complet, sur la sortie standard
#   scripts/generate-changelog.sh --section v1.2.0  # section d'une version (notes de release)
#
# Regroupement : feat → Features, fix → Bug fixes, docs → Documentation, le reste → Maintenance.
# Les commits du changelog lui-même sont ignorés.
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/babeuloula/keep-awake}"

# Versions publiées, de la plus récente à la plus ancienne.
tags() {
    git tag --list 'v*' --sort=-v:refname
}

# Tag qui précède `$1`, vide pour la première version.
previous_tag() {
    local found=0
    while IFS= read -r tag; do
        if (( found )); then
            echo "$tag"
            return
        fi
        [[ "$tag" == "$1" ]] && found=1
    done < <(tags)
}

# Affiche les entrées d'un groupe (`$2` : regex des types) pour l'intervalle `$1`.
entries() {
    local range="$1" types="$2"
    git log "$range" --no-merges --format='%s' \
        | grep -Ev '^docs(\(changelog\))?: (update )?changelog' \
        | grep -E "^(${types})(\([^)]*\))?!?: " \
        | sed -E "s/^[a-z]+(\([^)]*\))?!?: //" \
        | sed -E "s#\(\#([0-9]+)\)#([\#\1](${REPO_URL}/pull/\1))#g" \
        | sed -E 's/^/- /' || true
}

section() {
    local tag="$1" previous range date
    previous="$(previous_tag "$tag")"
    range="${previous:+$previous..}$tag"
    date="$(git log -1 --format=%cs "$tag")"

    echo "## [${tag#v}](${REPO_URL}/releases/tag/${tag}) - ${date}"
    local title types body other
    for group in "Features:feat" "Bug fixes:fix" "Documentation:docs" "Maintenance:ci|test|chore|refactor|build|perf|style"; do
        title="${group%%:*}"
        types="${group#*:}"
        body="$(entries "$range" "$types")"
        if [[ -n "$body" ]]; then
            printf '\n### %s\n\n%s\n' "$title" "$body"
        fi
    done
    echo
}

full() {
    cat <<HEADER
# Changelog

All notable changes to KeepAwake. This file is generated from the commit history by the release workflow
(\`scripts/generate-changelog.sh\`): do not edit it by hand. Versions follow [SemVer](https://semver.org).

HEADER
    while IFS= read -r tag; do
        section "$tag"
    done < <(tags)
}

if [[ "${1:-}" == "--section" ]]; then
    section "${2:?Usage: $0 --section vX.Y.Z}"
else
    full
fi
