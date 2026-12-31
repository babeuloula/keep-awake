# KeepAwake — Spécification

> Copie de la page « Spécification » du projet Notion KeepAwake (BBL-APP-3). La page Notion fait foi ;
> ce fichier sert de référence hors ligne pour l'agent et les contributeurs.

## 0. Règles non négociables

1. **Code en anglais** (types, fonctions, variables, fichiers, noms de tests). **Commentaires et documentation DocC en français.**
2. **Aucune chaîne en dur dans l'UI** : tout passe par les String Catalogs (`Localizable.xcstrings`, EN par défaut + FR), y compris l'extension et les titres des App Intents (`LocalizedStringResource`). Une clé non traduite fait échouer la CI (§11).
3. **Aucun droit administrateur** : pas de `pmset`, pas de `sudo`, pas de fichier sudoers, pas de helper privilégié. Le blocage passe **uniquement** par les assertions IOKit publiques.
4. **Aucun réseau** : pas d'analytics, pas de crash reporter distant, pas de vérification de mise à jour.
5. **Dépendances inversées** : toute la logique (session, minuteur, garde-fous) vit dans `KeepAwakeCore`, qui ne dépend ni d'AppKit, ni de SwiftUI, ni de WidgetKit, ni d'IOKit. IOKit et le système sont derrière des protocoles.
6. **KISS d'abord** : pas d'abstraction sans besoin réel et testable. Aucune dépendance tierce dans l'app sans justification dans `docs/architecture.md` (objectif : zéro).
7. **Chaque fonctionnalité arrive avec ses tests** (§11).
8. Avant de coder une étape, relire la section concernée. En cas d'ambiguïté, noter l'hypothèse dans `docs/decisions/` (mini ADR). Le ticket de faisabilité (§5.6) passe avant tout le reste.

## 1. Vision et périmètre

Ajouter au Centre de contrôle de macOS un **interrupteur natif** qui empêche la mise en veille automatique et l'extinction de l'écran, typiquement pendant une tâche longue lancée dans le terminal. Sans droits admin, sans réseau.

### Périmètre v1

- Commande `ControlWidgetToggle` « Rester éveillé » dans le Centre de contrôle (épinglable dans la barre des menus).
- App agent dans la barre des menus (`MenuBarExtra`) : état, activer/désactiver, minuteurs prédéfinis, temps restant, réglages, quitter.
- Blocage de la veille système **et** de l'extinction de l'écran via assertions IOKit.
- Session illimitée (bouton) ou minutée (menu).
- Garde-fous : batterie faible, verrouillage de session.
- Notification à la fin d'un minuteur ou quand un garde-fou coupe la session.
- Lancement à la connexion.
- FR + EN.
- Distribution : GitHub Releases (+ tap Homebrew perso, plus tard).

### Hors périmètre v1

Mac capot fermé (nécessite `pmset` et des droits admin), CLI, App Intents dans Raccourcis/Spotlight, déclencheurs automatiques, mouvement de souris simulé.

## 2. Décisions produit validées

| Sujet | Décision |
| --- | --- |
| Plateforme | macOS 26 Tahoe minimum, binaire universel (arm64 + x86_64) |
| Nom | KeepAwake |
| Blocage | Veille système + écran, équivalent `caffeinate -di` |
| Durée | Illimité depuis le bouton du Centre de contrôle ; minuteurs depuis le menu de l'app |
| Interfaces | Commande du Centre de contrôle + icône barre des menus |
| Garde-fous | Batterie faible (seuil réglable), verrouillage de session |
| Options | Lancement à la connexion, notification de fin de minuteur |
| Langues | Anglais + français |
| Signature | Ad hoc (pas de compte Apple Developer payant) |
| Distribution | Archive sur GitHub Releases, cask dans un tap Homebrew perso (plus tard) |
| Réseau | Aucun |

Décisions complémentaires (validées au §16) :

- Minuteurs : **15 min, 30 min, 1 h, 2 h, 4 h**, plus « Illimité ».
- Seuil batterie faible : **10 %** par défaut, réglable de 5 à 50 %, n'agit que sur batterie.
- Garde-fou verrouillage : **désactivé par défaut**, activable.
- Après redémarrage ou relance de l'app : la session **n'est pas restaurée**.
- Bundle identifier : `fr.babeuloula.keepawake`, extension `fr.babeuloula.keepawake.control`.

## 3. Règles métier

### 3.1 Session

Machine à états `KeepAwakeSession` (dans `KeepAwakeCore`) :

```text
inactive ──start(.indefinite | .timed(d))──▶ active(mode, startedAt, endsAt?)
active   ──stop(reason)──▶ inactive
active   ──start(nouveau mode)──▶ active(nouveau mode)   // remplace, ne cumule pas
```

