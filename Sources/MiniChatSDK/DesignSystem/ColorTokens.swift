#if canImport(UIKit)
import UIKit

struct ColorTokens {
    let background: UIColor
    let outgoingBubble: UIColor
    let outgoingText: UIColor
    let incomingBubble: UIColor
    let incomingText: UIColor
    let secondaryText: UIColor
    let inputBackground: UIColor
    let separator: UIColor
    let bannerWarning: UIColor
    let bannerSuccess: UIColor
    let bannerText: UIColor
    let accent: UIColor

    init(theme: MiniChatTheme) {
        let white = UIColor(hex: 0xFFFFFF)
        background = .dynamic(light: white, dark: .systemBackgroundOrWhite)
        outgoingBubble = theme.primary
        outgoingText = white
        incomingBubble = .dynamic(light: UIColor(hex: 0xEEF0F4), dark: UIColor(hex: 0x2C2C2E))
        incomingText = .dynamic(light: UIColor(hex: 0x111318), dark: UIColor(hex: 0xF2F2F7))
        secondaryText = .dynamic(light: UIColor(hex: 0x6B7280), dark: UIColor(hex: 0x9CA3AF))
        inputBackground = .dynamic(light: UIColor(hex: 0xF4F5F7), dark: UIColor(hex: 0x1C1C1E))
        separator = .dynamic(light: UIColor(hex: 0xE5E7EB), dark: UIColor(hex: 0x38383A))
        bannerWarning = .dynamic(light: UIColor(hex: 0xF59E0B), dark: UIColor(hex: 0xB45309))
        bannerSuccess = .dynamic(light: UIColor(hex: 0x10B981), dark: UIColor(hex: 0x047857))
        // White fails contrast on the light amber/green banners, so light mode uses dark text.
        bannerText = .dynamic(light: UIColor(hex: 0x111318), dark: white)
        accent = theme.primary
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    static func dynamic(light: UIColor, dark: UIColor) -> UIColor {
        if #available(iOS 13, *) {
            return UIColor { $0.userInterfaceStyle == .dark ? dark : light }
        }
        return light
    }

    fileprivate static var systemBackgroundOrWhite: UIColor {
        if #available(iOS 13, *) {
            return .systemBackground
        }
        return .white
    }
}
#endif
