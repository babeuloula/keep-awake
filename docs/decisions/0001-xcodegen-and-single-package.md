# 0001 — Projet XcodeGen et package SwiftPM unique

- Statut : acceptée
- Date : 2026-12-04

## Contexte

La spec (§7) laisse le choix entre un projet Xcode versionné et XcodeGen, et prévoit deux packages
(`KeepAwakeCore`, `KeepAwakeSystem`).

## Décision

- Le projet Xcode est **généré par XcodeGen** depuis `project.yml` et n'est pas versionné.
- `KeepAwakeCore` et `KeepAwakeSystem` sont **deux cibles d'un seul package** `Packages/KeepAwakeKit`.

## Alternatives

- Projet `.xcodeproj` versionné : diff illisibles et conflits fréquents en revue.
- Deux packages séparés : un `Package.swift` de plus sans bénéfice, l'isolation se fait déjà au niveau du module
  (une cible ne voit que ses dépendances déclarées) et le contrôle d'imports du cœur est fait en CI.

## Conséquences

- Il faut XcodeGen pour compiler (`make bootstrap`), y compris pour les contributeurs.
- `swift test --package-path Packages/KeepAwakeKit` lance tous les tests du cœur et du système en une commande.
