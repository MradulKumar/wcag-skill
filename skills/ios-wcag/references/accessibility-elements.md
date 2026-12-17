# Accessibility Elements, Hints, Values, Focus & Localization — WCAG 1.1.1, 1.3.1, 2.4.3, 2.5.5/2.5.8, 3.3.1, 4.1.2, 4.1.3

Helper names (`makeButton`, `setAccessibility`, `announceScreenChange`, …) are the ones in
`assets/AccessibilityHelpers.swift`. If the project has its own equivalents, use those.
Localization mechanics and the set of languages come from `.ios-wcag.md` / discovery — the
`ax_` key convention below is a default, not a requirement.

## 1 — Element wiring pattern (outlet → storyboard → accessibility)

Do this each time an element is added to a screen.

1. **Outlet** with a role comment: `@IBOutlet weak var logo: UIImageView!  // decorative`.
2. **Connect** in storyboard/XIB.
3. **Remove static `accessibilityConfiguration` from storyboard elements with dynamic text.**
   The storyboard's `<accessibility key="accessibilityConfiguration" label="..."/>` sets a *static*
   label at build time; iOS uses it and **ignores the label's runtime `.text`** — so a localized
   string set in code is never spoken. Remove it for dynamic-text elements. Keeping it as an
   XCUITest identifier is OK only if `setupAccessibility()` overrides `accessibilityLabel` in code
   (code wins). Never use internal IDs (`"btnClose"`) as labels — VoiceOver speaks them verbatim.
4. **Register in `setupAccessibility()`** by role:

   | Element role | Call |
   |---|---|
   | Decorative image/view | `makeDecorative()` |
   | Tappable `UIView` with label | `makeButton(label:hint:)` |
   | Tappable `UIView`, label set elsewhere | `makeButton()` then `setAccessibility(label:hint:)` |
   | Section title | `makeHeading()` |
   | Icon-only `UIButton` | `setAccessibility(label:hint:)` |
   | `UIButton` with visible title | `setAccessibility(label: nil, hint:)` (title is the label) |
   | Informational `UIImageView` | `setContentDescription(_:)` |
   | `UITextField` | `setAccessibilityDescription(label:hint:)` |

5. **Reading order.** If the screen sets `view.accessibilityElements`, add the element in position.
   ⚠️ Cast **every** element `as Any` (array is `[Any]?`; mixed outlet types otherwise fail to compile):
   ```swift
   view.accessibilityElements = [logo as Any, titleLabel as Any, field as Any, continueButton as Any]
   ```
   Decorative elements may be listed; iOS skips them.
   - Standard `navigationItem` back button/title are visited by UIKit automatically before content;
     list a custom back/title only when it's a regular subview.
   - **`UIBarButtonItem` focus posts silently no-op without accessibility metadata.** If
     `UIAccessibility.post(notification: .screenChanged, argument: navigationItem.leftBarButtonItem)`
     doesn't move focus, the item has no `accessibilityLabel`/`accessibilityTraits`. Set them on
     any back button that may be focus-targeted, **including shared factories** that create them:
     ```swift
     back.accessibilityLabel = "ax_common_back_button_label".localized()
     back.accessibilityTraits = .button
     back.accessibilityRespondsToUserInteraction = true
     ```
   - If the real back/close control is a **custom subview** (nav bar hidden, or a presented popup with
     no `navigationController`), target that subview; posting to a hidden/`nil` nav bar focuses nothing.
   - If your base class provides an always-present widget (e.g. an emergency/help control), keep it
     **last** in the array on every screen that has it.
6. **Voice Control**: the spoken command target is `accessibilityLabel` — use natural phrases
   ("Select region", "Continue"), never IDs. Buttons with a visible title use the title automatically.

Per element: [ ] outlet+role comment · [ ] connected · [ ] helper called · [ ] every button/tappable
label/link has a hint (default "double tap to open" key unless a specific action hint exists) ·
[ ] in the `accessibilityElements` array `as Any` · [ ] label is a natural spoken phrase.

