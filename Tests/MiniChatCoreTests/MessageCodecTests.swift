import XCTest
@testable import MiniChatCore

final class MessageCodecTests: XCTestCase {
    private let codec = MessageCodec()

    private func makeMessage(text: String = "Halo") -> ChatMessage {
        ChatMessage(
            id: UUID(),
            text: text,
            direction: .outgoing,
            sentAt: Date(timeIntervalSince1970: 1_700_000_000.123),
            status: .queued
        )
    }

    func testEncodeThenDecodeReturnsSameEnvelope() throws {
        let message = makeMessage(text: "Halo \"dunia\" 👋\nbaris dua")

        let decoded = codec.decode(try codec.encode(message))

        XCTAssertEqual(decoded, .envelope(id: message.id, text: message.text, sentAt: message.sentAt))
    }

    func testEncodeWritesSentAtAsIntegerMilliseconds() throws {
        let json = try codec.encode(makeMessage())

        let object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]

        XCTAssertEqual(object?["sentAt"] as? Int64, 1_700_000_000_123)
        XCTAssertNotNil(object?["id"] as? String)
        XCTAssertEqual(object?["text"] as? String, "Halo")
    }

    func testDecodeNonJSONTextReturnsPlainText() {
        let banner = "Request served by 4d896d95b55478"

        XCTAssertEqual(codec.decode(banner), .plainText(banner))
    }

    func testDecodeMalformedJSONReturnsPlainTextWithoutCrashing() {
        let malformed = "{\"id\": \"not-closed\""

        XCTAssertEqual(codec.decode(malformed), .plainText(malformed))
    }

    func testDecodeJSONWithMissingFieldsReturnsPlainText() {
        let partial = "{\"text\": \"tanpa id\"}"

        XCTAssertEqual(codec.decode(partial), .plainText(partial))
    }
}
