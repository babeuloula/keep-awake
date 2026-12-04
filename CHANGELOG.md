# Changelog

Toutes les évolutions notables de KeepAwake. Format inspiré de [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/),
versions [SemVer](https://semver.org/lang/fr/).

## [Non publié]

### Ajouté

- Structure du projet (XcodeGen, app agent, extension WidgetKit, package `KeepAwakeKit`), lint et CI.
- Catalogues de chaînes FR/EN et contrôle des traductions en CI.
- Contrôle d'architecture : `KeepAwakeCore` n'importe que Foundation.
- Prototype de faisabilité : commande du Centre de contrôle et menu qui bloquent la veille via des assertions IOKit.
- Workflow de release : archive universelle signée ad hoc publiée sur GitHub Releases.
