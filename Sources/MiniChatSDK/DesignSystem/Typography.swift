#if canImport(UIKit)
import UIKit

enum Typography {
    static var body: UIFont {
        UIFont.preferredFont(forTextStyle: .body)
    }

    static var caption: UIFont {
        UIFont.preferredFont(forTextStyle: .caption2)
    }

    // preferredFont has no weight option, so scale a semibold system font with the footnote metrics.
    static var banner: UIFont {
        let baseSize = UIFont.preferredFont(
            forTextStyle: .footnote,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
        ).pointSize
        return UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: baseSize, weight: .semibold))
    }
}
#endif
