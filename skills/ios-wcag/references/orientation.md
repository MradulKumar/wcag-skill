# Orientation (Portrait & Landscape) — WCAG 1.3.4, 1.4.4, 1.4.10

Goal: every element reachable, readable and operable in portrait **and** landscape on the smallest
supported iPhone and on a notched iPhone; the keyboard never hides the field being edited;
VoiceOver reaches everything in order.

## Hard rules

1. **Only add a scroll view if needed (Section 1).** If the screen already fits in landscape and at
   the largest Dynamic Type size, change nothing and say so.
2. **Only scrollable content moves into the scroll view** — text, labels, inputs, selection rows,
   informational images. These stay OUT, pinned and always visible: back/close/nav-style controls
   at the top; bottom action buttons (Continue/Submit/Done, emergency actions).
3. **Background/decorative images stay out** of the scroll view and are `makeDecorative()`.
4. **Pure relocation** — keep each item's size, spacing and inter-item constraints.
5. **Backgrounds of the scroll view, content view and any inner stack view are `.clear`** unless the
   original element had a deliberate fill (no visible seam). In storyboards, make sure no
   `systemBackgroundColor` is left on them.
6. **Never edit a shared helper to fix one screen** (keyboard-layout constraints, base controllers,
   factories). Handle it in the screen's own class.
7. **Ask to confirm placement before adding a scroll view.** If the user named the class and asked
   for this workflow, proceed with best-fit anchors and list them for confirmation.
8. Per-device layout helpers (runtime attributes that set per-device constants) must not be removed.

## 1 — Decide: is a scroll view needed?

Read the whole screen first (VC, XIB/storyboard scene, base class, subclass overrides).

**Needed** if ANY:
- In-between content height (fixed heights + intrinsic text + spacing) exceeds landscape height
  (≈ 320–390pt minus safe area minus pinned controls)
- The screen has a text input and content could sit under the keyboard
- Content can exceed the screen at large Dynamic Type sizes
- The screen is a **page hosted inside another controller** and has an editable field — always
  needed (see 5.4); the host's chrome and unknown keyboard state make fitting unpredictable

**Not needed**: already a scroll view; a short dialog that fits in landscape with the keyboard up;
content already flexible and nothing clips. State the reason; skip sections 3–5.

### 1.1 Table / collection view controllers
A `UITableView`/`UICollectionView` *is* the scroll surface — fix landscape **through it**, don't wrap it:
- Check what sits OUTSIDE it (header image, title, fixed containers, buttons) and whether the list
  gets usable height in landscape. Fix by moving non-pinned content into `tableHeaderView`/
  `tableFooterView` (or a collection header/footer/section), or by constraining the list between the
  pinned elements and the safe area so it isn't squeezed to ~0pt.
- Sides on the safe area; `contentInsetAdjustmentBehavior`; bottom `contentInset` for pinned
  bottom buttons/keyboard; self-sizing cells (`automaticDimension`).
- Layouts sized from portrait width must follow rotation: invalidate in
  `viewWillTransition(to:with:)`/`viewDidLayoutSubviews` and recompute item size/columns.
- **Ask whether an outer scroll view is wanted.** State findings + recommendation. Default **no** —
  nesting breaks cell reuse and gives conflicting scrolling.
- A small fixed-height, non-scrolling list inside a longer static form (`isScrollEnabled = false`)
  is not a scroll surface: treat the screen as static (sections 2–3).

**Scroll view already present?** Don't rebuild. Run sections 2–6 as an *audit*, fix only gaps
(typical: side constraints on superview not safe area, no outlet, flat VoiceOver array, decorative
image not hidden in landscape, no keyboard handling).

## 2 — Classify every element

| Group | Examples | Ends up |
|---|---|---|
| Pinned top | back, close (X), nav-style header | outside, anchored to safe-area top |
| Scrollable content | title, subtitle, labels, fields, selection rows, terms text, informational images | inside scroll view |
| Pinned bottom | Continue/Submit/Next, emergency/secondary actions | outside, anchored to safe area/bottom |
| Background / decorative | illustrations, background art | outside, bottom of z-order, decorative |

