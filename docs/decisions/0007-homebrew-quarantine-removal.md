# 0007 — Tap Homebrew et retrait de la quarantaine

- Statut : acceptée
- Date : 2026-12-05

## Contexte

L'app est signée ad hoc (ADR 0003) : téléchargée, elle est mise en quarantaine et Gatekeeper refuse de l'ouvrir
tant que l'utilisateur ne l'a pas autorisée dans Réglages Système. La spec (§13.2, §16 point 6) propose de retirer
la quarantaine dans le cask d'un tap personnel ; la réponse a été « why not ».

## Décision

- Tap personnel `babeuloula/homebrew-tap`, cask `keepawake` : `brew install --cask babeuloula/tap/keepawake`.
- Le cask retire l'attribut `com.apple.quarantine` après l'installation (`postflight_steps`, forme déclarative
  imposée par Homebrew 7) : l'app s'ouvre sans passer par « Ouvrir quand même ».
- Le modèle du cask est versionné dans ce dépôt (`packaging/homebrew/keepawake.rb.template`) et vérifié en CI
  (`brew style`, `brew audit --strict`) ; le workflow de release le génère et le pousse sur le tap avec une clé de
  déploiement limitée à ce seul dépôt.

## Conséquences

- C'est un contournement assumé de Gatekeeper : l'utilisateur fait confiance au tap et à la release GitHub, dont
  l'intégrité est garantie par la somme SHA-256 du cask.
- Ce cask n'est pas acceptable dans `homebrew/cask` (dépôt officiel) ; il reste dans le tap personnel.
- `uninstall quit:` ferme l'app avant une mise à jour (`brew upgrade`), qui arrête proprement la session.
