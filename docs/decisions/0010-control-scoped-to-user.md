# 0010 — Commande limitée à l'utilisateur courant

- Statut : acceptée ; à confirmer avec deux comptes ouverts (recette `docs/testing.md`)
- Date : 2026-12-31
- Complète : [0002](0002-control-communication-without-app-group.md),
  [0006](0006-control-protocol-without-shared-state.md)

## Contexte

Les notifications Darwin et la liste des assertions sont communes à tout le Mac (`notify.h`,
`IOPMCopyAssertionsByProcess`). Avec deux comptes ouverts (changement rapide d'utilisateur), la commande de l'un
pouvait piloter l'agent de l'autre, et afficher « activé » à cause de lui sans pouvoir l'éteindre.

## Décision

- **Demandes** : le nom de la notification contient l'identifiant de l'utilisateur
  (`fr.babeuloula.keepawake.request.501.activate`).
- **État** : seules comptent les assertions des processus de l'agent de l'utilisateur courant
  (`WorkspaceAgentLauncher.agentProcessIdentifiers()`). Un processus appartenant à un autre utilisateur est écarté ; si
  son propriétaire est illisible, il est conservé, pour que la commande continue de fonctionner.

## Alternatives

- **Espace de noms protégé `user.uid.<uid>.`** de `notify(3)` : empêcherait aussi un autre utilisateur d'envoyer
  volontairement une demande, mais son accès depuis le sandbox de l'extension n'est pas vérifié. Enjeu faible : au pire,
  le Mac reste éveillé.
- **Identifiant dans le nom des assertions** : changerait le nom « KeepAwake » documenté pour `pmset -g assertions`.

## Conséquences

- Une app qui nommerait ses assertions « KeepAwake » n'active plus la commande : le risque accepté dans l'ADR 0002
  disparaît.
- Les tests envoient leurs demandes à un utilisateur fictif : ils ne pilotent plus l'app installée sur le Mac.
