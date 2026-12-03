import Foundation
import Network

protocol NetworkMonitoring: AnyObject {
    var onBecameAvailable: (() -> Void)? { get set }

    func start()
    func stop()
}

final class NetworkMonitor: NetworkMonitoring {
    var onBecameAvailable: (() -> Void)?

    private let queue: DispatchQueue
    private var monitor: NWPathMonitor?
    private var wasSatisfied = true

    init(queue: DispatchQueue) {
        self.queue = queue
    }

    deinit {
        monitor?.cancel()
    }

    func start() {
        guard monitor == nil else { return }
        // A cancelled NWPathMonitor cannot be started again, so each start creates a new one.
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            self?.handle(isSatisfied: path.status == .satisfied)
        }
        monitor.start(queue: queue)
        self.monitor = monitor
    }

    func stop() {
        monitor?.cancel()
        monitor = nil
        wasSatisfied = true
    }

    private func handle(isSatisfied: Bool) {
        defer { wasSatisfied = isSatisfied }
        if isSatisfied && !wasSatisfied {
            onBecameAvailable?()
        }
    }
}
