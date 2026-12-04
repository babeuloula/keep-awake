# Tests

## Automatisés (CI)

| Niveau | Commande | Job CI |
| --- | --- | --- |
| Lint et formatage | `make lint` | Lint |
| Architecture : `KeepAwakeCore` n'importe que Foundation | `make arch-check` | Lint |
| Tests unitaires et d'intégration (Swift Testing), couverture du cœur ≥ 90 % | `make coverage` | Tests |
| Traductions FR complètes | `make l10n-check` | Localisation |
| Build Release universel + vérification du paquet | `make build` puis `scripts/verify-app.sh` | Build universel |

Les tests du cœur utilisent `KeepAwakeTestSupport` : `TestClock` (le temps n'avance qu'avec `advance(by:)`)
et des fakes de tous les ports (`FakeSleepPreventer`, `FakePowerSourceMonitor` avec ses scénarios, etc.).

## Recette manuelle avant release

- [ ] Installer l'archive téléchargée depuis la release (donc avec quarantaine) dans `/Applications`.
- [ ] Premier lancement : « Ouvrir quand même » dans Réglages Système → Confidentialité et sécurité.
- [ ] L'icône apparaît dans la barre des menus, pas d'icône dans le Dock.
- [ ] Relancer l'app déjà ouverte (Finder, Spotlight) ouvre la fenêtre de réglages au premier plan.
- [ ] Lancer une seconde fois le binaire (`/Applications/KeepAwake.app/Contents/MacOS/KeepAwake`) : une seule
      instance reste, ses réglages s'ouvrent.
- [ ] Menu : « Activer », « Désactiver », « Activer pendant » (15 min → 4 h), temps restant au pluriel correct.
- [ ] Centre de contrôle → Modifier les commandes → KeepAwake : la commande « Rester éveillé » s'ajoute.
- [ ] Activer la commande : `pmset -g assertions` liste deux assertions « KeepAwake ».
- [ ] Désactiver la commande : les assertions disparaissent.
- [ ] Quitter l'app pendant une session : les assertions disparaissent, la commande repasse à « off ».
- [ ] Garde-fou verrouillage activé, session active : ⌃⌘Q (verrouiller l'écran) coupe la session ; le
      déverrouillage ne la relance pas. Même chose avec le changement rapide d'utilisateur.
- [ ] Session minutée, puis mise en veille manuelle (menu Pomme → Suspendre) au-delà de l'échéance : au réveil,
      la session est arrêtée.
- [ ] Interface en français et en anglais (changer la langue de l'app dans Réglages Système → Général → Langue et région).
