import XCTest
@testable import MiniChatCore

final class OutboxQueueTests: XCTestCase {
    private func makeMessage(_ text: String, status: MessageStatus = .sending) -> ChatMessage {
        ChatMessage(id: UUID(), text: text, direction: .outgoing, sentAt: Date(timeIntervalSince1970: 0), status: status)
    }

    func testDequeueReturnsMessagesInFIFOOrder() {
        var queue = OutboxQueue()
        ["a", "b", "c"].forEach { _ = queue.enqueueDroppingOldestIfFull(makeMessage($0)) }

        let texts = [queue.dequeue(), queue.dequeue(), queue.dequeue()].map { $0?.text }

        XCTAssertEqual(texts, ["a", "b", "c"])
        XCTAssertNil(queue.dequeue())
        XCTAssertTrue(queue.isEmpty)
    }

    func testEnqueueMarksMessageQueued() {
        var queue = OutboxQueue()

        _ = queue.enqueueDroppingOldestIfFull(makeMessage("a", status: .sending))

        XCTAssertEqual(queue.messages.first?.status, .queued)
    }

    func testFullQueueDropsOldestAndMarksItFailed() {
        var queue = OutboxQueue(capacity: 2)
        let oldest = makeMessage("a")
        _ = queue.enqueueDroppingOldestIfFull(oldest)
        _ = queue.enqueueDroppingOldestIfFull(makeMessage("b"))

        let dropped = queue.enqueueDroppingOldestIfFull(makeMessage("c"))

        XCTAssertEqual(dropped?.id, oldest.id)
        XCTAssertEqual(dropped?.status, .failed)
        XCTAssertEqual(queue.messages.map(\.text), ["b", "c"])
    }

    func testEnqueueBelowCapacityDropsNothing() {
        var queue = OutboxQueue(capacity: 2)

        XCTAssertNil(queue.enqueueDroppingOldestIfFull(makeMessage("a")))
        XCTAssertNil(queue.enqueueDroppingOldestIfFull(makeMessage("b")))
    }

    func testRequeueAtFrontPutsFailedWriteBackFirstAsQueued() {
        var queue = OutboxQueue()
        ["a", "b"].forEach { _ = queue.enqueueDroppingOldestIfFull(makeMessage($0)) }
        guard var inFlight = queue.dequeue() else { return XCTFail("queue should not be empty") }
        inFlight.status = .sending

        queue.requeueAtFront(inFlight)

        XCTAssertEqual(queue.messages.map(\.text), ["a", "b"])
        XCTAssertEqual(queue.messages.first?.status, .queued)
    }
}
