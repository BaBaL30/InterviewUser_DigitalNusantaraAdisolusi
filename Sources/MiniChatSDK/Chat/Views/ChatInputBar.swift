#if canImport(UIKit)
import UIKit

final class ChatInputBar: UIView {
    var onTextChange: ((String) -> Void)?
    var onSend: ((String) -> Void)?

    private static let maxVisibleLines: CGFloat = 5
    private static let minTouchTarget: CGFloat = 44

    private let textView = UITextView()
    private let placeholderLabel = UILabel()
    private let sendButton = UIButton(type: .system)
    private let separator = UIView()
    private lazy var scrollingHeight = textView.heightAnchor.constraint(equalToConstant: maxTextViewHeight)

    init(colors: ColorTokens) {
        super.init(frame: .zero)
        // As an input accessory view the bar must size itself from its constraints.
        autoresizingMask = .flexibleHeight
        setUpViews(colors: colors)
        setUpConstraints()
        setSendEnabled(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var intrinsicContentSize: CGSize {
        .zero
    }

    func setSendEnabled(_ isEnabled: Bool) {
        sendButton.isEnabled = isEnabled
    }

    func clear() {
        textView.text = ""
        textDidChange()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory {
            updateTextViewHeight()
        }
    }

    private var maxTextViewHeight: CGFloat {
        let font = textView.font ?? Typography.body
        let insets = textView.textContainerInset
        // UITextView lays out lines with leading included, which font.lineHeight omits.
        let lineHeight = ceil(font.ascender - font.descender + font.leading)
        return lineHeight * Self.maxVisibleLines + insets.top + insets.bottom
    }

    private func setUpViews(colors: ColorTokens) {
        backgroundColor = colors.background
        separator.backgroundColor = colors.separator

        textView.font = Typography.body
        textView.adjustsFontForContentSizeCategory = true
        textView.textColor = colors.incomingText
        textView.backgroundColor = colors.inputBackground
        textView.layer.cornerRadius = Radius.inputField
        textView.textContainerInset = UIEdgeInsets(top: Spacing.sm, left: Spacing.md, bottom: Spacing.sm, right: Spacing.md)
        textView.textContainer.lineFragmentPadding = 0
        textView.isScrollEnabled = false
        textView.delegate = self
        textView.accessibilityLabel = "Pesan"

        placeholderLabel.text = "Tulis pesan…"
        placeholderLabel.font = Typography.body
        placeholderLabel.adjustsFontForContentSizeCategory = true
        placeholderLabel.textColor = colors.secondaryText
        placeholderLabel.isAccessibilityElement = false

        sendButton.setTitle("Kirim", for: .normal)
        sendButton.titleLabel?.font = Typography.body
        sendButton.titleLabel?.adjustsFontForContentSizeCategory = true
        sendButton.tintColor = colors.accent
        sendButton.accessibilityLabel = "Kirim pesan"
        sendButton.setContentHuggingPriority(.required, for: .horizontal)
        sendButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)

        for subview in [separator, textView, placeholderLabel, sendButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            addSubview(subview)
        }
    }

    private func setUpConstraints() {
        let insets = textView.textContainerInset
        NSLayoutConstraint.activate([
            separator.topAnchor.constraint(equalTo: topAnchor),
            separator.leadingAnchor.constraint(equalTo: leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: trailingAnchor),
            separator.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale),

            textView.topAnchor.constraint(equalTo: topAnchor, constant: Spacing.sm),
            textView.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -Spacing.sm),
            textView.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),

            placeholderLabel.topAnchor.constraint(equalTo: textView.topAnchor, constant: insets.top),
            placeholderLabel.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: insets.left),
            placeholderLabel.trailingAnchor.constraint(lessThanOrEqualTo: textView.trailingAnchor, constant: -insets.right),

            sendButton.leadingAnchor.constraint(equalTo: textView.trailingAnchor, constant: Spacing.sm),
            sendButton.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            sendButton.bottomAnchor.constraint(equalTo: textView.bottomAnchor),
            sendButton.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.minTouchTarget),
            sendButton.widthAnchor.constraint(greaterThanOrEqualToConstant: Self.minTouchTarget)
        ])
    }

    // Grows with its content until five lines, then switches to scrolling at a fixed height.
    private func updateTextViewHeight() {
        guard textView.bounds.width > 0 else { return }
        scrollingHeight.constant = maxTextViewHeight
        let fittingHeight = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: .greatestFiniteMagnitude)).height
        let shouldScroll = fittingHeight > maxTextViewHeight
        if textView.isScrollEnabled != shouldScroll {
            textView.isScrollEnabled = shouldScroll
            scrollingHeight.isActive = shouldScroll
            textView.invalidateIntrinsicContentSize()
        }
    }

    private func textDidChange() {
        placeholderLabel.isHidden = !textView.text.isEmpty
        updateTextViewHeight()
        onTextChange?(textView.text)
    }

    @objc private func sendTapped() {
        onSend?(textView.text)
    }
}

extension ChatInputBar: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        textDidChange()
    }
}
#endif
