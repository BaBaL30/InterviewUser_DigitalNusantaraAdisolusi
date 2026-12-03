@testable import MiniChatCore

final class MockTransport: WebSocketTransport {
    var onEvent: ((WebSocketTransportEvent) -> Void)?

    private(set) var connectCount = 0
    private(set) var disconnectCount = 0
    private(set) var sentTexts: [String] = []
    private var pendingWrites: [(Bool) -> Void] = []

    func connect() {
        connectCount += 1
    }

    func disconnect() {
        disconnectCount += 1
    }

    func send(_ text: String, completion: @escaping (Bool) -> Void) {
        sentTexts.append(text)
        pendingWrites.append(completion)
    }

    func simulate(_ event: WebSocketTransportEvent) {
        onEvent?(event)
    }

    func completeNextWrite(didWrite: Bool = true) {
        guard !pendingWrites.isEmpty else { return }
        pendingWrites.removeFirst()(didWrite)
    }
}
