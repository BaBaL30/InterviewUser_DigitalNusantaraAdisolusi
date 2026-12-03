import Foundation
@testable import MiniChatCore

struct FixedClock: Clock {
    var date = Date(timeIntervalSince1970: 1_700_000_000)

    func now() -> Date {
        date
    }
}
