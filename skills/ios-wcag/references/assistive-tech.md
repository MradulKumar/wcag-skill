# Assistive Technologies & System Settings — WCAG 1.4.1, 2.1.1, 2.2.2, 2.3.3, 2.4.1, 2.5.1, 2.5.3, 4.1.2

UIKit rules for the technologies beyond VoiceOver labels: Voice Control, Switch Control, Full
Keyboard Access, custom actions, and user display settings. Companion to
`accessibility-elements.md` (labels, grouping, focus) and `fonts-contrast.md` (Dynamic Type, contrast).

All user-facing strings below go through the project's localization system (SKILL.md rule 4).
Examples use `loc("key")` as a stand-in for it.

## 1 — Anti-patterns (check these first, they are cheap to find)

| Anti-pattern | Fix |
|---|---|
| Role in the label ("Close button") | Label is the name only ("Close"); the `.button` trait speaks the role |
| `isAccessibilityElement = true` with no `accessibilityLabel` | Set label (and value/traits), or don't make it an element |
| `isAccessibilityElement = false` on an interactive control | Never hide controls; only decorative content is hidden |
| Hint repeats the label, or exists "just in case" | Delete it; hint only when the result of the action is not obvious |
| Tap handled by `UITapGestureRecognizer` on a plain `UIView` | Use `UIButton`; if impossible, `.button` trait + label + `accessibilityActivate()` (see `accessibility-elements.md` §1) |
| Full-size transparent button with an empty handler | Hide it from VoiceOver (`isAccessibilityElement = false`); decorative images `makeDecorative()` |
| Hardcoded text color (`.black`, `.gray`) | Semantic color (`.label`, `.secondaryLabel`) or the project's high-contrast-aware token |
| Fixed font size | Text style / `UIFontMetrics` (see `fonts-contrast.md`) |

## 2 — Voice Control (WCAG 2.5.3 Label in Name)

Voice Control targets the **visible** name. Rules:
- `accessibilityLabel` must contain the visible text, ideally starting with it. Do not replace "Add to cart" with "Purchase item".
- Icon-only buttons: the label is the spoken name users will say ("Search", not "magnifying glass").
- If the best accessible label differs from what users will naturally say, add alternatives:

```swift
checkoutButton.accessibilityLabel = loc("a11y.checkout.label")            // "Check out"
checkoutButton.accessibilityUserInputLabels = [loc("a11y.checkout.alt1"),  // "Pay"
                                               loc("a11y.checkout.alt2")]  // "Buy"
```
- `accessibilityUserInputLabels` is ordered by preference and is localized like any a11y string.
- Repeated controls (every row has "Delete") need unique names ("Delete Alice") or users cannot target them; "show numbers" is a fallback, not a fix.
- Custom views must be `isAccessibilityElement` or Voice Control will not see them.
- **Remove placeholder visible titles** such as the default "Button" — Voice Control and VoiceOver
  take them as the name. A button with no visible title still needs an `accessibilityLabel`.
- Add `accessibilityUserInputLabels` wherever the spoken name differs from the visible text.

## 3 — Switch Control & custom actions (WCAG 2.1.1, 2.5.1)

Anything done by swipe, long press, drag or a custom gesture needs an accessible alternative.
- Swipe-to-delete / row actions / long-press menus → `accessibilityCustomActions` (they appear in VoiceOver's Actions rotor and Switch Control's menu):

```swift
cell.accessibilityCustomActions = [
    UIAccessibilityCustomAction(name: loc("a11y.row.delete"),
                                image: UIImage(systemName: "trash")) { _ in  // image: iOS 14+
        self.delete(item); return true
    }
]
```
- The handler returns `true` only if the action succeeded.
- A cell that already exposes a visible button for the same action does not also need a custom action.
- Adjustable controls (custom sliders, steppers, pickers): trait `.adjustable`, set `accessibilityValue`, implement `accessibilityIncrement()` / `accessibilityDecrement()`. Prefer native `UISlider`/`UIStepper`. A custom slider is **one** adjustable element: `.adjustable`
  trait, `accessibilityValue` = the current value text, increment/decrement that step and clamp, and a
  hint stating the min and max labels. When the control is read-only, increment/decrement change
  nothing. The *host* screen sets the label; the component doesn't know what it measures.
- Drag & drop / reorder: provide custom actions ("Move up", "Move down") or a reorder mode with buttons.
- Time limits / auto-dismiss (toasts, banners): must last long enough to reach with VoiceOver and Switch Control, or announce via `UIAccessibility.post(.announcement, …)` and keep a persistent way to see the message again (WCAG 2.2.1).
- Multi-finger or path-based gestures need a single-pointer alternative (WCAG 2.5.1).

