struct OutboxQueue {
    static let defaultCapacity = 100

    let capacity: Int
    private(set) var messages: [ChatMessage] = []

    init(capacity: Int = OutboxQueue.defaultCapacity) {
        self.capacity = max(1, capacity)
    }

    var isEmpty: Bool {
        messages.isEmpty
    }

    mutating func enqueueDroppingOldestIfFull(_ message: ChatMessage) -> ChatMessage? {
        var dropped: ChatMessage?
        if messages.count >= capacity {
            dropped = messages.removeFirst()
            dropped?.status = .failed
        }
        messages.append(queued(message))
        return dropped
    }

    mutating func dequeue() -> ChatMessage? {
        messages.isEmpty ? nil : messages.removeFirst()
    }

    // Ignores capacity: the message was already counted when it was enqueued.
    mutating func requeueAtFront(_ message: ChatMessage) {
        messages.insert(queued(message), at: 0)
    }

    private func queued(_ message: ChatMessage) -> ChatMessage {
        var copy = message
        copy.status = .queued
        return copy
    }
}