- **Action button mid-flow in portrait** (e.g. Continue right under a field): ask — pin at bottom
  (default; its portrait position changes) or keep inside the scroll view (portrait unchanged;
  keyboard handling must scroll it into view).
- **Old whole-view keyboard shift** (`view.frame.origin.y = …`): replace with section 5; it pushes
  pinned top controls off-screen in landscape.
- **Dropped device-specific constants:** when a constraint referencing an outside element (with a
  per-device override) must be re-expressed relative to a sibling inside the content view, the
  override can't carry over. Re-express with the same portrait result and tell the user which was dropped.

Checklist: every element in exactly one group; no actionable control or background image inside the scroll view.

## 3 — Build the scroll view

### 3.1 Structure
```
view
 ├─ background/decorative image(s)      (outside)
 ├─ scrollView                          (top anchor → bottom anchor)
 │    └─ contentView
 │         └─ stackView (or original item constraints)
 ├─ top controls                        (outside)
 └─ bottom controls                     (outside)
```
- `contentView` top/bottom/leading/trailing = `scrollView.contentLayoutGuide`;
  `contentView.width` = `scrollView.frameLayoutGuide.width`. **Never pin contentView to the scroll
  view's own edges** — it silently yields an ambiguous content size. (Interface Builder shows both
  guides as rows under the selected scroll view; drag constraints to those.)
- Storyboard/XIB screens: add `scrollView`/`contentView` in the file and expose via `@IBOutlet` —
  don't recreate in code. Code-only screens: create programmatically with the same guide rules.

### 3.2 Give the scroll view a determinate height ⚠️ most common mistake
A scroll view has **no intrinsic height**; constrain it fully or the layout is ambiguous and
leftover space goes to a neighbour (e.g. a bottom button stretching to ~128pt).
- Chain top → bottom: top anchor → scroll view → pinned-bottom element → screen bottom, each link
  an equality or clear preference.
- If pinned-bottom elements are linked only by `>=`/`<=` (typical when a keyboard helper owns it),
  add a lower-priority (e.g. 750) equality so position is determinate while the inequality stays authoritative.
- Remove stale `ambiguous="YES"` flags once fixed.
- **Scroll bottom on the safe area with a growable pinned label below** (Dynamic Type): safe-area
  equality priority 750 + required `pinnedLabel.top >= scrollView.bottom + 8`.
- **Transient overlays** (error/toast banners) stay outside and overlay the scroll view; note in
  the summary that in landscape they can cover content while shown.

### 3.2b No top control (plain top-aligned form)
- scroll: top = `safeArea.top`, leading/trailing = safe area, bottom = pinned-bottom top − original min gap (equality).
- Keep the original top offset *inside* the content view (`firstItem.top = contentView.top + <original>`).
- Re-parent constraints: between moved items → into content view; those that referenced safe
  area/superview edges become offsets from `contentView.leading/trailing` with same constants. Add
  `contentView.bottom = lastItem.bottom + 16`.
- Z-order: decorative image, then scroll view, then pinned-bottom control.

### 3.3 Width of items in a stack view
A vertical stack with `alignment = top/leading` does **not** stretch arranged views; views without
intrinsic width (plain containers, text views) get ambiguous width and multi-line labels won't
wrap. Use `alignment = fill`, or keep alignment and add `item.width == stackView.width` per
full-width item. Deliberately fixed-size items (an 80×80 logo) keep their size.

### 3.4 Safe area on the sides
Pinned controls and the scroll view use `safeArea.leading/trailing`, not the superview edges, or
they slide under the notch/rounded corners in landscape. Keep original constants.

Checklist: structure per 3.1 · guides used · clear backgrounds · determinate height, no stale
`ambiguous` · widths defined · safe-area sides · nothing resized · outlets wired.

