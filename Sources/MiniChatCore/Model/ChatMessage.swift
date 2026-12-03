import Foundation

package struct ChatMessage: Equatable {
    package enum Direction: Equatable {
        case outgoing
        case incoming
    }

    package let id: UUID
    package let text: String
    package let direction: Direction
    package let sentAt: Date
    // Incoming messages are always `.sent`; the status only matters for outgoing ones.
    package var status: MessageStatus
}
