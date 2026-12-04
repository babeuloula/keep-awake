# 0005 — Détection du verrouillage par notification distribuée non documentée

- Statut : acceptée
- Date : 2026-12-04

## Contexte

Le garde-fou verrouillage (spec §3.3) doit savoir quand la session est verrouillée. macOS n'offre pas d'API
publique dédiée accessible à une app non sandboxée sans droits particuliers.

## Décision

- Écouter la notification distribuée **`com.apple.screenIsLocked`** (non documentée, mais stable depuis de
  nombreuses versions et utilisée par de nombreuses apps).
- Traiter le **changement rapide d'utilisateur** (`NSWorkspace.sessionDidResignActiveNotification`, API publique)
  comme un verrouillage, comme le demande la spec §14.
- Tout est isolé dans `DistributedLockMonitor`, derrière le port `SessionLockMonitor` : si la notification
  disparaît, seul cet adaptateur change.
- Le déverrouillage n'est pas écouté : il ne relance jamais la session (spec §3.3).

## Alternatives

- `CGSessionCopyCurrentDictionary` + scrutation périodique de `CGSSessionScreenIsLocked` : clé tout aussi
  non documentée, et la scrutation coûte de l'énergie.

## Conséquences

- Testé automatiquement avec un nom de notification injecté (jamais de faux verrouillage visible par les autres
  apps) ; vérifié à la main (⌃⌘Q) selon `docs/testing.md`.
