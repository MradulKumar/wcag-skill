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
   **Components that cache accessibility state at init** (a reused subclass whose own `setupAccessibility()`
   copies the nib's hard-coded title into `accessibilityLabel`) keep speaking that text after the screen
   sets a localized title. Don't edit the shared component (SKILL.md rule 2): refresh the label from the
   screen after localizing (`button.accessibilityLabel = button.title(for: .normal)`, or the localized key).
   Find them with `grep -rn "accessibilityLabel =" <reused subclasses>`.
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

   **Read the project's helper bodies before using this table.** Equivalent helpers differ on `nil`:
   the bundled `setAccessibility(label: nil, …)` *keeps* the existing label, but a helper that does
   `accessibilityLabel = label` *clears* it. Until you have read the helper, don't pass `nil` for a
   label you need to keep; set the other property directly instead.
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

**Hint wording.** Existing one-word action keys (`ax_select`, `ax_remove`) composed into "double tap to <verb>"
read awkwardly ("Double tap to Select") and say nothing specific. Reusing a generic key is acceptable only when the
action's result is obvious from the label. Where it isn't (a control that opens the camera, a picker, a destructive
action), add a **real hint key** with a full phrase ("Opens the camera") and the same lowercase/sentence style
across languages. Ask about locale scope (SKILL.md Step 0) before adding keys.

## 4 — Localization of accessibility strings

All labels, hints and announcements are localized — never hardcode English in `setupAccessibility()`
or helper calls.

**Key convention (default):** `ax_<screen>_<element>_<label|hint|announcement>`, snake_case.
`label` = spoken name · `hint` = what activation does · `announcement` = dynamic message.

**Scope comes from config, not from guessing.** The languages that receive keys, the placeholder
marker (e.g. `(TRANSLATE)`) and the key placement are defined in `.ios-wcag.md`. If it is missing,
stop and ask (SKILL.md Step 0). You may propose a guess ("these three languages already have `ax_`
keys") but confirm it before writing files. Don't invent a marker.

**Remote / server-driven strings.** Some apps resolve strings at runtime from a JSON/plist file or
a translation-service SDK before falling back to `.strings`. Detect it: read the body of the
project's localization helper (`localized()` or similar) for a dictionary, JSON or SDK lookup that
runs before `NSLocalizedString`; look for bundled JSON/plist files named like `strings`,
`translations` or `localization`. If found, ask the user whether new keys belong there, in the
`.strings` files, or both.

**Everything WCAG-related uses the `ax_` prefix, error messages included.** Error text that is
shown or announced is never a hard-coded literal: give it a key (`ax_<screen>_error_<name>`).

**Language policy** (from config; ask if missing): either mirror new keys only to the languages the
project designates, or to all of them. Don't pick one yourself.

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
3. Put 1+2 in a shared dialog base class once if there is one. **If the base already posts focus** (to its
   container or the first control) and a screen wants focus elsewhere (a title, a close button), don't edit
   the base per screen. Either add one additive, default-`nil` hook to the base once
   (`var accessibilityInitialFocusView: UIView?`, used by the base's own focus post; allowed under SKILL.md rule 2),
   or post `.screenChanged` from the subclass after the base's post (its `viewDidAppear`, delayed past the
   presentation animation), and confirm the later post wins on a device. A presented popup has no nav bar —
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

Use this for **new or fully converted screens**. For a small fix on an existing screen (one element,
one label), add only to that screen's existing `setupAccessibility()` (or equivalent) and don't
introduce observers, a contrast manager or the full extension just to host it. If the screen has no
such method, add the one method, not the template. Order: register/deregister → `@objc` handlers →
the three setup methods.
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
- [ ] Tables/collections per §2; groupings per §3; group position §10; row info+action §11; field labels §12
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

If the agent may not build or run the app (project rule, no device), use the **static-only tier**
and hand-off checklist in `testing.md` §0 instead of this list, and say which tier applies.

- [ ] Builds with no new warnings
- [ ] VoiceOver traversal logical on all touched screens
- [ ] Interactive containers have `.button` + label; decorative images are not elements
- [ ] Error states announce
- [ ] Touch targets ≥ 44×44pt
- [ ] Helpers unit-tested (XCTest + `UIAccessibility` assertions)
- [ ] Every focus target **actually receives focus on a device/simulator with VoiceOver** — code
      review cannot catch the `UIBarButtonItem`/`String`/`UIViewController` silent no-ops

## 10 — Position in a group ("x of y") — WCAG 1.3.1, 4.1.2

Chips, checkboxes, radio buttons and custom segmented groups must tell VoiceOver where an item
sits. Native `UISegmentedControl` and `UITabBar` already do; don't add it there.

1. **Label:** `"<name>, <index> of <count>"` from one localized format key (`"%@, %d of %d"`).
   Grep the strings files for an existing positional key and reuse it; add one only if none exists.
2. **Stable order:** index by an explicit order (sort by `tag`, or by an array you own), never by
   outlet-collection order — it follows connection order, not what the user sees.
3. **Count only members that take part** (visible, in the group), recomputed when the set changes.
4. **State separately from position:** selected → `.selected` trait; checkbox on/off →
   `accessibilityValue` (localized "checked"/"unchecked"). Don't bake state into the label.
5. **Components that rebuild their own label** (a `updateUI()`/`configure()`/`didSet` that assigns
   `accessibilityLabel`) will overwrite a position set from outside. Give the component the position
   as state (e.g. `groupPosition: (index: Int, count: Int)?`) and compose the label inside its own
   rebuild. Editing the shared component this way is additive; see SKILL.md rule 2.
6. Re-apply after every data change, since the group's size or order may have changed.
7. **Radio / segmented groups:** label `"<name>, <n> of <total>"`; hint "Double tap to select",
   built from localized parts (a shared "double tap to" key plus a verb key) so each language
   keeps natural word order; the selected state comes from the `.selected` trait, never the hint.

## 11 — One row, info plus action

When a row shows information and also has an action (a "+ Add", "Delete", "Edit" control), expose
**one** element with the action as a custom action instead of two stops.

```swift
row.isAccessibilityElement = true
row.accessibilityLabel = [title.text, subtitle.text].compactMap { $0 }.joined(separator: ", ")
row.accessibilityCustomActions = actionButton.isEnabled && !actionButton.isHidden
    ? [UIAccessibilityCustomAction(name: loc("ax_row_action")) { [weak actionButton] _ in
          guard let b = actionButton, b.isEnabled else { return false }
          b.sendActions(for: .touchUpInside); return true }]
    : nil                                              // disabled/hidden → no action offered
actionButton.isAccessibilityElement = false            // hidden from VoiceOver, still works for touch
```
- Rebuild on every bind, so the action tracks the control's enabled/hidden state. The handler
  returns `false` if the action can't run.
- The action name is a localized verb phrase; for repeated rows include the row name so it is unique.
- **Rows whose tap is a gesture recognizer** (no button to call): the row's default double-tap
  triggers the recognizer through a synthesized tap at the activation point. Give the row a
  `.button` trait and confirm the tap point lies inside the view that owns the recognizer. If the
  recognizer lives on a different view, override `accessibilityActivate()` to call the same handler
  and return `true`. Use custom actions only for the *secondary* actions.

## 12 — Form field labels — WCAG 1.3.1, 2.5.3, 3.3.2, 4.1.2

- **Label vs value.** `accessibilityLabel` = what the field *is* ("Date of birth");
  `accessibilityValue` = what it *holds* ("12 May 1990"). Never put the value in the label, and
  never set a value equal to the label (read twice).
- **Visible label next to a field** (a sibling `UILabel`): set the field's label from the sibling's
  live text, then hide the sibling from VoiceOver so it isn't read twice:
  `field.accessibilityLabel = captionLabel.text; captionLabel.isAccessibilityElement = false`.
  Re-run when the caption text changes.
- **Pickers / combo boxes / drop-downs** (a control that opens a list): label = the field name,
  value = the current selection (or localized "none selected"), trait `.button`. A hint only if
  the result of activation isn't obvious.
- **Free-text / notes fields:** keep a **persistent visible label**. A placeholder disappears on
  input and is not a label (3.3.2); don't rely on it as the only name.
- **Checkbox / radio groups:** give the group a title (heading or labelled container); each option
  gets its text as the label, state per §10, and position per §10.
- Errors: announce per `announceError` and keep the error text reachable next to the field (3.3.1).

## 13 — Base view without a view controller (custom views, cells)

For views that have no view controller, put the hooks in the base class once:
- Overridable `setupFonts()`, `setupAccessibility()`, `applyContrastColors()` (empty defaults).
- An **idempotent** `registerForAccessibilityNotifications()` that observes the contrast change and
  `UIContentSizeCategory.didChangeNotification` (remove first or keep a flag, so calling it twice
  can't double-register), and a `deinit` that removes the observers.
- Subclasses call all four from their `setup()`. The text-size handler re-runs `setupFonts()`
  (then `invalidateIntrinsicContentSize()`, see `text-scaling-layout.md`); the contrast handler
  re-runs `applyContrastColors()`.
- **No duplicate observers:** if a base class already registers one of them, subclasses must not
  register it again, or colors apply twice. Grep the base chain before adding.
- **Dynamic subviews** (rows/checkboxes built later from model data): apply fonts, colors and
  accessibility to them *after* they are built, and have the building code call the accessibility
  setup again at the end — otherwise they miss every setup that ran at `awakeFromNib`.
- Name check: no `private` method in a subclass may share a name with a base-class hook.

## 14 — Targets, useless controls, availability announcements

- **Tap targets:** make a checkbox's caption tappable too, with a hit area of at least 44 pt (one
  control, or a caption that forwards to it). Don't add the gesture recognizer in
  `viewWillAppear`/`viewDidAppear`: it is re-added on every appearance and can toggle the box twice;
  add it once in setup, or use a real button.
- **Useless controls:** a full-size transparent button with an empty handler is hidden from
  VoiceOver (`isAccessibilityElement = false`); decorative images are marked decorative.
- **Announce availability:** when a control becomes available (a "send again" button after a timer),
  post a localized announcement on the disabled → enabled transition only
  (`UIAccessibility.post(notification: .announcement, argument: …)`).
