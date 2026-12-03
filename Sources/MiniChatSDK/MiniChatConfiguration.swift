#if canImport(UIKit)
import Foundation
import MiniChatCore

/// Reconnect timing, re-exported so apps only need `import MiniChatSDK`.
public typealias ReconnectPolicy = MiniChatCore.ReconnectPolicy

/// Settings for chat screens created by `MiniChat.makeChatViewController()`.
public struct MiniChatConfiguration {
    /// WebSocket server, e.g. `wss://echo.websocket.org`.
    public var url: URL
    /// Navigation title of the chat screen.
    public var title: String
    public var theme: MiniChatTheme
    public var reconnectPolicy: ReconnectPolicy

    public init(url: URL, title: String = "Chat", theme: MiniChatTheme = .default, reconnectPolicy: ReconnectPolicy = .default) {
        self.url = url
        self.title = title
        self.theme = theme
        self.reconnectPolicy = reconnectPolicy
    }
}
#endif
