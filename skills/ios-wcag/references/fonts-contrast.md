# Fonts (Dynamic Type) & Contrast — WCAG 1.4.3, 1.4.4, 1.4.11

Target: AA — 4.5:1 normal text, 3:1 large text and UI components.
Names like `ColorRegistry` / `ContrastModeManager` below are **roles**; map them to the project's
real types (see `.ios-wcag.md`). If the project has no central color source, propose one rather
than scattering `UIColor(named:)` calls.

## Architecture rules

1. **Contrast state owner** (e.g. `ContrastModeManager`) owns the on/off state and the change
   notification only — no `UIColor` logic. State = in-app toggle OR system
   `UIAccessibility.isDarkerSystemColorsEnabled`/Increase Contrast.
2. **One place resolves asset-catalog colors** (the registry's `named(_:)`). It injects the
   high-contrast trait when active.
3. **Registry color properties are computed** `static var foo: UIColor { named(...) }` — never
   `static let` or stored. Stored values initialize once; contrast changes never re-evaluate them.
4. **Merge with the current traits.** When forcing high contrast:
   ```swift
   let traits = UITraitCollection(traitsFrom: [
       UITraitCollection.current,
       UITraitCollection(accessibilityContrast: .high)
   ])
   ```
   Without `.current`, iOS overrides the forced trait and returns the universal color.
5. **Swift view controllers use selector-based observers**, not token-based
   (`addObserver(forName:object:queue:using:)`). If a base class calls `removeObserver(self)`,
   token observers become dangling and later notifications are silently dropped. Register in
   `viewDidLoad` (not `init(coder:)` — outlets aren't wired yet) and remove in `deinit`.
6. **ObjC controllers** use selector-based observers and call
   `[[NSNotificationCenter defaultCenter] removeObserver:self]` in `dealloc`; read colors through
   ObjC bridge categories (`[UIColor app_*]`), not the Swift registry.
7. **`applyContrastColors()` only re-assigns registry colors** — no `if highContrast` branching.
   The registry selects the variant.
8. **Never call `UIColor(named:)` directly in view controllers** — go through the registry.
9. **CGColor values never adapt.** `layer.borderColor`, `shadowColor` and similar are resolved once;
   set them in `applyContrastColors()` and re-set on every contrast change.
10. **No stored color constants** anywhere (components too): a `static let` `UIColor`/`CGColor`
    resolves once. Make it a computed property or assign it inside `applyContrastColors()`.
11. **State-dependent colors** (error, success, selected, invalid): store the *state*, and have
    `applyContrastColors()` re-apply the current state's colors. Normal-contrast values stay
    exactly as they were.

## Fonts

- Every label/text field/text view/button needs a Dynamic Type font:
  `adjustsFontForContentSizeCategory = true` and a font scaled via `UIFontMetrics`.
- Prefer one helper call over the 3–4 line block. A generic version ships in
  `assets/AccessibilityHelpers.swift`:
  ```swift
  // ❌ label.font = UIFont(name: "MyFont-Bold", size: 16); label.numberOfLines = 0 ...
  // ✅
  label.setDynamicFont(name: "MyFont-Bold", size: 16, textStyle: .body)
  ```
- **Do not double-scale.** If a font factory already returns a scaled font, wrapping it in
  `UIFontMetrics(...).scaledFont(for:)` again can crash or over-scale. To scale a font that did
  not come from a scaling factory, strip it to an unscaled descriptor first (one helper owns this).
- `numberOfLines = 0` alone does **not** enable wrapping: UIKit's default
  `lineBreakMode = .byTruncatingTail` truncates. Set `.byWordWrapping` explicitly where wrapping is needed.
- On `UIButton`, set the font on the button (configuration-aware helper), not `titleLabel?.font`;
  iOS 15+ `UIButton.Configuration` ignores `titleLabel.font`.
- Text views that host tappable links also need `adjustsFontForContentSizeCategory = true`.
- Fixed-height layouts clip at accessibility sizes → make the layout grow (`text-scaling-layout.md`);
  only if content still overflows, apply the scroll-view pattern in `orientation.md` (ask first; layout change).

## Per-screen checklist

### Dynamic Type — `setupFonts()`
Required for every screen **and** every `UITableViewCell`/`UICollectionViewCell` subclass. Call from
`viewDidLoad` (controllers) or `awakeFromNib` (cells), before `applyContrastColors()`.
- [ ] `setupFonts()` assigns a scaled font to every label/field/text view/button
- [ ] `adjustsFontForContentSizeCategory = true` everywhere
- [ ] Word-wrapping set explicitly where needed
- [ ] No double-scaling
- [ ] `height == N` on text-bearing controls (buttons, labels, fields) is replaced by `height >= N`, as part of
      this Dynamic Type fix, not a separate layout change (`text-scaling-layout.md` §A)

### Color / contrast
- [ ] Observers for contrast change **and** `UIContentSizeCategory.didChangeNotification`,
      selector-based, registered in `viewDidLoad`/`awakeFromNib`, removed in `deinit`/`dealloc`.
      **Register the content-size observer unconditionally**; the handler may be a one-line
      `view.setNeedsLayout()`.
- [ ] `setupFonts`, `setupAccessibility`, `applyContrastColors`, register/deregister and handlers
      live in **one** extension (template: `accessibility-elements.md` → Extension template)
- [ ] `applyContrastColors()` reassigns every color the screen sets anywhere, explicitly:
  - [ ] `textColor` for **every** visible `UILabel` (even storyboard-default ones: resolve the
        matching registry color and assign it in code)
  - [ ] `setTitleColor(_:for:)` for every titled `UIButton`
  - [ ] `layer.borderColor` (a `CGColor`; doesn't track traits on its own) for bordered views
  - [ ] `backgroundColor` for views whose fill is a registry color
  - Grep the screen for `.textColor =`, `setTitleColor(`, `.borderColor =`, `.backgroundColor =`
    outside `applyContrastColors()`; every hit must also be reassigned inside it.
- [ ] `applyContrastColors()` called once at the end of `viewDidLoad`/`awakeFromNib`
- [ ] State methods (`setNormalState()`/`setErrorState()`) read colors from the registry **at call
      time**, not from stored properties set at init; `applyContrastColors()` re-applies the current state
- [ ] On content-size change, a table with `automaticDimension` rows/headers calls
      `tableView.beginUpdates(); tableView.endUpdates()` inside `DispatchQueue.main.async`
- [ ] ObjC screens: selector observers + `dealloc` removal + ObjC color bridges

## Asset catalog hygiene

- High-contrast appearance slot per color: `{"appearances":[{"appearance":"contrast","value":"high"}], "color": {...}}`
  (Xcode: Attributes inspector → Appearances → High Contrast). Text ≥ 4.5:1, UI components ≥ 3:1,
  interactive colors noticeably darker. **Hex values come from design — `[manual]`, never invent them.**
- Remove duplicate/near-duplicate colorsets; one canonical name per color.
- **Report colors without a high-contrast variant.** For every registry/asset color you wire or reuse, check its
  `Contents.json` for the `"contrast"`/`"high"` appearance:
  ```bash
  grep -L '"value" *: *"high"' <Assets.xcassets>/<ColorName>.colorset/Contents.json   # lists colorsets with none
  ```
  Don't claim the screen supports high contrast for a color that lacks one; list it under `[manual]` for design.

## Verification

- [ ] Builds with no new warnings
- [ ] Registry audit: `grep -nE "static let.*UIColor|static var.*UIColor =" <Registry>.swift` → 0 results
- [ ] In-app toggle on → colors update immediately; off → revert immediately
- [ ] System Increase Contrast on → app responds without the in-app toggle
- [ ] System contrast off + in-app toggle on → high-contrast colors still applied
- [ ] `CGColor` properties (borders/shadows) update on toggle
- [ ] Base-class `removeObserver(self)` doesn't break contrast observers
- [ ] Largest accessibility text size: nothing truncated or clipped
