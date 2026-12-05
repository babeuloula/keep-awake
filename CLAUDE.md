# KeepAwake — guide pour l'agent

App macOS 26+ qui ajoute au Centre de contrôle un interrupteur « Rester éveillé » (veille système + écran,
équivalent `caffeinate -di`) via des assertions IOKit, sans droits admin ni réseau. Spec complète : `SPEC.md`.

## Règles non négociables

- Code en anglais ; commentaires et DocC en français.
- Aucune chaîne en dur dans l'UI : String Catalogs EN + FR. Une clé non traduite fait échouer la CI.
- Aucun droit admin (`pmset`, `sudo`…), aucun réseau, aucune dépendance tierce dans l'app.
- `KeepAwakeCore` n'importe que Foundation (contrôlé en CI). Le système est derrière des ports.
- Chaque fonctionnalité arrive avec ses tests (Swift Testing). Couverture du cœur ≥ 90 %.
- Ambiguïté → mini ADR dans `docs/decisions/NNNN-titre.md`, pas d'improvisation silencieuse.
- SOLID, KISS, YAGNI, injection par initialiseur, `Clock` injectée (jamais `Date()` dans le cœur).

## Structure

- `project.yml` : projet XcodeGen (le `.xcodeproj` est généré, non versionné).
- `Packages/KeepAwakeKit` : package SwiftPM, cibles `KeepAwakeCore` (Swift pur) et `KeepAwakeSystem` (IOKit…).
- `App/` : app agent (barre des menus). `ControlExtension/` : extension WidgetKit (commande).
- `scripts/` : contrôles CI. `docs/` : architecture, ADR, tests, release.

## Commandes

```sh
make bootstrap   # xcodegen + swiftlint via Homebrew
make test        # tests du package
make lint        # SwiftLint + swift-format (strict)
make format      # reformate
make build       # génère le projet et compile (Release universel par défaut)
```

## Git

Une branche par ticket (`feat/KA-<n>-titre`), Conventional Commits avec l'identifiant du ticket, `main` toujours
verte, merge après CI verte. Release : workflow « Release » lancé à la main avec la version (`docs/release.md`).
Le titre de PR devient le commit squashé et l'entrée du `CHANGELOG.md`, généré à chaque release : ne jamais
l'éditer à la main.
