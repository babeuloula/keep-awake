import SwiftUI
import WidgetKit

/// Point d'entrée de l'extension WidgetKit : elle ne fournit qu'une commande du Centre de contrôle.
@main
struct KeepAwakeControlBundle: WidgetBundle {
    var body: some Widget {
        KeepAwakeControl()
    }
}
