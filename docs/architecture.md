# Architecture

## Modules

| Module | Rôle | Dépend de |
| --- | --- | --- |
| `KeepAwakeCore` | Modèles, session, minuteur, garde-fous, ports (protocoles) | Foundation uniquement |
| `KeepAwakeSystem` | Adaptateurs macOS qui implémentent les ports (IOKit, notifications…) | `KeepAwakeCore` |
| `KeepAwakePresentation` | `AppModel` (`@Observable`) : état du menu, actions, testable sans SwiftUI | `KeepAwakeCore` |
| `KeepAwakeTestSupport` | `TestClock` et fakes des ports, pour les tests uniquement | `KeepAwakeCore` |
| `KeepAwake` (app) | Agent barre des menus, vues SwiftUI, composition des dépendances (`AppEnvironment`) | Core, System, Presentation |
| `KeepAwakeControl` | Extension WidgetKit : commande du Centre de contrôle | Core, System |

Toutes ces bibliothèques sont des cibles d'un même package SwiftPM local
(`Packages/KeepAwakeKit`), voir [ADR 0001](decisions/0001-xcodegen-and-single-package.md).

```text
App / Extension  ──▶  KeepAwakeCore  ◀──  KeepAwakeSystem
        └──────────────────────────────────────┘ (composition dans l'app)
```

## Dépendances tierces

Aucune dans l'app ni dans l'extension. Outils de build uniquement : XcodeGen et SwiftLint (installés via Homebrew).

## Icône

L'icône de l'app (Dock, Finder, galerie des commandes) est dessinée en code par `scripts/generate-app-icon.swift`,
qui génère `App/Resources/Assets.xcassets/AppIcon.appiconset` : `swift scripts/generate-app-icon.swift` après une
modification du dessin. Pas de SF Symbols, interdits dans les icônes d'app par la licence Apple.
