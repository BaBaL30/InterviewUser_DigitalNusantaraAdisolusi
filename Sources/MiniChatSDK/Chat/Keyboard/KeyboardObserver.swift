#if canImport(UIKit)
import UIKit

final class KeyboardObserver {
    struct Change {
        let overlapHeight: CGFloat
        let duration: TimeInterval
        let curve: UIView.AnimationOptions
    }

    private weak var view: UIView?
    private let onChange: (Change) -> Void
    private var tokens: [NSObjectProtocol] = []

    init(view: UIView, onChange: @escaping (Change) -> Void) {
        self.view = view
        self.onChange = onChange

        let center = NotificationCenter.default
        tokens = [
            center.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { [weak self] in
                self?.handle($0)
            },
            center.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] in
                self?.handle($0)
            }
        ]
    }

    deinit {
        tokens.forEach(NotificationCenter.default.removeObserver)
    }

    // Always use the end frame: with an input accessory view a "hidden" keyboard still leaves the accessory on screen.
    private func handle(_ notification: Notification) {
        guard let view = view, let userInfo = notification.userInfo else { return }

        let duration = (userInfo[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0
        let rawCurve = (userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.uintValue ?? 0
        let overlap = overlapHeight(of: userInfo, in: view)

        // UIView.AnimationOptions stores the curve in bits 16-19.
        onChange(Change(overlapHeight: overlap, duration: duration, curve: UIView.AnimationOptions(rawValue: rawCurve << 16)))
    }

    // The keyboard frame is in screen coordinates; converting it handles views that are not full screen (iPad split view, form sheets).
    private func overlapHeight(of userInfo: [AnyHashable: Any], in view: UIView) -> CGFloat {
        guard let screenFrame = (userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return 0 }
        let keyboardFrame = view.convert(screenFrame, from: UIScreen.main.coordinateSpace)
        return max(0, view.bounds.maxY - keyboardFrame.minY)
    }
}
#endif
