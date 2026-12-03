import Foundation

enum IncomingPayload: Equatable {
    case envelope(id: UUID, text: String, sentAt: Date)
    case plainText(String)
}

struct MessageCodec {
    private struct Envelope: Codable {
        let id: UUID
        let text: String
        let sentAt: Int64
    }

    func encode(_ message: ChatMessage) throws -> String {
        let envelope = Envelope(
            id: message.id,
            text: message.text,
            sentAt: Int64((message.sentAt.timeIntervalSince1970 * 1000).rounded())
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(envelope)
        return String(decoding: data, as: UTF8.self)
    }

    func decode(_ text: String) -> IncomingPayload {
        guard
            let data = text.data(using: .utf8),
            let envelope = try? JSONDecoder().decode(Envelope.self, from: data)
        else {
            return .plainText(text)
        }
        return .envelope(
            id: envelope.id,
            text: envelope.text,
            sentAt: Date(timeIntervalSince1970: TimeInterval(envelope.sentAt) / 1000)
        )
    }
}
