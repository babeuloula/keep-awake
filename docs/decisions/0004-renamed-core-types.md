# 0004 — Noms de types du cœur adaptés pour éviter les collisions

- Statut : acceptée
- Date : 2026-12-04

## Contexte

La spec (§5.2) nomme `Settings` le modèle des réglages et `Clock` le port de l'horloge. `Settings` entre en
collision avec la scène `Settings` de SwiftUI (utilisée par l'app), `Clock` avec le protocole `Clock` de la
bibliothèque standard Swift : il faudrait qualifier chaque usage (`KeepAwakeCore.Settings`, `Swift.Clock`).

## Décision

- `Settings` → **`UserSettings`**.
- `Clock` → **`WallClock`** : il fournit l'heure murale (`Date`) et l'attente jusqu'à une échéance, ce qui le
  distingue aussi sémantiquement des `Clock` de Swift (instants monotones).

## Conséquences

Aucune ambiguïté dans l'app ni dans les tests ; les autres noms de la spec sont conservés.
