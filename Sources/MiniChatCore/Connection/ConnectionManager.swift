import Foundation

// Not thread-safe by itself: every call and callback must happen on one serial queue.
final class ConnectionManager {
    var onStateChange: ((ConnectionState) -> Void)?
    var onText: ((String) -> Void)?

    private(set) var state: ConnectionState = .idle {
        didSet {
            if state != oldValue {
                onStateChange?(state)
            }
        }
    }

    private let transport: WebSocketTransport
    private let backoff: BackoffCalculator
    private let scheduler: Scheduler
    private let networkMonitor: NetworkMonitoring
    private var failedAttempts = 0
    private var pendingReconnect: Cancellable?

    init(transport: WebSocketTransport, backoff: BackoffCalculator, scheduler: Scheduler, networkMonitor: NetworkMonitoring) {
        self.transport = transport
        self.backoff = backoff
        self.scheduler = scheduler
        self.networkMonitor = networkMonitor

        transport.onEvent = { [weak self] event in
            self?.handle(event)
        }
        networkMonitor.onBecameAvailable = { [weak self] in
            self?.reconnectIfWaiting()
        }
    }

    func start() {
        guard state == .idle || state == .disconnected else { return }
        failedAttempts = 0
        networkMonitor.start()
        connect()
    }

    func stop() {
        cancelPendingReconnect()
        networkMonitor.stop()
        state = .disconnected
        transport.disconnect()
    }

    func send(_ text: String, completion: @escaping (_ didWrite: Bool) -> Void) {
        guard state == .connected else {
            completion(false)
            return
        }
        transport.send(text, completion: completion)
    }

    func handleWriteFailure() {
        guard state == .connected else { return }
        transport.disconnect()
        scheduleReconnect()
    }

    private func connect() {
        cancelPendingReconnect()
        state = .connecting
        transport.connect()
    }

    private func handle(_ event: WebSocketTransportEvent) {
        switch event {
        case .connected:
            failedAttempts = 0
            state = .connected
        case .disconnected:
            guard state != .disconnected else { return }
            scheduleReconnect()
        case .text(let text):
            onText?(text)
        }
    }

    private func scheduleReconnect() {
        let delay = backoff.delay(forAttempt: failedAttempts)
        failedAttempts += 1
        state = .waitingToReconnect(attempt: failedAttempts, delay: delay)
        pendingReconnect = scheduler.schedule(after: delay) { [weak self] in
            self?.connect()
        }
    }

    private func reconnectIfWaiting() {
        guard case .waitingToReconnect = state else { return }
        connect()
    }

    private func cancelPendingReconnect() {
        pendingReconnect?.cancel()
        pendingReconnect = nil
    }
}
