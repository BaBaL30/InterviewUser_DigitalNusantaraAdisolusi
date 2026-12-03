import Foundation

struct MessageCellViewModel: Equatable {
    let id: UUID
    let text: String
    let isOutgoing: Bool
    let timeText: String
    let statusText: String?

    var metaText: String {
        [timeText, statusText].compactMap { $0 }.joined(separator: " · ")
    }

    var accessibilityLabel: String {
        let sender = isOutgoing ? "Anda" : "Lawan bicara"
        return [sender, text, timeText, statusText].compactMap { $0 }.joined(separator: ", ")
    }
}
