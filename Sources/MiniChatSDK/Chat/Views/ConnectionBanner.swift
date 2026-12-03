#if canImport(UIKit)
import UIKit

final class ConnectionBanner: UIView {
    private let pillView = UIView()
    private let label = UILabel()
    private let colors: ColorTokens

    init(colors: ColorTokens) {
        self.colors = colors
        super.init(frame: .zero)
        setUpViews()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func configure(with viewModel: ConnectionBannerViewModel) {
        label.text = viewModel.text
        pillView.backgroundColor = viewModel.style == .warning ? colors.bannerWarning : colors.bannerSuccess
        accessibilityLabel = viewModel.text
    }

    private func setUpViews() {
        isAccessibilityElement = true
        accessibilityTraits = .updatesFrequently

        pillView.layer.cornerRadius = Radius.banner
        label.font = Typography.banner
        label.adjustsFontForContentSizeCategory = true
        label.textColor = colors.bannerText
        label.textAlignment = .center
        label.numberOfLines = 0

        pillView.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pillView)
        pillView.addSubview(label)

        NSLayoutConstraint.activate([
            pillView.topAnchor.constraint(equalTo: topAnchor, constant: Spacing.xs),
            pillView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Spacing.xs),
            pillView.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            pillView.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),

            label.topAnchor.constraint(equalTo: pillView.topAnchor, constant: Spacing.xs),
            label.bottomAnchor.constraint(equalTo: pillView.bottomAnchor, constant: -Spacing.xs),
            label.leadingAnchor.constraint(equalTo: pillView.leadingAnchor, constant: Spacing.sm),
            label.trailingAnchor.constraint(equalTo: pillView.trailingAnchor, constant: -Spacing.sm)
        ])
    }
}
#endif
