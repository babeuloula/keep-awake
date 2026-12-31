# KeepAwake ☕

🇬🇧 [English version](README.md)

Un interrupteur natif dans le **Centre de contrôle** de macOS pour empêcher la mise en veille du Mac et
l'extinction de l'écran le temps d'une tâche longue (compilation, téléchargement, script dans le terminal…),
comme `caffeinate -di`. Sans droits administrateur, sans réseau.

<p align="center">
  <img src="docs/images/control-center.png" alt="Centre de contrôle avec la commande « Rester éveillé » (icône tasse)" width="296">
</p>

<p align="center">
  <img src="docs/images/welcome-fr.png" alt="Fenêtre de bienvenue" width="420">
  <img src="docs/images/settings-fr.png" alt="Réglages" width="380">
</p>

## Fonctionnalités

- **Commande « Rester éveillé »** dans le Centre de contrôle, épinglable dans la barre des menus. Activée, le Mac
  et l'écran restent éveillés ; désactivée, la veille normale reprend.
- **Icône dans la barre des menus** (affichée quand KeepAwake est activé, avec le temps restant à côté pendant une
  session minutée ; elle peut rester toujours visible dans les réglages) avec l'état (« Veille normale », « Éveillé — illimité »,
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

## Installer avec Homebrew

```sh
brew install --cask babeuloula/tap/keepawake
```

Le cask retire l'attribut de quarantaine : pas d'étape Gatekeeper. Mise à jour avec `brew upgrade --cask keepawake`
(l'app est quittée proprement puis relancée).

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
comment ajouter la commande. L'app n'a pas d'icône dans le Dock, et sa tasse n'apparaît dans la barre des menus que
lorsque KeepAwake est activé (vous pouvez la garder visible dans les réglages). Rouvrir l'app (Finder, Spotlight)
affiche ses réglages.

## Ajouter la commande au Centre de contrôle

1. Ouvrez le **Centre de contrôle** et choisissez **Modifier les commandes**.
2. Cherchez **KeepAwake** et ajoutez **Rester éveillé**.
3. Pour l'avoir toujours sous la main, épinglez-la dans la barre des menus (Réglages Système → Centre de contrôle).

**La commande n'apparaît pas ?** C'est un bug connu de macOS Tahoe : faites un clic droit sur le bureau, choisissez
**Modifier les widgets…**, fermez la galerie, puis réessayez.

Activer la commande lance une session (et lance l'app si elle était fermée). Sa durée est **illimitée** par défaut :
macOS la demande à l'ajout de la commande, et vous pouvez la changer ensuite en cliquant sur la commande dans
**Modifier les commandes** (15 min, 30 min, 1 h, 2 h ou 4 h). Vous pouvez
ajouter plusieurs commandes, une par durée.

## Réglages

Menu de la barre des menus → **Réglages…** :

| Réglage | Par défaut |
| --- | --- |
| Masquer l'icône de la barre des menus quand KeepAwake est désactivé | activé |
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
make install          # la copie dans /Applications et l'ouvre
```

Une app compilée sur votre Mac n'est pas mise en quarantaine : pas d'étape Gatekeeper.
`make release-zip VERSION=0.1.0` produit la même archive que les releases. Pour développer dans Xcode :
`make project && open KeepAwake.xcodeproj` (le schéma Debug ajoute un menu « Développeur » pour tester les
minuteurs et les garde-fous sans attendre).

Autres commandes : `make test`, `make coverage`, `make lint`, `make format`, `make l10n-check`, `make arch-check`.

## Désinstaller

Avec Homebrew, retirez la commande du Centre de contrôle, puis :

```sh
brew uninstall --zap --cask keepawake
```

À la main :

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

## Soutenir

Si KeepAwake vous est utile, vous pouvez [faire un don sur PayPal](https://www.paypal.com/paypalme/jeremyreynaud).

## Contribuer

Spécification : [SPEC.md](SPEC.md) · Architecture : [docs/architecture.md](docs/architecture.md) ·
Décisions : [docs/decisions](docs/decisions) · Tests : [docs/testing.md](docs/testing.md) ·
Publication : [docs/release.md](docs/release.md) · Historique : [CHANGELOG.md](CHANGELOG.md).

## Licence

Copyright © 2026 Babeuloula. KeepAwake est un logiciel libre sous [licence publique générale GNU v3.0](LICENSE) : vous
pouvez l'utiliser, le modifier et le partager, à condition que toute version distribuée soit accompagnée de son code
source, sous la même licence.