## 4 — Full Keyboard Access (iPad, Mac Catalyst, hardware keyboard) — WCAG 2.1.1

- Every interactive element is focusable. Native controls are by default; custom views need `isAccessibilityElement = true` **and** an activation path (`accessibilityActivate()` or a real control).
- Focus order follows reading order. Prefer layout order; use `accessibilityElements` only if needed.
- Do not trap focus in a modal that has no keyboard dismissal; Escape / a visible Close must work.
- Provide `UIKeyCommand` (with `discoverabilityTitle`) for primary actions where the platform expects shortcuts.
- Test: Settings → Accessibility → Keyboards → Full Keyboard Access, then Tab through the screen.

## 5 — Display settings (read, don't assume)

| Setting | API | Rule |
|---|---|---|
| Reduce Motion | `UIAccessibility.isReduceMotionEnabled`, `UIAccessibility.reduceMotionStatusDidChangeNotification` | Replace parallax, large zoom, spring/slide transitions, and auto-playing animation with a fade or none (WCAG 2.3.3) |
| Differentiate Without Color | `UIAccessibility.shouldDifferentiateWithoutColor` | State carried only by color (error red, selected tint, chart series) gets a second cue: icon, text, pattern (WCAG 1.4.1) |
| Bold Text | `UIAccessibility.isBoldTextEnabled` | System text styles follow it automatically; custom fonts need a heavier weight when set |
| Increase Contrast | `UIAccessibility.isDarkerSystemColorsEnabled` | See `fonts-contrast.md`: high-contrast variants in the asset catalog |
| Reduce Transparency | `UIAccessibility.isReduceTransparencyEnabled` | Blur/translucent overlays behind text get an opaque background |
| Button Shapes | `UIAccessibility.buttonShapesEnabled` | Text-only buttons stay recognizable: underline or system `UIButton.Configuration` |
| Smart Invert | `accessibilityIgnoresInvertColors = true` | Set on photos, video, maps, and brand artwork so they are not inverted; leave UI chrome alone |
| Auto-play video | `UIAccessibility.isVideoAutoplayEnabled` | Respect it; give any moving content longer than 5 s a pause control (WCAG 2.2.2) |

Never cache these at launch; observe the matching `...DidChangeNotification` and refresh.

## 6 — Large Content Viewer (fixed-size chrome)

Tab bars, toolbars, and nav-bar buttons cannot grow with Dynamic Type without breaking the system
layout. Don't scale them; let the user long-press to see an enlarged glyph instead (iOS 13+).
Native `UITabBar`/`UIToolbar` items already do this. For custom bars:

```swift
view.showsLargeContentViewer = true
view.largeContentTitle = loc("a11y.tab.home")
view.largeContentImage = UIImage(systemName: "house")
view.addInteraction(UILargeContentViewerInteraction())
```

Use this only for controls that must stay fixed; body content scales with Dynamic Type.

## 7 — Headings & rotors (WCAG 1.3.1, 2.4.1, 2.4.6)

- Section titles get the `.header` trait (`makeHeading()` in the helpers). VoiceOver users jump by heading; a screen with sections and no headings is slow to navigate.
- **A heading carries only its title.** No position ("x of y") and no `accessibilityValue`; position
  belongs to the items inside the section. A value equal to the label makes VoiceOver read the title twice.
- Long, structured content (search results, chat) may expose a custom rotor with `accessibilityCustomRotors` (e.g. "Unread messages"). Add only when headings are not enough.
- Table/collection section headers: set `.header` on the header view, not on every row.

## 8 — Checklist (per screen)

- [ ] No role words in labels; no redundant hints
- [ ] Visible text is contained in the label of every control (Voice Control)
- [ ] Repeated controls have unique accessible names
- [ ] Every swipe / long-press / drag action has a custom action or visible control
- [ ] Custom sliders are `.adjustable` with increment/decrement
- [ ] Custom controls reachable and activatable by keyboard
- [ ] Reduce Motion, Differentiate Without Color, Reduce Transparency honored and observed live
- [ ] Section titles carry `.header`
- [ ] Photos/video/maps set `accessibilityIgnoresInvertColors`
- [ ] Fixed-size bars provide a Large Content Viewer item

Mark VoiceOver, Voice Control, Switch Control, and keyboard behavior **[manual]** until tested on a
device or simulator (SKILL.md rule 6).
