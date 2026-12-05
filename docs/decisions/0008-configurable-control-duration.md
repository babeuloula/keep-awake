# 0008 — Durée configurable de la commande du Centre de contrôle

- Statut : acceptée
- Date : 2026-12-05

## Contexte

Le porteur du projet veut choisir la durée (illimitée ou minuteur) depuis la commande, « comme en cliquant sur le
bouton ». Or une commande `ControlWidgetToggle` de macOS ne fait que basculer : elle ne peut pas afficher de menu au
clic, et l'extension ne peut pas ouvrir le menu de la barre des menus.

## Décision

- La commande devient **configurable** (`AppIntentControlConfiguration` + `ControlConfigurationIntent`) : la durée
  se choisit dans « Modifier les commandes » (clic sur la commande), **Illimité** par défaut, puis 15 min, 30 min,
  1 h, 2 h ou 4 h. La durée choisie s'affiche sous la commande.
- On peut ajouter **plusieurs commandes**, chacune avec sa durée.
- `ControlRequest.activate(ControlDuration)` : chaque durée a son propre nom de notification Darwin
  (`…request.activate.1h`, l'illimité garde `…request.activate`) et son URL (`keepawake://activate?duration=1h`),
  toujours sans état partagé (ADR 0002, 0006).

## Conséquences

- Une commande déjà ajoutée avant ce changement peut devoir être retirée puis ajoutée à nouveau pour proposer la
  configuration.
- Activer une commande alors qu'une session tourne ne la remplace pas (la commande l'affichait déjà activée).
