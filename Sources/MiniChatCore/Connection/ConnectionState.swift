import Foundation

package enum ConnectionState: Equatable {
    case idle
    case connecting
    case connected
    case waitingToReconnect(attempt: Int, delay: TimeInterval)
    case disconnected
}
