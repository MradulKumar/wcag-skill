// AccessibilityHelpers.swift — drop-in helpers used by the ios-wcag skill.
// Copy into your project only if you don't already have equivalents.
import UIKit

// MARK: - Roles

extension UIView {
    /// Opt a custom element into VoiceOver.
    func makeAccessible() { isAccessibilityElement = true }

    /// Purely decorative image/view: hidden from VoiceOver.
    func makeDecorative() { isAccessibilityElement = false }

    /// Tappable container. Set label/hint via `setAccessibility(label:hint:value:)`.
    func makeButton() {
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    func makeButton(label: String, hint: String? = nil) {
        makeButton()
        accessibilityLabel = label
        accessibilityHint = hint
    }

    func makeHeading() {
        isAccessibilityElement = true
        accessibilityTraits = .header
    }

    /// Does not touch traits — call `makeButton()` first if needed.
    func setAccessibility(label: String?, hint: String? = nil, value: String? = nil) {
        isAccessibilityElement = true
        if let label { accessibilityLabel = label }  // nil keeps the visible title as the label
        accessibilityHint = hint
        accessibilityValue = value
    }
}

extension UIImageView {
    /// `nil` marks the image decorative.
    func setContentDescription(_ description: String?) {
        guard let description else { return makeDecorative() }
        isAccessibilityElement = true
        accessibilityLabel = description
    }
}

extension UITextField {
    func setAccessibilityDescription(label: String, hint: String? = nil) {
        isAccessibilityElement = true
        accessibilityLabel = label
        accessibilityHint = hint
    }
}

// MARK: - Announcements & focus

extension UIAccessibility {
    /// Spoken message. `delay` covers an announcing element that isn't on screen yet.
    static func announce(_ message: String, delay: TimeInterval = 0) {
        let post = { UIAccessibility.post(notification: .announcement, argument: message) }
        delay > 0 ? DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: post) : post()
    }

    /// Validation failure; optionally moves focus to the offending element.
    static func announceError(_ message: String, focusOn element: UIView? = nil) {
        announce(message)
        if let element { UIAccessibility.post(notification: .layoutChanged, argument: element) }
    }

    /// New screen / major content change. `element` must be a UIView (not a VC, bar item or String).
    static func announceScreenChange(focusOn element: UIView? = nil) {
        UIAccessibility.post(notification: .screenChanged, argument: element)
    }
}

// MARK: - Dynamic Type

private extension UIFont {
    /// Fresh descriptor so an already-scaled font is never scaled twice.
    func unscaled() -> UIFont { UIFont(descriptor: fontDescriptor, size: fontDescriptor.pointSize) }
}

extension UIFont {
    /// Custom font scaled for `textStyle`; falls back to the system font if `name` isn't installed.
    static func dynamic(name: String, size: CGFloat, textStyle: UIFont.TextStyle,
                        fallbackWeight: UIFont.Weight = .regular) -> UIFont {
        let base = UIFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: fallbackWeight)
        return UIFontMetrics(forTextStyle: textStyle).scaledFont(for: base.unscaled())
    }
}

extension UILabel {
    /// Sets font + `adjustsFontForContentSizeCategory` + `numberOfLines = 0`.
    /// Does NOT set `lineBreakMode` (UIKit default truncates) — set `.byWordWrapping` after if wrapping is needed.
    func setDynamicFont(name: String, size: CGFloat, textStyle: UIFont.TextStyle,
                        fallbackWeight: UIFont.Weight = .regular) {
        font = .dynamic(name: name, size: size, textStyle: textStyle, fallbackWeight: fallbackWeight)
        adjustsFontForContentSizeCategory = true
        numberOfLines = 0
    }
}

extension UITextField {
    func setDynamicFont(name: String, size: CGFloat, textStyle: UIFont.TextStyle,
                        fallbackWeight: UIFont.Weight = .regular) {
        font = .dynamic(name: name, size: size, textStyle: textStyle, fallbackWeight: fallbackWeight)
        adjustsFontForContentSizeCategory = true
    }
}

extension UITextView {
    func setDynamicFont(name: String, size: CGFloat, textStyle: UIFont.TextStyle,
                        fallbackWeight: UIFont.Weight = .regular) {
        font = .dynamic(name: name, size: size, textStyle: textStyle, fallbackWeight: fallbackWeight)
        adjustsFontForContentSizeCategory = true
    }
}

extension UIButton {
    /// Configuration-aware (iOS 15+ ignores `titleLabel.font` when a configuration is set).
    func setDynamicFont(name: String, size: CGFloat, textStyle: UIFont.TextStyle,
                        fallbackWeight: UIFont.Weight = .regular) {
        let f = UIFont.dynamic(name: name, size: size, textStyle: textStyle, fallbackWeight: fallbackWeight)
        if configuration != nil {
            configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { c in
                var c = c; c.font = f; return c
            }
        } else {
            titleLabel?.font = f
        }
        titleLabel?.adjustsFontForContentSizeCategory = true
    }
}