## 2 — Tables & collections

1. **The table/collection must be reachable.** If the screen sets `accessibilityElements`, include
   `tableView as Any` — omitting it removes every cell from VoiceOver. If the screen sets none, UIKit
   walks the hierarchy by default; nothing to do.
2. **Text-only cell → the cell is one element.** `isAccessibilityElement = true` on the cell,
   child labels `false`, `accessibilityTraits = .staticText` (or `.button` if the row is tappable),
   label built from the children (`[title, status].compactMap{$0}.joined(separator: ", ")`).
3. **Cell with interactive controls → controls stay independently accessible** with their own labels
   (never folded into the cell label, never disabled). Cell speaks its text; each control gets its own stop.
4. **3+ accessibility elements on a cell → set `cell.accessibilityElements` explicitly** in visual
   top-to-bottom order, rebuilt when subviews are hidden/injected (VoiceOver's z-order heuristic is unreliable).
5. **Container pattern**: expose one container (`contentView`/holder) as the read-only stop,
   controls after it; decorative subviews excluded; call `updateAccessibilityLabel()` after **every** data bind.
6. Cell labels/traits are rebuilt on every `configure(...)`, never set once and left stale.
7. Collection views: confirm the layout yields frames in intended reading order.

## 3 — Grouping patterns

**Label+value stack** (e.g. "When" / "Morning"): collapse to one element reading "Label: Value".
```swift
for (stack, label, value) in stacks {
    stack.isAccessibilityElement = !stack.isHidden
    guard !stack.isHidden else { continue }
    let l = label.text ?? "", v = value.text ?? ""
    stack.accessibilityLabel = l.isEmpty ? v : "\(l): \(v)"
}
```
**Two-label view** (title+subtitle): parent `isAccessibilityElement = true`,
`accessibilityLabel = [a.text, b.text].compactMap{$0}.filter{!$0.trimmingCharacters(in:.whitespaces).isEmpty}.joined(separator: ", ")`.

Rules for both: read live text (never hardcode — localization/dynamic data flow through); call
after **all** text is assigned and again on every data/visibility change; setting `true` on the
parent makes UIKit ignore children, no need to disable them.

**Tappable view acting as a button** (tap-gesture `UIView`/`UIImageView`): `isAccessibilityElement = true`,
`.button` trait, label = visible text or a descriptive noun, hint = "double tap to" + action verb
phrase (starts with a verb: "Opens…", "Shares…"). Never make hint == label. Add missing action
keys (`ax_open`, `ax_share`, …) before shipping.

## 4 — Localization of accessibility strings

All labels, hints and announcements are localized — never hardcode English in `setupAccessibility()`
or helper calls.

**Key convention (default):** `ax_<screen>_<element>_<label|hint|announcement>`, snake_case.
`label` = spoken name · `hint` = what activation does · `announcement` = dynamic message.

**Process per screen:**
1. Inventory every string passed to `makeButton(label:hint:)`, `setAccessibility`,
   `setAccessibilityDescription`, `setContentDescription`, `announce*`; assign candidate keys.
2. **Search for existing keys first** (`grep "ax_" <en strings file>`). Same English value → reuse
   that key. Similar-but-different → new screen-scoped key. Add only when nothing covers it.
3. **Append** new keys to the **end** of the base-language strings file under
   `/* Accessibility — <Screen> */` — never insert mid-file (keeps diffs pure additions, avoids
   merge conflicts when screens are localized in parallel).
4. **Mirror to the in-scope languages only** (from config; some projects scope `ax_` keys to a
   small subset and leave other languages to a translation service). Same keys, English
   placeholders, section comment suffixed `(TRANSLATE)` (or the project's marker). Missing keys
   fall back to the raw key at runtime. Grep each file first to avoid duplicates.
5. **Sync check** — counts must match across all in-scope languages:
   ```bash
   BASE=<path/to/localizations>
   EN=$(grep -c '^"ax_' "$BASE/en.lproj/Localizable.strings")
   for lang in <in-scope langs>; do
     C=$(grep -c '^"ax_' "$BASE/$lang.lproj/Localizable.strings")
     [ "$C" -eq "$EN" ] && echo "$lang OK" || echo "$lang MISMATCH ($C vs $EN)"
   done
   ```
6. Replace hardcoded strings: `closeButton.setAccessibility(label: "ax_login_close_button_label".localized(), hint: nil)`.
7. Verify: `grep -n 'makeButton\|setAccessibility\|setContentDescription\|announce' <Screen>.swift` — every hit uses a localized key.

## 5 — Modal / dialog focus

**Rule 0 — don't assume pushed vs presented; check.** It's a dialog if any are true: conforms to a
custom transitioning/presentation delegate; shown via `present(...)`; `modalPresentationStyle` is
`.overFullScreen`/`.overCurrentContext`/custom; no `navigationController` at runtime; root view is a
rounded card/sheet over a dimmed background (even without a shared base class).

1. **Trap focus:** `view.accessibilityViewIsModal = true` in `viewDidLoad` — otherwise swipe
   navigation escapes to the covered screen behind.
2. **Move focus in** after the presentation animation completes (in its completion block):
   `announceScreenChange(focusOn:)` → close button if visible, else title, else topmost element.
   ```swift
   UIView.animate(withDuration: 0.4, animations: { self.dim.alpha = 1 }, completion: { _ in
       UIAccessibility.announceScreenChange(focusOn: self.closeButton.isHidden ? self.titleLabel : self.closeButton)
   })
   ```
3. Put 1+2 in a shared dialog base class once if there is one. A presented popup has no nav bar —
   never target `navigationController?.navigationBar`.
4. Close button has a label (reuse a generic key) and `.button` trait.

## 6 — Focus on new views, and restoring it

**New view / push / in-place overlay.** Post `.screenChanged` to the first meaningful element
**after** appearance finishes:
- Pushed VC: `viewDidAppear`, no delay.
- Presented modal / in-place overlay: ~0.3 s delay (let animation finish).
- Target must be a concrete `UIView` — **never** a `UIViewController`, `UIBarButtonItem` or `String`
  (silent no-op). If the screen sets `accessibilityElements`, the target must be in it.
- On dismiss, post `.screenChanged` back to the element that opened the dialog.

**Return-focus restoration.** After the keyboard closes, a pushed screen pops, or the app returns,
UIKit forgets focus; a blanket `.screenChanged` jumps to the top and loses the user's place.
```swift
private weak var lastFocusedElement: UIView?   // not owned state — weak

override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    if let last = lastFocusedElement, !last.isHidden, last.window != nil {
        UIAccessibility.post(notification: .layoutChanged, argument: last)
    } else {
        UIAccessibility.post(notification: .layoutChanged, argument: view)       // container first
        UIAccessibility.post(notification: .layoutChanged, argument: navigationTitleLabel) // then title
    }
}
// registered in registerForAccessibilityNotifications():
//   name: UIAccessibility.elementFocusedNotification
@objc private func handleElementFocused(_ n: Notification) {
    guard let f = n.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? UIView,
          f.isDescendant(of: view) else { return }   // fires app-wide: ALWAYS filter
    lastFocusedElement = f
}
```
- Use `.layoutChanged` to restore (moves focus quietly); `.screenChanged` re-announces the whole screen.
- Guard the weak ref with `!isHidden` and `window != nil` — a stale pointer must fall through to the title.
- The fallback target should be the same element that leads `view.accessibilityElements`.
- **`navigationItem.title` is a `String`, not a `UIView` — posting it is a silent no-op.** Give the
  screen a real `titleView` (a `UILabel` with `.header` trait, `accessibilityLabel` = the title,
  `adjustsFontForContentSizeCategory = true`), keep `navigationItem.title` set so pushed screens'
  back buttons read correctly, and target that label.

## 7 — Extension template (one extension per screen)

Match this exactly for new screens; align older screens when touching them anyway. Order: register/
deregister → `@objc` handlers → the three setup methods.
```swift
extension ScreenVC {
    private func registerForAccessibilityNotifications() {
        NotificationCenter.default.addObserver(self, selector: #selector(contrastModeDidChange),
            name: ContrastModeManager.contrastModeDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleTextSizeChange(_:)),
            name: UIContentSizeCategory.didChangeNotification, object: nil)
    }
    private func deRegisterForAccessibilityNotifications() { /* mirror of the above */ }

    @objc private func contrastModeDidChange() {
        DispatchQueue.main.async { [weak self] in self?.applyContrastColors() }
    }
    @objc private func handleTextSizeChange(_ n: Notification) {
        DispatchQueue.main.async { [weak self] in self?.view.setNeedsLayout() } // or table begin/endUpdates
    }
    private func setupFonts() { }
    private func setupAccessibility() { }
    private func applyContrastColors() { }
}
```
- Fixed names for register/deregister. Handlers are `@objc private` and dispatch to main even if
  the notification usually arrives on main (a caller may post off-main).
- `viewDidLoad` order: `setupFonts()` → `setupAccessibility()` → `applyContrastColors()` →
  `registerForAccessibilityNotifications()`. (Fonts first: accessibility may read text that sizing
  depends on; contrast last of the setup calls; registration last so a notification can't hit a half-configured screen.)
- `deinit` calls only `deRegisterForAccessibilityNotifications()`.
- The content-size observer is **unconditional** — even when the handler is just `setNeedsLayout()`.

## 8 — Per-screen checklist

**Where to start:** full pushed screens → §1 · dialogs/sheets → §5 · lists/grids → §2.

- [ ] Outlets have role comments; static storyboard accessibility labels removed from dynamic-text elements
- [ ] `setupAccessibility()` in the shared extension (§7), called from `viewDidLoad`
- [ ] Decorative → `makeDecorative()` · tappable containers → `makeButton` · titles → `makeHeading()` ·
      icon-only buttons labeled · fields described · informational images described
- [ ] Every button/tappable/link has a hint
- [ ] `view.accessibilityElements` in visual order, all `as Any`
- [ ] Back button has label/traits so focus posts work
- [ ] Return-focus restoration (§6)
- [ ] Tables/collections per §2; groupings per §3
- [ ] All strings localized per §4; key counts equal across in-scope languages
- [ ] **Errors:** every validation error calls `announceError(_:focusOn:)` with a localized string;
      `setErrorState()` does so, and state methods are re-applied from `applyContrastColors()`
- [ ] **Touch targets ≥ 44×44pt** (`contentEdgeInsets`/`configuration.contentInsets` for buttons, or
      layout constraints for custom views). WCAG 2.2 AA minimum is 24×24 CSS px (2.5.8); 44pt is Apple's HIG target.

**Tappable attributed-text label (Terms & Privacy links):** replace `UILabel`+tap gesture with a
non-editable, selectable, non-scrolling, clear-background `UITextView`; handle taps in
`textView(_:shouldInteractWith:in:interaction:)`; set `linkTextAttributes` from registry colors;
rebuild the attributed string in `applyContrastColors()`; **guard `NSNotFound` ranges** before
`addAttributes(_:range:)` (a localized string missing the substring otherwise throws `NSRangeException`);
build custom URLs with `URL(string:)` optional binding, never force-unwrap.

## 9 — Verification

- [ ] Builds with no new warnings
- [ ] VoiceOver traversal logical on all touched screens
- [ ] Interactive containers have `.button` + label; decorative images are not elements
- [ ] Error states announce
- [ ] Touch targets ≥ 44×44pt
- [ ] Helpers unit-tested (XCTest + `UIAccessibility` assertions)
- [ ] Every focus target **actually receives focus on a device/simulator with VoiceOver** — code
      review cannot catch the `UIBarButtonItem`/`String`/`UIViewController` silent no-ops
