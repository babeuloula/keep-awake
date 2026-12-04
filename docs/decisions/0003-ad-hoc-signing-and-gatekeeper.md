# 0003 — Signature ad hoc et Gatekeeper

- Statut : acceptée
- Date : 2026-12-04

## Contexte

Pas de compte Apple Developer payant : l'app ne peut être ni signée Developer ID ni notarisée.

## Décision

- Signature **ad hoc** (`CODE_SIGN_IDENTITY = -`), l'extension avec ses entitlements (sandbox), puis l'app.
- Pas de `get-task-allow` en Release (`CODE_SIGN_INJECT_BASE_ENTITLEMENTS = NO`).
- Distribution par archive zip sur GitHub Releases. Au premier lancement d'une archive téléchargée, Gatekeeper
  refuse l'app (`spctl` : *rejected*) : l'utilisateur l'autorise une fois dans Réglages Système → Confidentialité
  et sécurité → « Ouvrir quand même », ou retire la quarantaine (`xattr -dr com.apple.quarantine`).
- Compiler soi-même depuis les sources évite la quarantaine.

## Conséquences

- Documenté dans le README. Le futur cask Homebrew pourra retirer la quarantaine en `postflight` (validé au §16
  de la spec).
