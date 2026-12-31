# Publier une version

## Principe

Une release se lance **à la main**, depuis `main` : *Actions → Release → Run workflow*, avec la version (`v0.1.0`,
`v1.2.0`, `v1.3.0-beta.1`). Le workflow (`.github/workflows/release.yml`, même principe que PhotoSwipe) fait tout :

1. vérifie que la version est inédite et que **la CI du commit de `main` est verte** (rien n'est relancé) ;
2. crée la branche `release/vX.Y.Z` et y commite `CHANGELOG.md`, **régénéré automatiquement** ;
3. construit l'archive (`scripts/package-release.sh` : universelle, version injectée, signature ad hoc de
   l'extension puis de l'app, vérifications, `KeepAwake-X.Y.Z.zip` et sa somme SHA-256) ;
4. pose le tag `vX.Y.Z` sur le commit du changelog et crée la **release GitHub** : instructions d'installation,
   section du changelog de la version, archive et somme SHA-256 ;
5. pousse le **cask Homebrew** sur le tap, sauf pour une version avec suffixe ;
6. ouvre la PR `release/vX.Y.Z` → `main` et la **merge aussitôt** (contournement admin : elle ne contient que le
   changelog).

Si une étape échoue avant le tag, rien n'est publié. Toute version `0.x.y` ou avec un suffixe est publiée en
**préversion** sur GitHub.

Une version **avec suffixe** (`v1.3.0-beta.1`) n'est jamais poussée sur le tap Homebrew : il ne contient qu'un cask, et
`brew upgrade` installerait la bêta chez tous les utilisateurs. Elle se télécharge depuis la page de la release. Les
versions `0.x.y` sans suffixe, elles, sont bien publiées sur le tap.

## Secrets

| Secret | Contenu |
| --- | --- |
| `HOMEBREW_TAP_DEPLOY_KEY` | Clé SSH privée ; la clé publique est une clé de déploiement **en écriture** sur `babeuloula/homebrew-tap` uniquement |
| `KEEPAWAKE_RELEASE_TOKEN` | Jeton personnel **à grain fin**, dépôt `keep-awake` seul, permissions *Contents* et *Pull requests* en écriture |

`KEEPAWAKE_RELEASE_TOKEN` sert à merger la PR du changelog sans attendre la CI (contournement admin de la protection
de `main`) : une PR ouverte par le jeton automatique de GitHub Actions ne peut pas l'être. Sans lui, la PR est ouverte
et se merge à la main (cocher alors *Settings → Actions → General → Allow GitHub Actions to create and approve pull
requests*).

Créer le jeton : GitHub → *Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate
new token* ; *Repository access* : `babeuloula/keep-awake` seulement ; *Permissions* : Contents et Pull requests en
*Read and write*. Puis `gh secret set KEEPAWAKE_RELEASE_TOKEN --repo babeuloula/keep-awake`.

## Changelog automatique

`CHANGELOG.md` n'est **jamais édité à la main**. `scripts/generate-changelog.sh` le régénère depuis l'historique de
`main` : les titres de PR squashées (Conventional Commits) sont regroupés par version et par type (`feat` →
Features, `fix` → Bug fixes, `docs` → Documentation, le reste → Maintenance), avec un lien vers chaque PR. Il suffit
donc de donner aux PR un titre clair au format Conventional Commits.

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