## 4 — Decorative / background images & layers

- Keep outside the scroll view, `makeDecorative()`. If it overlaps content in landscape, hide it:
  ```swift
  override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      backgroundImageView.isHidden = view.bounds.width > view.bounds.height
  }
  ```
- **A `CALayer` (e.g. `CAGradientLayer`) doesn't take part in Auto Layout.** A frame set once from
  `view.bounds` in `viewDidLoad` is stale after rotation. Keep a reference and re-fit:
  ```swift
  private var gradientLayer: CAGradientLayer?
  override func viewDidLayoutSubviews() {
      super.viewDidLayoutSubviews()
      if let g = gradientLayer, g.frame != view.bounds {
          CATransaction.begin(); CATransaction.setDisableActions(true)
          g.frame = view.bounds
          CATransaction.commit()
      }
  }
  ```
  `viewDidLayoutSubviews` covers rotation, split-screen and Dynamic Type resizes together — don't
  hook `viewWillTransition` for this. Put it in the shared base class if the layer is created
  there. Same for shadow paths and `CAShapeLayer` masks built from `bounds`.

## 5 — Keyboard handling (only if editable fields)

Goal: the field being edited, and what is typed, is always visible.

### 5.1 Inspect what exists first
Check base classes/storyboards for existing keyboard behavior. A constraint subclass that sets
`constant = offset + keyboardHeight` lifts by the **full** keyboard height (gap above the
keyboard; collapses the scroll view in landscape where keyboard ≈ 200pt vs ≈ 180pt of scroll area).

### 5.2 Pattern (screen with a pinned bottom button)
- Don't change the shared constraint class. In the screen, make it a plain constraint, add an
  `@IBOutlet` for it plus `scrollView`, and override the keyboard methods:
  - **Portrait:** lift the pinned bottom button only enough to sit a small gap (e.g. 16pt) above
    the keyboard. Compute from the control's **resting** position (not current frame) so repeated
    notifications are idempotent.
  - **Landscape:** don't lift. Set scroll view bottom `contentInset` and
    `verticalScrollIndicatorInsets` to the part covered by the keyboard, then `scrollRectToVisible`
    the editing field's container once the animation ends.
  - Animate with the keyboard's duration; restore constants/insets in `keyboardWillHide` (call `super`).
  - `view.endEditing(true)` in `viewWillTransition(to:with:)` — the lift was computed for one
    orientation; dismiss rather than leave it stale.

### 5.2b No pinned bottom button (OTP/code entry)
Use the inset half in **both** orientations: on show set bottom inset to
`max(0, scrollView.frame.maxY - keyboardTop)` and `scrollRectToVisible` the field (inflated ~16pt);
reset on hide. Fields in one row share a scroll position — no extra scrolling between them.

### 5.3 Dynamic-height pinned button
A bottom button 58pt normally that grows with text: height `= 58` at **priority 749** (not `>=`,
which lets leftover space stretch it); title uses the Dynamic Type helper with vertical content
insets so its intrinsic height (compression resistance 750) outranks 749 only when text is large.

### 5.4 Page hosted inside another controller (page VC / container)
- **A scroll view is required whenever the page has an editable field**, even if content would fit.
- **Scroll view first, host second.** Inset its bottom by the keyboard overlap and scroll the field
  above the keyboard (don't scroll so far that the field's top leaves the scroll view's top; respect
  min/max offset). Only if scrolling can't suffice, raise the host's view by exactly the remaining
  overlap via a transform (Auto Layout untouched). Restore everything on `keyboardWillHide` and `viewWillDisappear`.
