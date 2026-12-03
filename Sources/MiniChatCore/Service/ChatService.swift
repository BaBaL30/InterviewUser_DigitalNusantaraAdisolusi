import Foundation

// All state lives on `queue`; callbacks are delivered on it too.
package final class ChatService {
    package var onMessage: ((ChatMessage) -> Void)?
    package var onStatusChange: ((_ messageID: UUID, _ status: MessageStatus) -> Void)?
    package var onConnectionStateChange: ((ConnectionState) -> Void)?

    private let connection: ConnectionManager
    private let queue: DispatchQueue
    private let clock: Clock
    private let codec: MessageCodec
    private var outbox: OutboxQueue
    private var inFlight: ChatMessage?
    private var writeToken = 0

    init(connection: ConnectionManager, queue: DispatchQueue, clock: Clock, codec: MessageCodec = MessageCodec(), outboxCapacity: Int = OutboxQueue.defaultCapacity) {
        self.connection = connection
        self.queue = queue
        self.clock = clock
        self.codec = codec
        self.outbox = OutboxQueue(capacity: outboxCapacity)

        connection.onStateChange = { [weak self] state in
            self?.handleConnectionState(state)
        }
        connection.onText = { [weak self] text in
            self?.handleIncoming(text)
        }
    }

    package static func make(url: URL, reconnectPolicy: ReconnectPolicy) -> ChatService {
        let queue = DispatchQueue(label: "MiniChatSDK.ChatService")
        let connection = ConnectionManager(
            transport: StarscreamTransport(url: url, callbackQueue: queue),
            backoff: BackoffCalculator(policy: reconnectPolicy),
            scheduler: DispatchScheduler(queue: queue),
            networkMonitor: NetworkMonitor(queue: queue)
        )
        return ChatService(connection: connection, queue: queue, clock: SystemClock())
    }

    package func start() {
        queue.async { [weak self] in
            self?.connection.start()
        }
    }

    package func stop() {
        queue.async { [weak self] in
            self?.connection.stop()
            self?.requeueInFlight()
        }
    }

    package func send(text: String) {
        queue.async { [weak self] in
            self?.enqueueOutgoing(text)
        }
    }

    private func enqueueOutgoing(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let message = ChatMessage(id: UUID(), text: text, direction: .outgoing, sentAt: clock.now(), status: .queued)
        onMessage?(message)
        if let dropped = outbox.enqueueDroppingOldestIfFull(message) {
            onStatusChange?(dropped.id, .failed)
        }
        flushNext()
    }

    // One write at a time keeps messages in order and lets a failed write go back to the front.
    private func flushNext() {
        guard connection.state == .connected, inFlight == nil, var message = outbox.dequeue() else { return }

        guard let payload = try? codec.encode(message) else {
            onStatusChange?(message.id, .failed)
            flushNext()
            return
        }

        message.status = .sending
        inFlight = message
        writeToken += 1
        let token = writeToken
        onStatusChange?(message.id, .sending)

        connection.send(payload) { [weak self] didWrite in
            self?.handleWriteResult(didWrite, token: token)
        }
    }

    private func handleWriteResult(_ didWrite: Bool, token: Int) {
        guard token == writeToken, let message = inFlight else { return }
        if didWrite {
            inFlight = nil
            onStatusChange?(message.id, .sent)
            flushNext()
        } else {
            requeueInFlight()
            connection.handleWriteFailure()
        }
    }

    private func requeueInFlight() {
        guard let message = inFlight else { return }
        inFlight = nil
        writeToken += 1
        outbox.requeueAtFront(message)
        onStatusChange?(message.id, .queued)
    }

    private func handleConnectionState(_ state: ConnectionState) {
        onConnectionStateChange?(state)
        if state == .connected {
            flushNext()
        } else {
            requeueInFlight()
        }
    }

    // The echo server returns our own envelope; it is shown as a new incoming bubble, not merged.
    private func handleIncoming(_ text: String) {
        let message: ChatMessage
        switch codec.decode(text) {
        case let .envelope(_, body, sentAt):
            message = ChatMessage(id: UUID(), text: body, direction: .incoming, sentAt: sentAt, status: .sent)
        case let .plainText(body):
            message = ChatMessage(id: UUID(), text: body, direction: .incoming, sentAt: clock.now(), status: .sent)
        }
        onMessage?(message)
    }
}
