#if canImport(UIKit)
import UIKit

final class ChatViewController: UIViewController {
    private static let nearBottomThreshold: CGFloat = 80
    private static let estimatedRowHeight: CGFloat = 60

    private let viewModel: ChatViewModel
    private let colors: ColorTokens
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let banner: ConnectionBanner
    private let inputBar: ChatInputBar
    private var keyboardObserver: KeyboardObserver?

    init(viewModel: ChatViewModel, colors: ColorTokens) {
        self.viewModel = viewModel
        self.colors = colors
        self.banner = ConnectionBanner(colors: colors)
        self.inputBar = ChatInputBar(colors: colors)
        super.init(nibName: nil, bundle: nil)
        title = viewModel.title
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    // The input bar is the input accessory view so UIKit moves it with the keyboard, including interactive dismissal.
    override var canBecomeFirstResponder: Bool {
        true
    }

    override var inputAccessoryView: UIView? {
        inputBar
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = colors.background
        setUpTableView()
        setUpLayout()
        bindViewModel()
        observeKeyboard()
        viewModel.start()
    }

    private func setUpTableView() {
        tableView.backgroundColor = colors.background
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = Self.estimatedRowHeight
        tableView.keyboardDismissMode = .interactive
        tableView.register(MessageBubbleCell.self, forCellReuseIdentifier: MessageBubbleCell.reuseIdentifier)
        tableView.dataSource = self
    }

    private func setUpLayout() {
        banner.isHidden = true
        let stack = UIStackView(arrangedSubviews: [banner, tableView])
        stack.axis = .vertical

        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func bindViewModel() {
        inputBar.onTextChange = { [weak self] text in
            self?.viewModel.textDidChange(text)
        }
        inputBar.onSend = { [weak self] text in
            guard let self = self, self.viewModel.send(text) else { return }
            self.inputBar.clear()
        }
        viewModel.onUpdate = { [weak self] update in
            self?.apply(update)
        }
    }

    private func apply(_ update: ChatViewModel.Update) {
        switch update {
        case let .insertedRow(row, isOwnMessage):
            let shouldScroll = isOwnMessage || isNearBottom
            // The new row's real height is only known after the update, so scroll in the completion.
            tableView.performBatchUpdates({
                tableView.insertRows(at: [IndexPath(row: row, section: 0)], with: .fade)
            }, completion: { [weak self] _ in
                if shouldScroll {
                    self?.scrollToBottom(animated: true)
                }
            })
        case .updatedRow(let row):
            tableView.reloadRows(at: [IndexPath(row: row, section: 0)], with: .none)
        case .banner(let bannerViewModel):
            showBanner(bannerViewModel)
        case .sendEnabled(let isEnabled):
            inputBar.setSendEnabled(isEnabled)
        }
    }

    private func showBanner(_ bannerViewModel: ConnectionBannerViewModel?) {
        if let bannerViewModel = bannerViewModel {
            banner.configure(with: bannerViewModel)
            UIAccessibility.post(notification: .announcement, argument: bannerViewModel.text)
        }
        let isHidden = bannerViewModel == nil
        guard banner.isHidden != isHidden else { return }
        UIView.animate(withDuration: CATransaction.animationDuration()) {
            self.banner.isHidden = isHidden
        }
    }

    private var isNearBottom: Bool {
        let visibleBottom = tableView.contentOffset.y + tableView.bounds.height - tableView.adjustedContentInset.bottom
        return visibleBottom >= tableView.contentSize.height - Self.nearBottomThreshold
    }

    private func observeKeyboard() {
        keyboardObserver = KeyboardObserver(view: view) { [weak self] change in
            self?.applyKeyboard(change)
        }
    }

    // The overlap covers the keyboard plus the input bar; the table already insets for the safe area itself.
    private func applyKeyboard(_ change: KeyboardObserver.Change) {
        let wasNearBottom = isNearBottom
        let bottomInset = max(0, max(change.overlapHeight, inputBar.bounds.height) - view.safeAreaInsets.bottom)
        UIView.animate(withDuration: change.duration, delay: 0, options: [change.curve, .beginFromCurrentState], animations: {
            self.setTableBottomInset(bottomInset)
            if wasNearBottom {
                self.scrollToBottom(animated: false)
            }
        })
    }

    private func setTableBottomInset(_ inset: CGFloat) {
        tableView.contentInset.bottom = inset
        if #available(iOS 13, *) {
            tableView.verticalScrollIndicatorInsets.bottom = inset
        } else {
            tableView.scrollIndicatorInsets.bottom = inset
        }
    }

    private func scrollToBottom(animated: Bool) {
        tableView.layoutIfNeeded()
        let insets = tableView.adjustedContentInset
        let bottomOffset = tableView.contentSize.height - tableView.bounds.height + insets.bottom
        let offset = CGPoint(x: 0, y: max(-insets.top, bottomOffset))
        tableView.setContentOffset(offset, animated: animated)
    }
}

extension ChatViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: MessageBubbleCell.reuseIdentifier, for: indexPath)
        (cell as? MessageBubbleCell)?.configure(with: viewModel.rows[indexPath.row], colors: colors)
        return cell
    }
}
#endif
