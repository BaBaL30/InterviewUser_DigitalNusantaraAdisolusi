import Foundation

/// How long to wait between reconnect attempts.
public struct ReconnectPolicy: Equatable {
    public var baseDelay: TimeInterval
    public var maxDelay: TimeInterval
    public var multiplier: Double
    /// Fraction of random spread around each delay, e.g. `0.2` means ±20%.
    public var jitter: Double

    public init(baseDelay: TimeInterval = 1, maxDelay: TimeInterval = 30, multiplier: Double = 2, jitter: Double = 0.2) {
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.multiplier = multiplier
        self.jitter = jitter
    }

    public static let `default` = ReconnectPolicy()
}
