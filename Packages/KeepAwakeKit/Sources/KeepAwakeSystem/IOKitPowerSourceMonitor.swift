import Foundation
import IOKit.ps
import KeepAwakeCore
import Synchronization

/// Observe l'alimentation via `IOPSNotificationCreateRunLoopSource` et `IOPSCopyPowerSourcesInfo`.
///
/// Le rappel IOKit arrive sur la boucle principale à chaque changement de source ou de niveau ; le moniteur
/// ne publie que les changements effectifs de ``PowerSourceState``.
public final class IOKitPowerSourceMonitor: PowerSourceMonitor {
    private let broadcaster = StreamBroadcaster<PowerSourceState>()
    private let lastState: Mutex<PowerSourceState>
    /// Écrit une seule fois dans `init`, lu dans `deinit` : aucun accès concurrent possible.
    nonisolated(unsafe) private var runLoopSource: CFRunLoopSource?

    /// Crée le moniteur et l'abonne aux changements d'alimentation sur la boucle principale.
    public init() {
        lastState = Mutex(Self.readState())
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard
            let source = IOPSNotificationCreateRunLoopSource(
                { context in
                    guard let context else { return }
                    Unmanaged<IOKitPowerSourceMonitor>.fromOpaque(context).takeUnretainedValue().powerSourcesChanged()
                },
                context
            )?.takeRetainedValue()
        else {
            return
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        runLoopSource = source
    }

    deinit {
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .defaultMode)
        }
    }

    /// État actuel de l'alimentation.
    public func currentState() -> PowerSourceState {
        lastState.withLock { $0 }
    }

    /// Flux des changements d'état.
    public func stateUpdates() -> AsyncStream<PowerSourceState> {
        broadcaster.stream()
    }

    private func powerSourcesChanged() {
        let state = Self.readState()
        let changed = lastState.withLock { last in
            defer { last = state }
            return last != state
        }
        if changed {
            broadcaster.send(state)
        }
    }

    private static func readState() -> PowerSourceState {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
            let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]
        else {
            return .noBattery
        }
        let descriptions = sources.compactMap {
            IOPSGetPowerSourceDescription(snapshot, $0)?.takeUnretainedValue() as? [String: Any]
        }
        return PowerSourceParser.state(from: descriptions)
    }
}
