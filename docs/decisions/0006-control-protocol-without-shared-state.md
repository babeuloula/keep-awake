# 0006 — Protocole commande ↔ agent sans état partagé

- Statut : acceptée
- Date : 2026-12-04
- Complète : [0002](0002-control-communication-without-app-group.md)
- Complétée par : [0010](0010-control-scoped-to-user.md)

## Contexte

Les tickets de l'Epic 5 (KA-19 à KA-21) supposaient un état partagé dans un App Group (`isActive`, `mode`,
`endsAt`, `agentHeartbeat`). L'ADR 0002 a écarté l'App Group en signature ad hoc. Il faut donc remplir les mêmes
besoins autrement.

## Décision

| Besoin | Mécanisme retenu |
| --- | --- |
| État affiché par la commande | Assertions « KeepAwake » lues dans le système (`IOKitAssertionInspector`) |
| `agentHeartbeat` | Présence du processus de l'agent (`NSRunningApplication`) |
| Demande, agent lancé | Notification Darwin (`ControlRequestSender`) |
| Demande, agent arrêté | Lancement de l'agent par URL `keepawake://activate` (`AgentLauncher`) : la demande arrive avec le lancement, elle ne peut pas être perdue pendant le démarrage |
| Rechargement de la commande | `ControlReloader`, appelé par l'`AppModel` à **chaque** changement d'état |

- `mode` et `endsAt` ne sont pas partagés : la commande est un simple interrupteur (activé = session active, quel
  qu'en soit le mode), conformément au §4 de la spec.
- La décision (envoyer, lancer, ne rien faire) est dans le cœur (`ControlIntentHandler`), testée avec des fakes.

## Conséquences

- App quittée ou plantée : les assertions disparaissent avec le processus, la commande repasse à « off » au
  prochain rechargement, sans heartbeat à faire vieillir.
- Si le lancement échoue, l'intent échoue et la commande reste à « off » : jamais d'état mensonger.
- À vérifier à la main : que l'extension sandboxée peut lister les apps lancées et ouvrir l'URL. En cas d'échec,
  repli : renvoyer un `OpenURLIntent` depuis l'intent.