- **Compute everything at runtime in window coordinates** — never hard-code heights:
  - keyboard top: `keyboardFrameEndUserInfoKey` converted to window coordinates
  - field and scroll rects: `view.convert(view.bounds, to: window)`, plus any host shift already
    applied so they are resting positions (idempotent)
  - `limit = keyboardTop − gap`; scroll `d = clamp(field.maxY − limit, 0 … min(field.minY − scroll.minY, maxOffset − offset))`
  - host shift `s = max(0, field.maxY − d − limit)`; apply `contentOffset += d` and the transform in one animation block
  - recompute on keyboard show, focus change to another field (`textFieldDidBeginEditing`), and rotation

Checklist: existing keyboard behavior inspected · shared constraint class untouched · portrait gap
small · landscape nothing collapses, field visible via insets · restored on hide · dismissed on rotation.

## 6 — VoiceOver order with a scroll view

The scroll view is a **container** in the screen's array; its contents are listed separately:
```swift
view.accessibilityElements = [
    closeButton as Any,        // pinned top (if visible)
    scrollView as Any,         // container
    continueButton as Any      // pinned bottom
]
scrollView.accessibilityElements = [logo as Any, titleLabel as Any, subtitleLabel as Any, field as Any]
```
- Cast every element `as Any` (array is `[Any]?`; mixed outlet types fail to compile otherwise).
- Top-to-bottom visual order; pinned-top first, pinned-bottom last. Rebuild both arrays when visibility changes.
- Moved elements keep their accessibility wiring; only the container changes.
- Return-focus restoration targets (see `accessibility-elements.md`) must be in one of the arrays.
- Decorative images are in neither array.

## 7 — Per-screen order
1. Read screen, record the §1 decision · 2. Classify · 3. Build/skip scroll view · 4. Decorative &
layers · 5. Keyboard · 6. VoiceOver order · 7. Verify.

## 8 — Verification

**Hand-edited storyboard/XIB?** Ids must be unique across the **whole file** (a duplicate anywhere
makes Xcode report it "not valid"). Use fresh random ids (`xxx-xx-xxx`), never reuse another scene's, then:
```bash
xcrun ibtool --errors --warnings <File>.storyboard   # must print empty errors/warnings
```
and check no `firstItem/secondItem/destination` points at a missing id.

Smallest supported iPhone + a notched iPhone, portrait and landscape:
- [ ] Builds; no red/orange constraint warnings in the XIB/storyboard
- [ ] No unsatisfiable-constraint logs at runtime, including keyboard up
- [ ] Scrolls fully to the last item in landscape
- [ ] Pinned controls always visible and clear of notch/corners
- [ ] Keyboard up (portrait): bottom button just above it; (landscape): editing field visible, nothing collapses
- [ ] Rotating with keyboard open leaves no stale layout
- [ ] Largest Dynamic Type: scrolls, nothing clipped; pinned button grows if specified
- [ ] VoiceOver order matches visual order; scroll contents reachable; decorative skipped
- [ ] Moved items identical in portrait

## 9 — Self-sizing sheets and popups

A presented sheet/popup with a **hard-coded height** (a constant per layout) clips when the content gets
taller (redesign, larger text, extra rows). Replace the constant with four parts:
1. **Fitted height:** `contentView.systemLayoutSizeFitting(CGSize(width: sheetWidth, height: UIView.layoutFittingCompressedSize.height), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height`,
   measured at the real width after the fonts are set.
2. **Plus the bottom safe-area inset** (home indicator), so the last control isn't under it.
3. **Capped to the screen** (available height minus top safe area/margin).
4. **Scroll fallback:** when the fitted height exceeds the cap, the content lives in a `UIScrollView` (ask first,
   rule 1 unless the user asked to fix clipping) so everything stays reachable.
Recompute on a content-size-category change and rotation. Note: a **hidden view in a plain (non-stack) layout
still reserves its space**; collapse its constraints or use a stack view, or the fitted height is too tall.

## Known cases not yet covered (propose a rule when you hit one)
Code-only screens · presented dialogs/bottom sheets in landscape · multiple fields in different
rows (next/previous) · rotating with keyboard open when dismissal loses input (consider a
keyboard-frame-change observer) · nav-bar screens where the back button is a nav item.
