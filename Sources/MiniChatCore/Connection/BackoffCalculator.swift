import Foundation

struct BackoffCalculator {
    let policy: ReconnectPolicy
    private let random: () -> Double

    init(policy: ReconnectPolicy, random: @escaping () -> Double = { Double.random(in: 0...1) }) {
        self.policy = policy
        self.random = random
    }

    func delay(forAttempt attempt: Int) -> TimeInterval {
        let exponential = policy.baseDelay * pow(policy.multiplier, Double(max(0, attempt)))
        let capped = min(policy.maxDelay, exponential)
        let jitterFactor = 1 - policy.jitter + 2 * policy.jitter * random()
        return min(policy.maxDelay, max(0, capped * jitterFactor))
    }
}
