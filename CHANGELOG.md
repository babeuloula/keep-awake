# Changelog

Toutes les évolutions notables de KeepAwake. Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/),
versions [SemVer](https://semver.org/lang/fr/).

## [Non publié]

### Ajouté

- Commande « Rester éveillé » dans le Centre de contrôle (session illimitée, lance l'app si elle est fermée,
  reflète l'état réel même après un plantage).
- App dans la barre des menus : état, Activer / Désactiver, minuteurs de 15 min à 4 h, temps restant.
- Blocage de la veille système et de l'écran par assertions IOKit, raison localisée, sans droits administrateur.
- Garde-fous : batterie faible (seuil réglable) et verrouillage de session (désactivé par défaut).
- Notifications quand une session s'arrête d'elle-même, autorisation demandée au premier besoin.
- Arrêt d'un minuteur dépassé au réveil du Mac.
- Fenêtre de réglages, lancement à l'ouverture de session, fenêtre de bienvenue au premier lancement.
- Une seule instance ; relancer l'app ouvre ses réglages.
- Menu « Développeur » dans les builds debug uniquement.
- Interface en français et en anglais.
- Projet XcodeGen, package `KeepAwakeKit`, CI (lint, architecture, tests, couverture ≥ 90 %, traductions, build
  universel) et workflow de release (archive universelle signée ad hoc sur GitHub Releases).
- README FR/EN avec captures.
