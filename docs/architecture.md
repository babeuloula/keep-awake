# Architecture

## Modules

| Module | Rôle | Dépend de |
| --- | --- | --- |
| `KeepAwakeCore` | Modèles, session, minuteur, garde-fous, ports (protocoles) | Foundation uniquement |
| `KeepAwakeSystem` | Adaptateurs macOS qui implémentent les ports (IOKit, notifications…) | `KeepAwakeCore` |
| `KeepAwake` (app) | Agent barre des menus, UI SwiftUI, composition des dépendances | Core, System |
| `KeepAwakeControl` | Extension WidgetKit : commande du Centre de contrôle | Core, System |

`KeepAwakeCore` et `KeepAwakeSystem` sont deux cibles d'un même package SwiftPM local
(`Packages/KeepAwakeKit`), voir [ADR 0001](decisions/0001-xcodegen-and-single-package.md).

```text
App / Extension  ──▶  KeepAwakeCore  ◀──  KeepAwakeSystem
        └──────────────────────────────────────┘ (composition dans l'app)
```

## Dépendances tierces

Aucune dans l'app ni dans l'extension. Outils de build uniquement : XcodeGen et SwiftLint (installés via Homebrew).
