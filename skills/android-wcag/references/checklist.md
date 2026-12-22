# Android checklist (Compose and Views)

Status: **scaffold** — derived from the audit specification and the check set of Google's
[Accessibility Test Framework for Android](https://github.com/google/Accessibility-Test-Framework-for-Android)
(ATF), not yet field-tested on a real app. Extract real values from the project; never invent
colors, sizes or names.

ATF is the engine behind Accessibility Scanner and Espresso/Compose accessibility checks. Its checks
are listed below as **ATF:** so a finding can be reproduced by the tool the team already runs.
ATF checks are heuristics: they find missing or suspicious text, not whether the text is *right*.

## Color & contrast — WCAG 1.4.1, 1.4.3, 1.4.11

- **Find:** `Color.kt`, `colors.xml`, `themes.xml`, Material 3 `ColorScheme`, dynamic color / tonal palettes, light and dark themes.
- **Ratios:** normal text 4.5:1, large text 3:1, meaningful UI boundaries and icons 3:1.
- **States, checked separately:** default, pressed, focused, selected, disabled, error, success; light and dark.
- **Also:** color-only information, placeholder contrast, text over images or gradients, overlays, behavior when the system theme changes.
- **ATF:** `TextContrastCheck`, `ImageContrastCheck` (icons, 3:1). They need opaque foreground and background; over gradients or images they fall back to a screenshot heuristic and can only warn. Treat those as **Manual**.
- **Report:** original color, suggested replacement, calculated ratio, affected components, shared-token change needed (yes/no).

## Typography & font scaling — WCAG 1.4.4, 1.4.10, 1.4.12

- **Find:** `sp` vs `dp` for text, Compose `Typography`, XML `textSize`, fixed-height containers, `maxLines` / ellipsis on essential content, custom fonts.
- **Units:** text in `sp` only. Text sized in `dp` or `px` ignores the user's font scale (ATF `TextSizeCheck` flags non-`sp` text, and separately toolbar titles in `dip` and dialog titles / tabs in `px`).
- **Fixed containers:** a `TextView` with fixed `layout_width`/`layout_height`, or a fixed-size parent, holding scalable text will clip when scaled (ATF flags fixed width, fixed height, both, and fixed-size view groups). Use `wrap_content` / `minHeight`, not exact heights.
- **Test at:** default, 1.3x, 1.5x, 2.0x, and the largest scale the device allows. Android scaling can be nonlinear.
- **Check:** no clipped or overlapping text, buttons and inputs grow with text, wrapping works, nothing essential is truncated. Layout rules: `text-scaling-layout.md`.

## Screen reader (TalkBack) — WCAG 1.1.1, 1.3.1, 1.3.2, 2.4.3, 2.4.4, 4.1.2, 4.1.3

- **Compose:** `Modifier.semantics`, `clearAndSetSemantics`, `contentDescription`, `stateDescription`, `Role`, `liveRegion`, custom actions, `traversalIndex`.
- **Views:** `contentDescription`, `importantForAccessibility`, `labelFor`, `accessibilityTraversalBefore/After`, `AccessibilityNodeInfo`, `ViewCompat.setAccessibilityDelegate`, `announceForAccessibility`.
- **Check:** every control has a name, role and state; decorative images are hidden; related items are grouped; reading and focus order is logical; dialogs move focus and announce; errors and dynamic content are announced.
- Don't add `contentDescription` where the visible text already gives the right name.

Concrete failure patterns (most map to an ATF check):

| Pattern | Fix | ATF |
|---|---|---|
| Focusable/clickable view with no speakable text (icon button, `ImageView`, custom view) | Add `contentDescription` / semantics text; if decorative, `importantForAccessibility="no"` / hide from semantics | `SpeakableTextPresentCheck` |
| Description repeats role, state or action: ends in "button", contains "checked", "selected", "tap", "click" | Remove the word. TalkBack already speaks role and state; put state in `stateDescription` / `Role` | `RedundantDescriptionCheck` (English only) |
| `contentDescription` on an editable `EditText` / `TextField` | Remove it: it replaces the typed text for TalkBack. Label via `labelFor`, `hint`, or a visible label | `EditableContentDescCheck` |
| Two views with the same speakable text | Make each unique ("Delete Alice", "Delete Bob"), or merge into one node | `DuplicateSpeakableTextCheck` |
| Two clickable views with identical bounds (e.g. card and inner button) | Collapse to one actionable node (`mergeDescendants`, or `clickable` on the parent only) | `DuplicateClickableBoundsCheck` |
| Text drawn into an image / `SurfaceView` / `Canvas` with no node exposing it | Expose the text via semantics or `contentDescription` | `UnexposedTextCheck` (needs OCR; **Manual** otherwise) |
| `accessibilityTraversalBefore/After` forms a cycle or over-constrains order | Prefer natural order; remove cycles; in Compose use `traversalIndex` sparingly | `TraversalOrderCheck` |
| Link built with `ClickableSpan`, or a `URLSpan` with a null/relative URL (ATF applies this up to API 26) | Use `URLSpan` with an absolute URL, or a real button | `ClickableSpanCheck` |
| Link text like "click here", "learn more", "this page" | Describe the destination (WCAG 2.4.4) | `LinkPurposeUnclearCheck` (English only) |

Per-screen checks beyond the ATF list (fixes in `patterns.md`):
- [ ] Groups (chips, checkboxes, radios, segmented) report position and selected state (§10); position is not overwritten at bind
- [ ] Rows with info plus an action are one node with a custom action, disabled state guarded (§11)
- [ ] Every field has a name distinct from its value; free-text fields keep a persistent visible label (§12)
- [ ] Headings carry only their title: no value, no position, no description equal to the text (§2)
- [ ] Custom views/holders: hooks in the base class, listeners registered once, dynamic subviews set up after build (§13)
- [ ] Checkbox captions tappable ≥ 48dp; no listeners re-added on resume; no empty full-size clickables; availability announced once (§14)
- [ ] Accessibility strings and error messages come from resources, with the project's prefix and language policy (§15)
- [ ] Colors resolved from the view's theme and re-applied on `uiMode` change; no stored color constants (`patterns.md` §9)
- [ ] Layout grows with font scale and switches layout past the threshold (`text-scaling-layout.md`)

ATF's word-based checks only know English. For other locales, review the strings by hand and
mark the finding **Manual**.

## Voice Access & Switch Access — WCAG 2.1.1, 2.5.1, 2.5.3, 2.5.8

- Visible label matches the accessible name (Label in Name); no duplicate names for repeated controls; icon-only buttons are named.
- Custom gestures have a single-pointer alternative (custom accessibility actions); custom controls are clickable and focusable.
- **Touch targets:** 48x48dp minimum (ATF `TouchTargetSizeCheck`). ATF relaxes this to 32dp for targets against a scrollable edge or in an IME container, and accepts a `TouchDelegate` or a clickable ancestor that is large enough. Compose: `minimumInteractiveComponentSize`. The usual fix is padding, not enlarging the visible icon. WCAG 2.5.8 itself only requires 24x24 CSS px, so report 24–47dp as P2/P3 against platform guidance, not as a 2.5.8 failure.
- Passing this list does not prove Voice Access works. Test with the real feature.

## Orientation & layout — WCAG 1.3.4, 1.4.10

- Content works in portrait and landscape; no orientation lock without a reason; scrolling and keyboard insets handled.

## Automated checks and evidence

ATF-backed tools (Accessibility Scanner, Espresso, Compose) and the manual TalkBack / Voice Access /
font-scale matrix are in `testing.md`; fixes are in `patterns.md`. In the report:
- Record every check you suppress, with a reason. Do not blanket-suppress to get green.
- ATF cannot judge whether a label is **meaningful**, whether order is **sensible**, or whether the experience works. Those stay **Manual**.
- A green ATF run is "automated checks passed", never "verified".
- TalkBack, Voice Access and font-scale behavior are **Manual** evidence unless run on a device or emulator.
