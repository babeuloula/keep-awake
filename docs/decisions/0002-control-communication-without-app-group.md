# 0002 — Communication app ↔ extension sans App Group

- Statut : acceptée (prototype KA-1), en service depuis la v0.1.0
- Complétée par : [0006](0006-control-protocol-without-shared-state.md), [0010](0010-control-scoped-to-user.md)
- Date : 2026-12-04

## Contexte

L'extension WidgetKit ne vit que quelques instants et ne peut pas détenir les assertions : c'est l'app agent
qui le fait (spec §5.5). Le plan de base prévoyait un `UserDefaults` d'App Group. Or l'app est signée **ad hoc**
(pas de compte Apple Developer payant) : sans Team ID ni profil de provisionnement, l'accès au conteneur
d'App Group depuis une extension sandboxée n'est pas garanti sur macOS 15+ (spec §5.6, point 2).

## Décision

On applique directement le **plan B** de la spec, qui ne dépend d'aucun entitlement soumis à signature :

1. **Demandes** : `SetKeepAwakeIntent.perform()` s'exécute dans l'extension et publie une notification Darwin
   sans données (`notify_post`), une par demande : `fr.babeuloula.keepawake.request.activate` et
   `….request.deactivate` (`ControlRequest` dans le cœur).
2. **Application** : l'app agent écoute ces notifications (`notify_register_dispatch`), applique la demande puis
   appelle `ControlCenter.shared.reloadControls(ofKind:)`.
3. **État** : le `ControlValueProvider` lit les assertions du système (`IOPMCopyAssertionsByProcess`) et considère
   la commande active si une assertion nommée « KeepAwake » existe.

## Vérifié

- Build Release universel signé ad hoc, zippé, extrait avec quarantaine puis installé dans `/Applications` :
  l'extension est enregistrée (`pluginkit -m -i fr.babeuloula.keepawake.control`).
- `notifyutil -p fr.babeuloula.keepawake.request.activate` → `pmset -g assertions` montre les deux assertions
  « KeepAwake » de l'app ; `…deactivate` les retire.
- Tests d'intégration : pose / relâche des assertions, idempotence, lecture par l'inspecteur, notifications Darwin.

## À vérifier à la main avant chaque release (checklist `docs/testing.md`)

- La commande apparaît dans « Modifier les commandes » et bascule l'état (signature ad hoc).
- Le sandbox de l'extension autorise `notify_post` et `IOPMCopyAssertionsByProcess`. Les journaux
  (`log stream --predicate 'subsystem BEGINSWITH "fr.babeuloula.keepawake"'`) indiquent dans quel processus
  `perform()` s'exécute et la valeur lue.

## Alternatives

- **App Group** (plan de base) : dépend de la signature ; repli A (Personal Team gratuite) si le plan B échoue.
- **État via `notify_set_state`** : un entier partagé par notification Darwin. Écarté pour l'instant : si l'app
  plante, l'état resterait « actif », alors que les assertions disparaissent avec le processus.

## Conséquences

- Aucun état partagé à maintenir ni à nettoyer (`zap` du cask plus simple).
- Si l'agent ne tourne pas, la demande est perdue : l'intent devra lancer l'app (ticket KA-20).
- Une autre app qui nommerait ses assertions « KeepAwake » ferait apparaître la commande active : risque accepté.
