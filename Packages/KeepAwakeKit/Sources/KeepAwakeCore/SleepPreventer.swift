import Foundation

/// Port qui empêche la mise en veille du Mac et de l'écran.
///
/// L'implémentation réelle pose des assertions IOKit ; le cœur ne connaît que ce protocole.
public protocol SleepPreventer: Sendable {
    /// Indique si le blocage de la veille est actuellement actif.
    var isActive: Bool { get }

    /// Active le blocage. Idempotent : un second appel ne crée pas de nouveau blocage.
    func activate() throws

    /// Relâche le blocage. Sans effet s'il n'est pas actif.
    func release()
}
