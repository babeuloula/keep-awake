# Publier une version

## Principe

Un tag `vX.Y.Z` poussé sur GitHub déclenche `.github/workflows/release.yml` :

1. la CI complète (lint, architecture, tests, traductions, build universel) ;
2. `scripts/package-release.sh X.Y.Z` : archive Release universelle (arm64 + x86_64), version injectée dans
   `CFBundleShortVersionString` et `CFBundleVersion`, signature ad hoc (extension puis app, avec leurs
   entitlements, sans `--deep`), vérifications (`lipo`, `codesign --verify --deep --strict`, sandbox de
   l'extension, numéro de version), puis `KeepAwake-X.Y.Z.zip` (`ditto -c -k --keepParent`) et son `.sha256` ;
3. une release GitHub avec l'archive, la somme SHA-256, les instructions d'installation et les notes générées
   depuis les PR.

Toute version `0.x.y` ou avec un suffixe (`1.0.0-beta.1`) est publiée en **préversion**.

## Procédure

```sh
git checkout main && git pull
# Mettre à jour CHANGELOG.md (section de la version), via une PR.
git tag -a v0.1.0 -m "KeepAwake 0.1.0"
git push origin v0.1.0
```

Suivre le workflow dans l'onglet *Actions*, puis faire la recette manuelle (`docs/testing.md`) sur l'archive
publiée.

## Construire l'archive en local

```sh
make release-zip VERSION=0.1.0
# → build/release/KeepAwake-0.1.0.zip et KeepAwake-0.1.0.zip.sha256
```

## Signature

Ad hoc, sans compte Apple Developer : voir [ADR 0003](decisions/0003-ad-hoc-signing-and-gatekeeper.md).
Le tap Homebrew (cask) viendra plus tard (Epic 8).

## Répétition à blanc

*Actions → Release → Run workflow* avec une version (par défaut `0.0.0-dryrun`) : même chaîne (CI, packaging,
notes), sans tag ni release ; l'archive est disponible en artefact du workflow.
