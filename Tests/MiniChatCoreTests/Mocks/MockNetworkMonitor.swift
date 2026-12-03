@testable import MiniChatCore

final class MockNetworkMonitor: NetworkMonitoring {
    var onBecameAvailable: (() -> Void)?

    private(set) var isRunning = false

    func start() {
        isRunning = true
    }

    func stop() {
        isRunning = false
    }

    func simulateNetworkAvailable() {
        onBecameAvailable?()
    }
}
