#if canImport(UIKit)
import UIKit

/// Colors that brand the chat screen.
public struct MiniChatTheme {
    /// Outgoing bubbles and the send button. Keep white text readable on it (contrast ≥ 4.5:1).
    public var primary: UIColor

    public init(primary: UIColor = UIColor(red: 47 / 255, green: 107 / 255, blue: 1, alpha: 1)) {
        self.primary = primary
    }

    public static let `default` = MiniChatTheme()
}
#endif
