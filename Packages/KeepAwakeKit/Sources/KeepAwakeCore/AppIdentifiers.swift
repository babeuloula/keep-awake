import Foundation

/// Identifiants partagés entre l'app agent, l'extension de commande et les adaptateurs système.
///
/// Ils sont regroupés ici pour qu'une seule source de vérité existe : un identifiant
/// différent entre l'app et l'extension casserait silencieusement la communication.
public enum AppIdentifiers {
    /// Identifiant de bundle de l'app agent.
    public static let appBundle = "fr.babeuloula.keepawake"

    /// Identifiant de bundle de l'extension WidgetKit qui fournit la commande.
    public static let controlExtensionBundle = "fr.babeuloula.keepawake.control"

    /// Genre (`kind`) de la commande du Centre de contrôle, utilisé pour la recharger.
    public static let controlKind = "fr.babeuloula.keepawake.control.toggle"

    /// Schéma d'URL de l'app agent, utilisé par la commande pour la lancer avec une demande (ADR 0006).
    public static let urlScheme = "keepawake"

    /// Nom donné aux assertions IOKit, visible avec `pmset -g assertions`.
    public static let assertionName = "KeepAwake"
}
