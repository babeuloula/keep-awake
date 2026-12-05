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
git tag -a v0.1.0 -m "KeepAwake 0.1.0"
git push origin v0.1.0
```

Suivre le workflow dans l'onglet *Actions*, puis faire la recette manuelle (`docs/testing.md`) sur l'archive
publiée.

## Changelog automatique

`CHANGELOG.md` n'est **jamais édité à la main**. `scripts/generate-changelog.sh` le régénère depuis l'historique de
`main` : les titres de PR squashées (Conventional Commits) sont regroupés par version (tags `vX.Y.Z`) et par type
(`feat` → Features, `fix` → Bug fixes, `docs` → Documentation, le reste → Maintenance), avec un lien vers chaque PR.

À chaque tag, le workflow de release :

1. met la section de la version dans les notes de la release GitHub ;
2. régénère `CHANGELOG.md` et le pousse sur `main` (`docs: changelog for vX.Y.Z`). Le ruleset de `main` autorise
   GitHub Actions à pousser directement ; tout le reste passe par une PR.

Il suffit donc de donner aux PR un titre clair au format Conventional Commits.

## Construire l'archive en local

```sh
make release-zip VERSION=0.1.0
# → build/release/KeepAwake-0.1.0.zip et KeepAwake-0.1.0.zip.sha256
```

## Signature

Ad hoc, sans compte Apple Developer : voir [ADR 0003](decisions/0003-ad-hoc-signing-and-gatekeeper.md).
## Homebrew

Après la release, le job **Tap Homebrew** génère le cask (`scripts/render-cask.sh`, à partir de
`packaging/homebrew/keepawake.rb.template`) avec la version et la somme SHA-256, puis le pousse sur
[babeuloula/homebrew-tap](https://github.com/babeuloula/homebrew-tap) (commit `keepawake X.Y.Z`).

- Accès : clé de déploiement SSH en écriture sur le seul dépôt du tap ; sa clé privée est le secret
  `HOMEBREW_TAP_DEPLOY_KEY` de ce dépôt. Pour la renouveler : générer une paire `ssh-keygen -t ed25519`, remplacer
  la clé de déploiement du tap (Settings → Deploy keys, « Allow write access ») et le secret.
- Le cask est vérifié à chaque CI : `make cask-lint` (`brew style` + `brew audit --strict` dans un tap temporaire).
- Quarantaine retirée à l'installation : [ADR 0007](decisions/0007-homebrew-quarantine-removal.md).

## Répétition à blanc

*Actions → Release → Run workflow* avec une version (par défaut `0.0.0-dryrun`) : même chaîne (CI, packaging,
notes), sans tag ni release ; l'archive est disponible en artefact du workflow.
