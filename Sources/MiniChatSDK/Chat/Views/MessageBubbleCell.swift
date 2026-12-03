#if canImport(UIKit)
import UIKit

final class MessageBubbleCell: UITableViewCell {
    static let reuseIdentifier = "MessageBubbleCell"

    private let bubbleView = UIView()
    private let messageLabel = UILabel()
    private let metaLabel = UILabel()
    private var outgoingConstraints: [NSLayoutConstraint] = []
    private var incomingConstraints: [NSLayoutConstraint] = []

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUpViews()
        setUpConstraints()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func configure(with viewModel: MessageCellViewModel, colors: ColorTokens) {
        messageLabel.text = viewModel.text
        metaLabel.text = viewModel.metaText

        let textColor = viewModel.isOutgoing ? colors.outgoingText : colors.incomingText
        bubbleView.backgroundColor = viewModel.isOutgoing ? colors.outgoingBubble : colors.incomingBubble
        messageLabel.textColor = textColor
        metaLabel.textColor = textColor
        metaLabel.textAlignment = viewModel.isOutgoing ? .right : .left

        NSLayoutConstraint.deactivate(viewModel.isOutgoing ? incomingConstraints : outgoingConstraints)
        NSLayoutConstraint.activate(viewModel.isOutgoing ? outgoingConstraints : incomingConstraints)

        accessibilityLabel = viewModel.accessibilityLabel
    }

    private func setUpViews() {
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        isAccessibilityElement = true
        contentView.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: Spacing.md, bottom: 0, trailing: Spacing.md)

        bubbleView.layer.cornerRadius = Radius.bubble
        bubbleView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(bubbleView)

        messageLabel.font = Typography.body
        messageLabel.numberOfLines = 0
        metaLabel.font = Typography.caption
        metaLabel.numberOfLines = 0
        for label in [messageLabel, metaLabel] {
            label.adjustsFontForContentSizeCategory = true
            label.translatesAutoresizingMaskIntoConstraints = false
            bubbleView.addSubview(label)
        }
    }

    private func setUpConstraints() {
        let maxBubbleWidth = bubbleView.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.75)

        NSLayoutConstraint.activate([
            bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Spacing.xxs),
            bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Spacing.xxs),
            maxBubbleWidth,

            messageLabel.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: Spacing.sm),
            messageLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: Spacing.md),
            messageLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -Spacing.md),

            metaLabel.topAnchor.constraint(equalTo: messageLabel.bottomAnchor, constant: Spacing.xxs),
            metaLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: Spacing.md),
            metaLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -Spacing.md),
            metaLabel.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -Spacing.sm)
        ])

        let margins = contentView.layoutMarginsGuide
        outgoingConstraints = [
            bubbleView.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            bubbleView.leadingAnchor.constraint(greaterThanOrEqualTo: margins.leadingAnchor)
        ]
        incomingConstraints = [
            bubbleView.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            bubbleView.trailingAnchor.constraint(lessThanOrEqualTo: margins.trailingAnchor)
        ]
        NSLayoutConstraint.activate(incomingConstraints)
    }
}
#endif
