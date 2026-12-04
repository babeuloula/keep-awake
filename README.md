# KeepAwake ☕

**FR** · [EN](#english)

Un interrupteur natif dans le **Centre de contrôle** de macOS pour empêcher la mise en veille et l'extinction de
l'écran le temps d'une tâche longue, comme `caffeinate -di`. Sans droits administrateur, sans réseau.

> 🚧 Version de développement : les fonctionnalités arrivent progressivement (voir [CHANGELOG](CHANGELOG.md)).

## Prérequis

macOS 26 Tahoe ou plus récent, Mac Apple Silicon ou Intel.

## Installer depuis une release

1. Télécharger `KeepAwake-X.Y.Z.zip` depuis les [releases](https://github.com/babeuloula/keep-awake/releases),
   le décompresser et glisser **KeepAwake.app** dans `/Applications`.
2. L'app est signée *ad hoc* (pas de notarisation Apple, faute de compte développeur payant). Au premier
   lancement, macOS la bloque : ouvrir **Réglages Système → Confidentialité et sécurité** et cliquer sur
   **Ouvrir quand même**. Ou, en terminal :

   ```sh
   xattr -dr com.apple.quarantine /Applications/KeepAwake.app
   ```

3. Vérifier l'intégrité si besoin : `shasum -a 256 KeepAwake-X.Y.Z.zip` doit afficher la somme publiée.

## Compiler soi-même

Prérequis : Xcode 26 ou plus récent, [Homebrew](https://brew.sh).

```sh
git clone https://github.com/babeuloula/keep-awake.git
cd keep-awake
make bootstrap        # installe XcodeGen et SwiftLint
make build            # génère le projet Xcode et compile en Release (universel)
open build/DerivedData/Build/Products/Release/KeepAwake.app
```

Pour l'installer : copier `build/DerivedData/Build/Products/Release/KeepAwake.app` dans `/Applications`.
`make release-zip VERSION=0.1.0` produit la même archive que les releases. Pour développer dans Xcode :
`make project && open KeepAwake.xcodeproj`.

Autres commandes : `make test`, `make lint`, `make format`, `make l10n-check`, `make arch-check`.

## Ajouter la commande au Centre de contrôle

1. Lancer KeepAwake (une tasse apparaît dans la barre des menus, pas d'icône dans le Dock).
2. Ouvrir le **Centre de contrôle → Modifier les commandes**, chercher **KeepAwake** et ajouter « Rester éveillé ».
   On peut aussi l'épingler dans la barre des menus.
3. Si la commande n'apparaît pas (bug connu de macOS Tahoe) : clic droit sur le bureau → **Modifier les widgets…**,
   puis réessayer.

Vérifier que le blocage est actif : `pmset -g assertions | grep KeepAwake`.

## Désinstaller

Quitter KeepAwake depuis son menu, puis supprimer `/Applications/KeepAwake.app`.

## Contribuer

Spécification : [SPEC.md](SPEC.md) · Architecture : [docs/architecture.md](docs/architecture.md) ·
Décisions : [docs/decisions](docs/decisions) · Tests : [docs/testing.md](docs/testing.md) ·
Publication : [docs/release.md](docs/release.md).

---

## English

A native **Control Center** toggle for macOS that keeps your Mac and display awake during long tasks, like
`caffeinate -di`. No administrator rights, no network access.

> 🚧 Development version: features are landing progressively (see [CHANGELOG](CHANGELOG.md)).

**Requirements:** macOS 26 Tahoe or later, Apple Silicon or Intel.

### Install from a release

1. Download `KeepAwake-X.Y.Z.zip` from the [releases](https://github.com/babeuloula/keep-awake/releases), unzip it
   and drag **KeepAwake.app** to `/Applications`.
2. The app is *ad hoc* signed (not notarized). On first launch, allow it in **System Settings → Privacy & Security →
   Open Anyway**, or run `xattr -dr com.apple.quarantine /Applications/KeepAwake.app`.
3. Optionally check the archive with `shasum -a 256 KeepAwake-X.Y.Z.zip` against the published checksum.

### Build from source

Requires Xcode 26 or later and [Homebrew](https://brew.sh).

```sh
git clone https://github.com/babeuloula/keep-awake.git
cd keep-awake
make bootstrap        # installs XcodeGen and SwiftLint
make build            # generates the Xcode project and builds a universal Release
open build/DerivedData/Build/Products/Release/KeepAwake.app
```

`make release-zip VERSION=0.1.0` builds the same archive as the releases.

### Add the control

Launch KeepAwake, then open **Control Center → Edit Controls**, search for **KeepAwake** and add “Stay Awake”.
If it does not show up (known macOS Tahoe issue), right-click the desktop → **Edit Widgets…**, then try again.

### Uninstall

Quit KeepAwake from its menu and delete `/Applications/KeepAwake.app`.
