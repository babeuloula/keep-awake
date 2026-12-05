# KeepAwake ☕

**Français** · [English](#english)

Un interrupteur natif dans le **Centre de contrôle** de macOS pour empêcher la mise en veille du Mac et
l'extinction de l'écran le temps d'une tâche longue (compilation, téléchargement, script dans le terminal…),
comme `caffeinate -di`. Sans droits administrateur, sans réseau.

> 🚧 Version de développement : pas encore publiée sur Homebrew. Installez-la depuis une
> [release](https://github.com/babeuloula/keep-awake/releases) ou compilez-la vous-même.

<p align="center">
  <img src="docs/images/welcome-fr.png" alt="Fenêtre de bienvenue" width="420">
  <img src="docs/images/settings-fr.png" alt="Réglages" width="380">
</p>

## Fonctionnalités

- **Commande « Rester éveillé »** dans le Centre de contrôle, épinglable dans la barre des menus. Activée, le Mac
  et l'écran restent éveillés ; désactivée, la veille normale reprend.
- **Icône dans la barre des menus** (tasse vide / pleine) avec l'état (« Veille normale », « Éveillé — illimité »,
  « Éveillé — encore 42 minutes ») et un menu : Activer, Désactiver, **Activer pendant** 15 min, 30 min, 1 h, 2 h
  ou 4 h.
- **Garde-fous** : arrêt automatique quand la batterie passe sous un seuil (10 % par défaut, réglable de 5 à 50 %)
  et, si vous l'activez, au verrouillage de la session.
- **Notification** quand une session s'arrête d'elle-même (fin du minuteur, garde-fou).
- **Lancement à l'ouverture de session**, fenêtre de bienvenue, interface en français et en anglais.

### Ce que l'app ne fait pas

- **Aucun droit administrateur** : pas de `sudo`, pas de `pmset`, uniquement les assertions publiques d'IOKit.
  Vous pouvez le vérifier avec `pmset -g assertions | grep KeepAwake`.
- **Aucun réseau** : ni statistiques, ni rapport de plantage, ni vérification de mise à jour.
- **Pas de Mac capot fermé** : cela demanderait des droits administrateur. Une mise en veille manuelle (menu Pomme,
  capot fermé) reste possible pendant une session.
- Si l'app quitte ou plante, le blocage disparaît avec elle : le Mac ne peut pas rester éveillé par erreur.

## Prérequis

macOS 26 Tahoe ou plus récent, Mac Apple Silicon ou Intel.

## Installer depuis une release

1. Téléchargez `KeepAwake-X.Y.Z.zip` depuis les [releases](https://github.com/babeuloula/keep-awake/releases),
   décompressez-le et glissez **KeepAwake.app** dans **Applications**.
2. Vérifiez l'archive si vous le souhaitez : `shasum -a 256 KeepAwake-X.Y.Z.zip` doit afficher la somme publiée
   avec la release.

## Premier lancement (Gatekeeper)

KeepAwake est signée *ad hoc* : elle n'est pas notarisée par Apple, faute de compte développeur payant. Au premier
lancement, macOS refuse de l'ouvrir. Pour l'autoriser, une seule fois :

1. Ouvrez KeepAwake (double-clic), puis fermez l'alerte.
2. Ouvrez **Réglages Système → Confidentialité et sécurité**, descendez jusqu'à la section Sécurité et cliquez sur
   **Ouvrir quand même**, puis confirmez.

Ou, dans le terminal :

```sh
xattr -dr com.apple.quarantine /Applications/KeepAwake.app
```

Une **fenêtre de bienvenue** s'affiche alors : elle propose le lancement à l'ouverture de session et rappelle
comment ajouter la commande. Une tasse apparaît dans la barre des menus ; l'app n'a pas d'icône dans le Dock.
Relancer l'app ouvre ses réglages.

## Ajouter la commande au Centre de contrôle

1. Ouvrez le **Centre de contrôle** et choisissez **Modifier les commandes**.
2. Cherchez **KeepAwake** et ajoutez **Rester éveillé**.
3. Pour l'avoir toujours sous la main, épinglez-la dans la barre des menus (Réglages Système → Centre de contrôle).

**La commande n'apparaît pas ?** C'est un bug connu de macOS Tahoe : faites un clic droit sur le bureau, choisissez
**Modifier les widgets…**, fermez la galerie, puis réessayez.

Activer la commande lance une session **illimitée** (et lance l'app si elle était fermée). Les minuteurs sont dans
le menu de la barre des menus.

## Réglages

Menu de la barre des menus → **Réglages…** :

| Réglage | Par défaut |
| --- | --- |
| Lancer à l'ouverture de session | proposé à la fenêtre de bienvenue |
| Arrêter quand la batterie est faible (sur batterie uniquement) | activé, seuil 10 % |
| Arrêter au verrouillage de la session | désactivé |
| Notifier quand une session s'arrête d'elle-même | activé |

Le garde-fou batterie est indisponible sur un Mac sans batterie (iMac, Mac mini…). L'autorisation d'envoyer des
notifications n'est demandée qu'au premier besoin ; si vous la refusez, l'app fonctionne normalement.

## Compiler soi-même

Prérequis : Xcode 26 ou plus récent et [Homebrew](https://brew.sh).

```sh
git clone https://github.com/babeuloula/keep-awake.git
cd keep-awake
make bootstrap        # installe XcodeGen et SwiftLint
make build            # génère le projet Xcode et compile en Release (universel)
cp -R build/DerivedData/Build/Products/Release/KeepAwake.app /Applications/
open /Applications/KeepAwake.app
```

Une app compilée sur votre Mac n'est pas mise en quarantaine : pas d'étape Gatekeeper.
`make release-zip VERSION=0.1.0` produit la même archive que les releases. Pour développer dans Xcode :
`make project && open KeepAwake.xcodeproj` (le schéma Debug ajoute un menu « Développeur » pour tester les
minuteurs et les garde-fous sans attendre).

Autres commandes : `make test`, `make coverage`, `make lint`, `make format`, `make l10n-check`, `make arch-check`.

## Désinstaller

1. Quittez KeepAwake depuis son menu.
2. Retirez la commande du Centre de contrôle (Modifier les commandes).
3. Supprimez `/Applications/KeepAwake.app`, puis ses réglages :

   ```sh
   defaults delete fr.babeuloula.keepawake
   ```

Si vous aviez activé le lancement à l'ouverture de session, il disparaît avec l'app.

## Dépannage

- **Le Mac s'est quand même mis en veille** : vérifiez que la session était active (`pmset -g assertions | grep
  KeepAwake`) et qu'aucun garde-fou ne l'a coupée (une notification l'indique).
- **Journaux** : `log stream --predicate 'subsystem BEGINSWITH "fr.babeuloula.keepawake"'`.

## Contribuer

Spécification : [SPEC.md](SPEC.md) · Architecture : [docs/architecture.md](docs/architecture.md) ·
Décisions : [docs/decisions](docs/decisions) · Tests : [docs/testing.md](docs/testing.md) ·
Publication : [docs/release.md](docs/release.md) · Historique : [CHANGELOG.md](CHANGELOG.md).

---

## English

A native **Control Center** toggle for macOS that keeps your Mac and display awake during long tasks (builds,
downloads, terminal scripts…), like `caffeinate -di`. No administrator rights, no network access.

> 🚧 Development version: not on Homebrew yet. Install it from a
> [release](https://github.com/babeuloula/keep-awake/releases) or build it yourself.

<p align="center">
  <img src="docs/images/welcome-en.png" alt="Welcome window" width="420">
  <img src="docs/images/settings-en.png" alt="Settings" width="380">
</p>

### Features

- **“Stay Awake” control** in Control Center, which you can pin to the menu bar. On: your Mac and display stay
  awake. Off: normal sleep resumes.
- **Menu bar icon** (empty / full cup) showing the state (“Normal sleep”, “Awake — indefinitely”, “Awake — 42
  minutes left”) with a menu: Turn On, Turn Off, **Turn On For** 15 min, 30 min, 1 h, 2 h or 4 h.
- **Safeguards**: stops automatically when the battery drops below a threshold (10 % by default, 5 to 50 %) and,
  if you enable it, when the session is locked.
- **Notification** when a session stops on its own (timer ended, safeguard).
- **Launch at login**, welcome window, English and French interface.

#### What it does not do

- **No administrator rights**: no `sudo`, no `pmset`, only public IOKit assertions. Check with
  `pmset -g assertions | grep KeepAwake`.
- **No network access**: no analytics, no crash reporting, no update check.
- **No closed-lid mode**: it would require administrator rights. Manual sleep (Apple menu, closing the lid) still
  works during a session.
- If the app quits or crashes, the sleep block goes away with it: your Mac cannot stay awake by mistake.

### Requirements

macOS 26 Tahoe or later, Apple Silicon or Intel.

### Install from a release

1. Download `KeepAwake-X.Y.Z.zip` from the [releases](https://github.com/babeuloula/keep-awake/releases), unzip it
   and drag **KeepAwake.app** to **Applications**.
2. Optionally check the archive: `shasum -a 256 KeepAwake-X.Y.Z.zip` must match the checksum published with the
   release.

### First launch (Gatekeeper)

KeepAwake is *ad hoc* signed: it is not notarized by Apple (no paid developer account). On first launch, macOS
refuses to open it. To allow it, once:

1. Open KeepAwake (double-click), then dismiss the alert.
2. Open **System Settings → Privacy & Security**, scroll to the Security section, click **Open Anyway** and confirm.

Or, in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/KeepAwake.app
```

A **welcome window** then offers to launch the app at login and explains how to add the control. A cup appears in
the menu bar; the app has no Dock icon. Opening the app again shows its settings.

### Add the control to Control Center

1. Open **Control Center** and choose **Edit Controls**.
2. Search for **KeepAwake** and add **Stay Awake**.
3. To keep it at hand, pin it to the menu bar (System Settings → Control Center).

**Control not listed?** This is a known macOS Tahoe issue: right-click the desktop, choose **Edit Widgets…**, close
the gallery, then try again.

Turning the control on starts an **indefinite** session (and launches the app if it was not running). Timers are in
the menu bar menu.

### Settings

Menu bar menu → **Settings…**:

| Setting | Default |
| --- | --- |
| Launch at login | offered in the welcome window |
| Stop when the battery is low (on battery only) | on, 10 % threshold |
| Stop when the session is locked | off |
| Notify when a session stops on its own | on |

The battery safeguard is unavailable on Macs without a battery (iMac, Mac mini…). Notification permission is only
requested when first needed; if you decline, the app works normally.

### Build from source

Requires Xcode 26 or later and [Homebrew](https://brew.sh).

```sh
git clone https://github.com/babeuloula/keep-awake.git
cd keep-awake
make bootstrap        # installs XcodeGen and SwiftLint
make build            # generates the Xcode project and builds a universal Release
cp -R build/DerivedData/Build/Products/Release/KeepAwake.app /Applications/
open /Applications/KeepAwake.app
```

An app built on your own Mac is not quarantined: no Gatekeeper step. `make release-zip VERSION=0.1.0` builds the
same archive as the releases. To work in Xcode: `make project && open KeepAwake.xcodeproj` (the Debug scheme adds a
“Developer” menu to test timers and safeguards without waiting).

### Uninstall

1. Quit KeepAwake from its menu.
2. Remove the control from Control Center (Edit Controls).
3. Delete `/Applications/KeepAwake.app`, then its settings:

   ```sh
   defaults delete fr.babeuloula.keepawake
   ```

Launch at login, if enabled, goes away with the app.

### Troubleshooting

- **My Mac went to sleep anyway**: check that the session was active (`pmset -g assertions | grep KeepAwake`) and
  that no safeguard stopped it (a notification tells you).
- **Logs**: `log stream --predicate 'subsystem BEGINSWITH "fr.babeuloula.keepawake"'`.