- `StopReason` : `.user`, `.timerExpired`, `.lowBattery`, `.sessionLocked`, `.appTerminating`.
- Une seule session à la fois. Relancer un minuteur pendant une session **remplace** la session en cours.
- La session est la **source de vérité** ; les assertions IOKit, l'icône, la commande et les notifications en découlent.
- Chaque changement d'état est publié en `AsyncStream<SessionState>`.

### 3.2 Minuteur

- Fin calculée à partir d'une `Clock` injectée (jamais `Date()` en direct dans le cœur).
- À l'expiration : `stop(.timerExpired)` puis notification (§3.4).
- Si le Mac a été mis en veille manuellement pendant une session minutée : au réveil, si la fin est dépassée, la session s'arrête immédiatement (`NSWorkspace.didWakeNotification`).
- Temps restant affiché dans le menu, arrondi à la minute.

### 3.3 Garde-fous

Chaque garde-fou est une implémentation de `SessionGuard` qui observe une source d'événements injectée et renvoie, le cas échéant, un `StopReason`.

- `LowBatteryGuard` : sur batterie **et** niveau sous le seuil → `stop(.lowBattery)`. Sur secteur, jamais. Mac sans batterie : garde-fou indiqué comme indisponible.
- `SessionLockGuard` : au verrouillage (`com.apple.screenIsLocked`) → `stop(.sessionLocked)`. Le déverrouillage **ne relance pas** la session.
- Chaque garde-fou est désactivable dans les réglages.

### 3.4 Notifications

- Via `UNUserNotificationCenter`, uniquement pour `.timerExpired`, `.lowBattery`, `.sessionLocked`.
- Autorisation demandée **au premier besoin**, pas au lancement.
- Désactivables dans les réglages. Si l'autorisation est refusée, l'app fonctionne normalement.

## 4. Écrans et parcours

1. **Premier lancement** : fenêtre courte qui explique le principe, propose le lancement à la connexion, et montre comment ajouter la commande (Centre de contrôle → Modifier les commandes → KeepAwake), avec le contournement connu (clic droit sur le bureau → Modifier les widgets…).
2. **Menu de la barre des menus** (`MenuBarExtra`, style menu) : ligne d'état (« Veille normale », « Éveillé — illimité », « Éveillé — encore 42 min ») ; « Activer » / « Désactiver » ; sous-menu « Activer pendant » ; « Réglages… », « Quitter ». Icône SF Symbols tasse vide / pleine, en mode template.
3. **Réglages** (scène `Settings`, un seul onglet) : lancement à la connexion, garde-fou batterie (on/off + seuil), garde-fou verrouillage (on/off), notifications (on/off), « À propos ».
4. **Commande du Centre de contrôle** : `ControlWidgetToggle` « Rester éveillé ». Activé = session active (quel que soit son mode). Activer depuis la commande = session **illimitée** ; désactiver = `stop(.user)`.

L'app est un agent (`LSUIElement = YES`). Si l'utilisateur relance l'app déjà ouverte, ouvrir les réglages.

## 5. Architecture

### 5.1 Cibles

```text
KeepAwakeCore      Swift pur : session, minuteur, garde-fous, modèles, protocoles (ports)
KeepAwakeSystem    Implémentations macOS (IOKit, IOPowerSources, notifications distribuées, UserNotifications, SMAppService)
KeepAwake (app)    Agent barre des menus, SwiftUI + AppKit minimal, composition des dépendances
KeepAwakeControl   Extension WidgetKit : ControlWidgetToggle + SetValueIntent
```

Sens des dépendances : `app` → `Core` ← `System`. `KeepAwakeCore` n'importe que Foundation (vérifié en CI).

### 5.2 Cœur

- Modèles : `SessionMode`, `SessionState`, `StopReason`, `Settings`, `TimerPreset`.
- Services : `KeepAwakeSession` (actor), `SessionGuard` + `LowBatteryGuard`, `SessionLockGuard`.
- Ports : `SleepPreventer`, `PowerSourceMonitor`, `SessionLockMonitor`, `WakeMonitor`, `Notifier`, `SettingsStore`, `LoginItemManager`, `ControlReloader`, `Clock`.

### 5.3 Système

- `IOKitSleepPreventer` : deux assertions `IOPMAssertionCreateWithName` (`PreventUserIdleDisplaySleep` et `PreventUserIdleSystemSleep`), nom « KeepAwake », raison localisée ; relâchées avec `IOPMAssertionRelease`. Idempotent. Si le processus meurt, le noyau relâche les assertions.
- `IOKitPowerSourceMonitor` : `IOPSNotificationCreateRunLoopSource` + `IOPSCopyPowerSourcesInfo`.
- `DistributedLockMonitor` : `com.apple.screenIsLocked` / `com.apple.screenIsUnlocked` (API non documentée, isolée derrière le port).
- `WorkspaceWakeMonitor` : `NSWorkspace.didWakeNotification`.
- `UserNotificationNotifier`, `UserDefaultsSettingsStore`, `SMAppServiceLoginItemManager`.

