import XCTest
@testable import MiniChatCore

final class ChatServiceTests: XCTestCase {
    private let queue = DispatchQueue(label: "ChatServiceTests")
    private var transport: MockTransport!
    private var scheduler: ManualScheduler!
    private var service: ChatService!
    private var messages: [ChatMessage] = []
    private var statuses: [(UUID, MessageStatus)] = []

    override func setUp() {
        super.setUp()
        makeService()
    }

    private func makeService(outboxCapacity: Int = OutboxQueue.defaultCapacity) {
        transport = MockTransport()
        scheduler = ManualScheduler()
        let connection = ConnectionManager(
            transport: transport,
            backoff: BackoffCalculator(policy: ReconnectPolicy(jitter: 0)),
            scheduler: scheduler,
            networkMonitor: MockNetworkMonitor()
        )
        service = ChatService(connection: connection, queue: queue, clock: FixedClock(), outboxCapacity: outboxCapacity)
        messages = []
        statuses = []
        service.onMessage = { [unowned self] in self.messages.append($0) }
        service.onStatusChange = { [unowned self] in self.statuses.append(($0, $1)) }
    }

    private func onQueue(_ work: () -> Void) {
        queue.sync(execute: work)
    }

    private func drain() {
        queue.sync {}
    }

    private func statuses(of message: ChatMessage?) -> [MessageStatus] {
        statuses.filter { $0.0 == message?.id }.map(\.1)
    }

    private func connect() {
        service.start()
        drain()
        onQueue { transport.simulate(.connected) }
    }

    func testSendWhileOfflineQueuesWithoutWriting() {
        service.send(text: "halo")
        drain()

        XCTAssertEqual(messages.map(\.status), [.queued])
        XCTAssertEqual(messages.first?.direction, .outgoing)
        XCTAssertTrue(transport.sentTexts.isEmpty)
    }

    func testBlankTextIsIgnored() {
        service.send(text: "  \n ")
        drain()

        XCTAssertTrue(messages.isEmpty)
    }

    func testConnectFlushesQueueInOrderAndMarksSent() throws {
        service.send(text: "satu")
        service.send(text: "dua")
        drain()

        connect()
        XCTAssertEqual(transport.sentTexts.count, 1)

        onQueue { transport.completeNextWrite() }
        onQueue { transport.completeNextWrite() }

        let codec = MessageCodec()
        let sentBodies: [String] = transport.sentTexts.compactMap {
            guard case let .envelope(_, text, _) = codec.decode($0) else { return nil }
            return text
        }
        XCTAssertEqual(sentBodies, ["satu", "dua"])
        XCTAssertEqual(statuses(of: messages.first), [.sending, .sent])
        XCTAssertEqual(statuses(of: messages.last), [.sending, .sent])
    }

    func testSendWhileConnectedWritesImmediately() {
        connect()

        service.send(text: "langsung")
        drain()
        onQueue { transport.completeNextWrite() }

        XCTAssertEqual(transport.sentTexts.count, 1)
        XCTAssertEqual(statuses(of: messages.first), [.sending, .sent])
    }

    func testEchoWithSameIDBecomesIncomingMessage() throws {
        connect()
        service.send(text: "gema")
        drain()
        let payload = try XCTUnwrap(transport.sentTexts.first)

        onQueue { transport.simulate(.text(payload)) }

        XCTAssertEqual(messages.map(\.direction), [.outgoing, .incoming])
        XCTAssertEqual(messages.last?.text, "gema")
        XCTAssertNotEqual(messages.last?.id, messages.first?.id)
    }

    func testPlainTextBecomesIncomingMessage() {
        connect()

        onQueue { transport.simulate(.text("Request served by abc")) }

        XCTAssertEqual(messages.first?.direction, .incoming)
        XCTAssertEqual(messages.first?.text, "Request served by abc")
    }

    func testFailedWriteRequeuesAtFrontAndReconnects() {
        service.send(text: "satu")
        service.send(text: "dua")
        drain()
        connect()

        onQueue { transport.completeNextWrite(didWrite: false) }
        XCTAssertEqual(statuses(of: messages.first), [.sending, .queued])
        XCTAssertEqual(transport.disconnectCount, 1)

        onQueue { scheduler.advance(by: 1) }
        onQueue { transport.simulate(.connected) }

        XCTAssertEqual(statuses(of: messages.first), [.sending, .queued, .sending])
        XCTAssertEqual(transport.sentTexts.count, 2)
        XCTAssertEqual(transport.sentTexts[0], transport.sentTexts[1])
    }

    func testDisconnectWhileWritingRequeuesMessage() {
        connect()
        service.send(text: "terputus")
        drain()

        onQueue { transport.simulate(.disconnected(reason: nil)) }
        onQueue { transport.completeNextWrite() }

        XCTAssertEqual(statuses(of: messages.first), [.sending, .queued])
    }

    func testFullOutboxMarksOldestFailed() {
        makeService(outboxCapacity: 1)

        service.send(text: "lama")
        service.send(text: "baru")
        drain()

        XCTAssertEqual(statuses(of: messages.first), [.failed])
        XCTAssertTrue(statuses(of: messages.last).isEmpty)
    }
}
