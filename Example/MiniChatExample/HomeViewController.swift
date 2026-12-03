import MiniChatSDK
import UIKit

final class HomeViewController: UIViewController {
    private enum Server: Int, CaseIterable {
        case publicEcho
        case local

        var title: String {
            switch self {
            case .publicEcho: return "Publik"
            case .local: return "Lokal"
            }
        }

        var urlString: String {
            switch self {
            case .publicEcho: return "wss://echo.websocket.org"
            case .local: return "ws://localhost:8080"
            }
        }
    }

    private static let spacing: CGFloat = 16
    private static let minTouchTarget: CGFloat = 44

    private let serverControl = UISegmentedControl(items: Server.allCases.map(\.title))
    private let urlField = UITextField()
    private let openButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "MiniChat Example"
        view.backgroundColor = Self.backgroundColor
        setUpViews()
        selectServer(.publicEcho)
    }

    private static var backgroundColor: UIColor {
        if #available(iOS 13, *) {
            return .systemBackground
        }
        return .white
    }

    private func setUpViews() {
        serverControl.addTarget(self, action: #selector(serverChanged), for: .valueChanged)

        urlField.borderStyle = .roundedRect
        urlField.font = UIFont.preferredFont(forTextStyle: .body)
        urlField.adjustsFontForContentSizeCategory = true
        urlField.keyboardType = .URL
        urlField.autocapitalizationType = .none
        urlField.autocorrectionType = .no
        urlField.clearButtonMode = .whileEditing
        urlField.accessibilityLabel = "URL server"

        openButton.setTitle("Buka Chat", for: .normal)
        openButton.titleLabel?.font = UIFont.preferredFont(forTextStyle: .headline)
        openButton.titleLabel?.adjustsFontForContentSizeCategory = true
        openButton.addTarget(self, action: #selector(openChat), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [serverControl, urlField, openButton])
        stack.axis = .vertical
        stack.spacing = Self.spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        let margins = view.layoutMarginsGuide
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: Self.spacing),
            stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            urlField.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.minTouchTarget),
            openButton.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.minTouchTarget)
        ])
    }

    private func selectServer(_ server: Server) {
        serverControl.selectedSegmentIndex = server.rawValue
        urlField.text = server.urlString
    }

    @objc private func serverChanged() {
        selectServer(Server(rawValue: serverControl.selectedSegmentIndex) ?? .publicEcho)
    }

    @objc private func openChat() {
        let text = urlField.text?.trimmingCharacters(in: .whitespaces) ?? ""
        guard let url = URL(string: text), let scheme = url.scheme, ["ws", "wss"].contains(scheme) else {
            let alert = UIAlertController(title: "URL tidak valid", message: "Gunakan alamat ws:// atau wss://.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        view.endEditing(true)
        MiniChat.configure(MiniChatConfiguration(url: url, title: "Echo Chat"))
        navigationController?.pushViewController(MiniChat.makeChatViewController(), animated: true)
    }
}