### 5.4 App agent

`MenuBarExtra` + `Settings`, `LSUIElement`. `AppModel` (`@Observable`, `@MainActor`). À la fermeture : `stop(.appTerminating)`. L'app n'est pas sandboxée ; l'extension WidgetKit l'est obligatoirement.

### 5.5 Communication app ↔ extension

L'extension ne vit que quelques instants : c'est l'app agent qui détient les assertions. Voir `docs/decisions/` pour le mécanisme retenu à l'issue du ticket de faisabilité.

### 5.6 Ticket de faisabilité

Prototype minimal, signé ad hoc, installé depuis une archive téléchargée, pour vérifier : (1) la commande apparaît et fonctionne en ad hoc ; (2) l'App Group est utilisable sans Developer ID ; (3) où s'exécute `perform()` et si l'extension peut lancer l'agent. Replis : A (Personal Team gratuite), B (pas d'App Group : notifications Darwin + lecture des assertions), C (revenir vers le porteur du projet).

## 6. Persistance

| Clé | Type | Défaut |
| --- | --- | --- |
| `launchAtLogin` | Bool (reflète `SMAppService.status`) | proposé au premier lancement |
| `lowBatteryGuardEnabled` | Bool | true |
| `lowBatteryThreshold` | Int (5…50) | 10 |
| `lockGuardEnabled` | Bool | false |
| `notificationsEnabled` | Bool | true |
| `onboardingDone` | Bool | false |
| `hideMenuBarIconWhenInactive` | Bool | true |

La session n'est pas persistée.

## 7. Stack technique

Swift 6 (concurrence stricte), SwiftUI, WidgetKit, App Intents, IOKit, ServiceManagement, UserNotifications. Projet XcodeGen + package SwiftPM local. Swift Testing. SwiftLint + swift-format, avertissements en erreur. GitHub Actions (macOS 26). Aucune dépendance tierce dans l'app.

## 8. Design

Interface 100 % native, SF Symbols uniquement, libellés courts cohérents avec macOS, VoiceOver sur l'icône et la commande.

## 9. Internationalisation

String Catalogs EN (développement) + FR pour l'app, l'extension et les App Intents. Pluriels gérés par le catalogue, durées formatées par `Duration.formatted`. Raison des assertions localisée. Un contrôle CI vérifie que chaque clé est traduite.

## 10. Fixtures

`TestClock` pilotable, fakes de tous les ports (`FakeSleepPreventer`, `FakePowerSourceMonitor`, `FakeSessionLockMonitor`, `FakeWakeMonitor`, `FakeNotifier`). Menu « Développeur » en debug uniquement.

## 11. Stratégie de tests

| Niveau | Cible | Outils |
| --- | --- | --- |
| Unitaires cœur | Session, minuteur, garde-fous | Swift Testing |
| Intégration système | `IOKitSleepPreventer` (assertions présentes puis relâchées) | Swift Testing + `IOPMCopyAssertionsByProcess` |
| Présentation | `AppModel` | Swift Testing + fakes |
| Architecture | `KeepAwakeCore` n'importe que Foundation | Script CI |
| Localisation | Clés FR/EN complètes | Script CI |
| Packaging | Extension présente, binaire universel, signature valide | Script CI |
| Manuel | Checklist de recette | `docs/testing.md` |

Objectif : couverture du cœur ≥ 90 %.

## 12. Conventions

SOLID, injection par initialiseur, pas de singleton maison. Commenter le pourquoi. DocC en français sur toute API publique. Livrables : `README.md`, `docs/architecture.md`, `docs/decisions/NNNN-titre.md`, `docs/testing.md`, `docs/release.md`.

## 13. Distribution

Workflow GitHub Actions lancé à la main depuis `main` avec la version `vX.Y.Z`, si la CI du commit est verte : changelog → build universel → signature ad hoc (extension puis app) → `KeepAwake-X.Y.Z.zip` (`ditto -c -k --keepParent`) → tag et release GitHub avec SHA-256 → cask du tap Homebrew `babeuloula/homebrew-tap`. Version injectée dans `CFBundleShortVersionString` et `CFBundleVersion`. Détail : `docs/release.md`.

## 14. Cas limites

Commande absente de « Modifier les commandes » (bug Tahoe), commande activée sans agent, app plantée pendant une session, activation simultanée commande + menu, veille manuelle, minuteur dépassé au réveil, changement d'heure, passage secteur → batterie sous le seuil, Mac sans batterie, changement rapide d'utilisateur, notifications refusées, lancement à la connexion retiré, mise à jour pendant que l'app tourne.

## 15. Roadmap

1. Squelette & faisabilité · 2. Cœur de session · 3. Assertions & système · 4. App barre des menus · 5. Commande Centre de contrôle · 6. Garde-fous · 7. Réglages & options · 8. Homebrew & publication.
