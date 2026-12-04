# Tests

## Automatisés (CI)

| Niveau | Commande | Job CI |
| --- | --- | --- |
| Lint et formatage | `make lint` | Lint |
| Architecture : `KeepAwakeCore` n'importe que Foundation | `make arch-check` | Lint |
| Tests unitaires et d'intégration (Swift Testing) | `make test` | Tests |
| Traductions FR complètes | `make l10n-check` | Localisation |
| Build Release universel + vérification du paquet | `make build` puis `scripts/verify-app.sh` | Build universel |

## Recette manuelle avant release

- [ ] Installer l'archive téléchargée depuis la release (donc avec quarantaine) dans `/Applications`.
- [ ] Premier lancement : « Ouvrir quand même » dans Réglages Système → Confidentialité et sécurité.
- [ ] L'icône apparaît dans la barre des menus, pas d'icône dans le Dock.
- [ ] Centre de contrôle → Modifier les commandes → KeepAwake : la commande « Rester éveillé » s'ajoute.
- [ ] Activer la commande : `pmset -g assertions` liste deux assertions « KeepAwake ».
- [ ] Désactiver la commande : les assertions disparaissent.
- [ ] Quitter l'app pendant une session : les assertions disparaissent, la commande repasse à « off ».
- [ ] Interface en français et en anglais (changer la langue de l'app dans Réglages Système → Général → Langue et région).
