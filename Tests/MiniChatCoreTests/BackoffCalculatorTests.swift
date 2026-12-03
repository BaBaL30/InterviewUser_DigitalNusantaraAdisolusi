import XCTest
@testable import MiniChatCore

final class BackoffCalculatorTests: XCTestCase {
    private let noJitterPolicy = ReconnectPolicy(baseDelay: 1, maxDelay: 30, multiplier: 2, jitter: 0)

    func testAttemptZeroReturnsBaseDelay() {
        let calculator = BackoffCalculator(policy: noJitterPolicy)

        XCTAssertEqual(calculator.delay(forAttempt: 0), 1)
    }

    func testDelayGrowsExponentially() {
        let calculator = BackoffCalculator(policy: noJitterPolicy)

        let delays = (0...4).map(calculator.delay(forAttempt:))

        XCTAssertEqual(delays, [1, 2, 4, 8, 16])
    }

    func testDelayIsClampedToMaxDelay() {
        let calculator = BackoffCalculator(policy: noJitterPolicy)

        XCTAssertEqual(calculator.delay(forAttempt: 5), 30)
        XCTAssertEqual(calculator.delay(forAttempt: 10_000), 30)
    }

    func testJitterStaysWithinRange() {
        let policy = ReconnectPolicy(baseDelay: 1, maxDelay: 30, multiplier: 2, jitter: 0.2)
        let lowest = BackoffCalculator(policy: policy, random: { 0 })
        let middle = BackoffCalculator(policy: policy, random: { 0.5 })
        let highest = BackoffCalculator(policy: policy, random: { 1 })

        XCTAssertEqual(lowest.delay(forAttempt: 2), 3.2, accuracy: 0.0001)
        XCTAssertEqual(middle.delay(forAttempt: 2), 4, accuracy: 0.0001)
        XCTAssertEqual(highest.delay(forAttempt: 2), 4.8, accuracy: 0.0001)
    }

    func testJitterNeverExceedsMaxDelay() {
        let policy = ReconnectPolicy(baseDelay: 1, maxDelay: 30, multiplier: 2, jitter: 0.2)
        let calculator = BackoffCalculator(policy: policy, random: { 1 })

        XCTAssertEqual(calculator.delay(forAttempt: 10), 30)
    }

    func testDefaultPolicyMatchesSpec() {
        XCTAssertEqual(ReconnectPolicy.default, ReconnectPolicy(baseDelay: 1, maxDelay: 30, multiplier: 2, jitter: 0.2))
    }
}
