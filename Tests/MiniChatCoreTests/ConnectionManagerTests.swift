import XCTest
@testable import MiniChatCore

final class ConnectionManagerTests: XCTestCase {
    private var transport: MockTransport!
    private var scheduler: ManualScheduler!
    private var networkMonitor: MockNetworkMonitor!
    private var manager: ConnectionManager!
    private var states: [ConnectionState] = []

    override func setUp() {
        super.setUp()
        transport = MockTransport()
        scheduler = ManualScheduler()
        networkMonitor = MockNetworkMonitor()
        let policy = ReconnectPolicy(baseDelay: 1, maxDelay: 30, multiplier: 2, jitter: 0)
        manager = ConnectionManager(
            transport: transport,
            backoff: BackoffCalculator(policy: policy),
            scheduler: scheduler,
            networkMonitor: networkMonitor
        )
        states = []
        manager.onStateChange = { [unowned self] in self.states.append($0) }
    }

    func testStartThenTransportConnectedMovesToConnected() {
        manager.start()
        transport.simulate(.connected)

        XCTAssertEqual(states, [.connecting, .connected])
        XCTAssertEqual(transport.connectCount, 1)
        XCTAssertTrue(networkMonitor.isRunning)
    }

    func testUnexpectedDisconnectWaitsWithBaseDelay() {
        manager.start()
        transport.simulate(.connected)

        transport.simulate(.disconnected(reason: "server gone"))

        XCTAssertEqual(manager.state, .waitingToReconnect(attempt: 1, delay: 1))
        XCTAssertEqual(scheduler.pendingDelays, [1])
    }

    func testAdvancingSchedulerTriggersReconnect() {
        manager.start()
        transport.simulate(.disconnected(reason: nil))

        scheduler.advance(by: 0.9)
        XCTAssertEqual(transport.connectCount, 1)

        scheduler.advance(by: 0.1)
        XCTAssertEqual(transport.connectCount, 2)
        XCTAssertEqual(manager.state, .connecting)
    }

    func testRepeatedFailuresGrowDelayExponentially() {
        manager.start()

        var delays: [TimeInterval] = []
        for _ in 0..<4 {
            transport.simulate(.disconnected(reason: nil))
            if case .waitingToReconnect(_, let delay) = manager.state {
                delays.append(delay)
                scheduler.advance(by: delay)
            }
        }

        XCTAssertEqual(delays, [1, 2, 4, 8])
    }

    func testSuccessfulConnectResetsAttempts() {
        manager.start()
        transport.simulate(.disconnected(reason: nil))
        scheduler.advance(by: 1)
        transport.simulate(.disconnected(reason: nil))
        scheduler.advance(by: 2)

        transport.simulate(.connected)
        transport.simulate(.disconnected(reason: nil))

        XCTAssertEqual(manager.state, .waitingToReconnect(attempt: 1, delay: 1))
    }

    func testStopCancelsPendingReconnect() {
        manager.start()
        transport.simulate(.disconnected(reason: nil))

        manager.stop()
        scheduler.advance(by: 100)

        XCTAssertEqual(manager.state, .disconnected)
        XCTAssertEqual(transport.connectCount, 1)
        XCTAssertEqual(transport.disconnectCount, 1)
        XCTAssertFalse(networkMonitor.isRunning)
    }

    func testDisconnectEventAfterStopDoesNotReconnect() {
        manager.start()
        transport.simulate(.connected)

        manager.stop()
        transport.simulate(.disconnected(reason: nil))
        scheduler.advance(by: 100)

        XCTAssertEqual(manager.state, .disconnected)
        XCTAssertEqual(transport.connectCount, 1)
    }

    func testNetworkAvailableWhileWaitingReconnectsImmediately() {
        manager.start()
        transport.simulate(.disconnected(reason: nil))

        networkMonitor.simulateNetworkAvailable()
        scheduler.advance(by: 100)

        XCTAssertEqual(transport.connectCount, 2)
        XCTAssertEqual(manager.state, .connecting)
    }

    func testNetworkAvailableWhileConnectedDoesNothing() {
        manager.start()
        transport.simulate(.connected)

        networkMonitor.simulateNetworkAvailable()

        XCTAssertEqual(transport.connectCount, 1)
        XCTAssertEqual(manager.state, .connected)
    }

    func testStartAgainAfterStopReconnects() {
        manager.start()
        manager.stop()

        manager.start()

        XCTAssertEqual(transport.connectCount, 2)
        XCTAssertEqual(manager.state, .connecting)
    }

    func testSendWhileNotConnectedFailsWithoutWriting() {
        var didWrite: Bool?

        manager.send("halo") { didWrite = $0 }

        XCTAssertEqual(didWrite, false)
        XCTAssertTrue(transport.sentTexts.isEmpty)
    }

    func testSendWhileConnectedForwardsToTransport() {
        manager.start()
        transport.simulate(.connected)
        var didWrite: Bool?

        manager.send("halo") { didWrite = $0 }
        transport.completeNextWrite()

        XCTAssertEqual(transport.sentTexts, ["halo"])
        XCTAssertEqual(didWrite, true)
    }

    func testWriteFailureDropsConnectionAndSchedulesReconnect() {
        manager.start()
        transport.simulate(.connected)

        manager.handleWriteFailure()

        XCTAssertEqual(transport.disconnectCount, 1)
        XCTAssertEqual(manager.state, .waitingToReconnect(attempt: 1, delay: 1))
    }

    func testIncomingTextIsForwarded() {
        var received: [String] = []
        manager.onText = { received.append($0) }

        transport.simulate(.text("hai"))

        XCTAssertEqual(received, ["hai"])
    }
}
