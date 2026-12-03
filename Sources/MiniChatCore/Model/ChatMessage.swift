import Foundation

struct ChatMessage: Equatable {
    enum Direction: Equatable {
        case outgoing
        case incoming
    }

    let id: UUID
    let text: String
    let direction: Direction
    let sentAt: Date
    // Incoming messages are always `.sent`; the status only matters for outgoing ones.
    var status: MessageStatus
}
