# Tests

## Automatisés (CI)

| Niveau | Commande | Job CI |
| --- | --- | --- |
| Lint et formatage | `make lint` | Lint |
| Architecture : `KeepAwakeCore` n'importe que Foundation | `make arch-check` | Lint |
| Tests des scripts de contrôle | `make scripts-test` | Lint |
| Tests unitaires et d'intégration (Swift Testing), couverture du cœur ≥ 90 % | `make coverage` | Tests |
| Traductions FR complètes | `make l10n-check` | Localisation |
| Build Release universel + vérification du paquet | `make build` puis `scripts/verify-app.sh` | Build universel |
| Compilation Debug (menu développeur) | `make build CONFIG=Debug` | Build Debug |

Les tests du cœur utilisent `KeepAwakeTestSupport` : `TestClock` (le temps n'avance qu'avec `advance(by:)`)
et des fakes de tous les ports (`FakeSleepPreventer`, `FakePowerSourceMonitor` avec ses scénarios, etc.).

## Recette manuelle avant release

- [ ] Installer l'archive téléchargée depuis la release (donc avec quarantaine) dans `/Applications`.
- [ ] Premier lancement : « Ouvrir quand même » dans Réglages Système → Confidentialité et sécurité.
- [ ] Premier lancement : la fenêtre de bienvenue s'affiche (principe, étapes d'ajout de la commande,
      contournement, lancement à la connexion proposé) ; elle ne revient plus ensuite et reste accessible depuis
      les réglages (« Afficher la fenêtre de bienvenue… »).
- [ ] Lancement à la connexion désactivé, rouvrir la bienvenue depuis les réglages : la case est décochée et
      « Commencer » ne le réactive pas.
- [ ] Réglage par défaut : pas d'icône dans la barre des menus au repos ; elle apparaît pendant une session
      (commande, menu) avec le temps restant à côté pour une session minutée, et disparaît à l'arrêt. Réglage
      désactivé : l'icône reste visible. Pas d'icône dans le Dock hors fenêtre ouverte.
- [ ] Relancer l'app déjà ouverte (Finder, Spotlight) ouvre la fenêtre de réglages au premier plan.
- [ ] Menu → Réglages… avec plusieurs écrans et bureaux : la fenêtre s'ouvre devant, sur l'écran et le bureau
      actifs ; une icône KeepAwake apparaît dans le Dock (⌘⇥ possible) et disparaît à la fermeture de la fenêtre.
- [ ] Lancer une seconde fois le binaire (`/Applications/KeepAwake.app/Contents/MacOS/KeepAwake`) : une seule
      instance reste, ses réglages s'ouvrent.
- [ ] Menu : « Activer », « Désactiver », « Activer pendant » (15 min → 4 h), temps restant au pluriel correct.
- [ ] Centre de contrôle → Modifier les commandes → KeepAwake : la commande « Rester éveillé » s'ajoute.
- [ ] La commande peut s'épingler dans la barre des menus (Réglages Système → Centre de contrôle).
- [ ] Activer la commande : `pmset -g assertions` liste deux assertions « KeepAwake », le menu affiche
      « Éveillé — illimité ».
- [ ] Modifier les commandes → clic sur la commande : choisir « 1 heure » ; l'activer démarre une session d'une
      heure (temps restant à côté de l'icône). Deux commandes avec des durées différentes cohabitent.
- [ ] App quittée, activer la commande : l'app se lance et la session démarre. Si le lancement échoue, la commande
      reste à « off ».
- [ ] Session minutée lancée depuis le menu : la commande passe à « on » ; à l'échéance, elle repasse à « off ».
- [ ] `kill -9` de l'app pendant une session : la commande repasse à « off » au prochain affichage.
- [ ] Journaux : `log stream --predicate 'subsystem BEGINSWITH "fr.babeuloula.keepawake"'`.
- [ ] Désactiver la commande : les assertions disparaissent.
- [ ] Quitter l'app pendant une session : les assertions disparaissent, la commande repasse à « off ».
- [ ] Garde-fou verrouillage activé, session active : ⌃⌘Q (verrouiller l'écran) coupe la session ; le
      déverrouillage ne la relance pas. Même chose avec le changement rapide d'utilisateur.
- [ ] Deux comptes ouverts en même temps, KeepAwake lancé dans chacun : activer la commande dans l'un ne change ni la
      session ni l'état affiché dans l'autre.
- [ ] Session minutée, puis mise en veille manuelle (menu Pomme → Suspendre) au-delà de l'échéance : au réveil,
      la session est arrêtée.
- [ ] Fin d'un minuteur pendant que la fenêtre de réglages est au premier plan : la notification s'affiche avec un son.
- [ ] Réglages : chaque interrupteur est conservé après relance de l'app ; navigation au clavier (Tab).
- [ ] Lancement à la connexion activé, redémarrage : l'app est lancée. Retrait dans Réglages Système → Général →
      Ouverture : l'interrupteur est désactivé à la réouverture des réglages.
- [ ] Interface en français et en anglais (changer la langue de l'app dans Réglages Système → Général → Langue et région).
