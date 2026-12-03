#if canImport(UIKit)
import UIKit
import MiniChatCore

/// Entry point of the SDK. Call `configure` once, then create chat screens.
public enum MiniChat {
    private static var configuration: MiniChatConfiguration?

    /// Uses default title, theme and reconnect policy. Call from the main thread.
    public static func configure(url: URL) {
        configure(MiniChatConfiguration(url: url))
    }

    /// Applies to chat screens created after this call. Call from the main thread.
    public static func configure(_ configuration: MiniChatConfiguration) {
        self.configuration = configuration
    }

    /// Returns a plain view controller that connects when loaded and disconnects when released.
    /// Push it onto a `UINavigationController` or present it; navigation is up to the host app.
    public static func makeChatViewController() -> UIViewController {
        guard let configuration = configuration else {
            preconditionFailure("MiniChat.configure(url:) must be called before MiniChat.makeChatViewController().")
        }
        let service = ChatService.make(url: configuration.url, reconnectPolicy: configuration.reconnectPolicy)
        let viewModel = ChatViewModel(service: service, title: configuration.title)
        return ChatViewController(viewModel: viewModel, colors: ColorTokens(theme: configuration.theme))
    }
}
#endif
