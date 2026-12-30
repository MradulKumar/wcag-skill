# Testing & Verification

What each tool can and cannot prove. Use it to fill in the **Validation** field of an audit finding
and to decide what is `[manual]` in the report (SKILL.md rule 6).

## 0 — Static-only tier (when the agent can't build or run VoiceOver)

Use when the project forbids building/running from the agent, or no device is available. Report it
as "Static", never as a pass for behavior. Run what applies:

- Every string passed to `makeButton`/`setAccessibility`/`announce*` is a localized key (grep the call sites).
- Every new key exists in the base strings file and counts match across in-scope languages
  (`accessibility-elements.md` §4 sync check); keys are not duplicated.
- Every new `@IBOutlet` has a `<outlet>` connection, and edited interface files parse: `xmllint --noout <file>`.
- Every edited xib/storyboard parses (`xmllint --noout`), has no duplicate constraint `id`s, and any
  stale `ambiguous="YES"` flag is listed for the user to confirm in the editor.
- No `private` method in a subclass collides with a base-class hook (`setupFonts`, `setupAccessibility`,
  `applyContrastColors`, register/deregister): grep the base chain.
- Every localization key *used* in code exists in the strings files (extract `ax_[a-z0-9_]+` from the
  changed files and grep each).
- No `accessibilityConfiguration` label remains on dynamic-text elements.
- Every `accessibilityElements` entry is declared and cast `as Any`.
- For any shared component edited: list its callers (`grep -rn <TypeName>`) and say which were not checked.

- List every **focus target** you added or changed (`screenChanged`/`layoutChanged` posts and their argument
  views) so the user can confirm each lands on a device.

**Hand-off checklist for the user** (everything the agent could not prove), per touched screen:
- [ ] VoiceOver readout of each changed element matches the expected string (record it)
- [ ] Swipe order matches visual order; focus lands where intended after open, close and error
- [ ] Group position, custom actions and field label/value read as designed
- [ ] Accessibility Inspector audit shows no new issues
- [ ] Largest Dynamic Type size and landscape: nothing clipped
- [ ] Each language in scope reads its own string, not a raw key

## 1 — Automated: XCUITest accessibility audit (Xcode 15+, iOS 17+)

```swift
func testAccessibilityAudit() throws {
    let app = XCUIApplication(); app.launch()
    // navigate to the screen under test first
    try app.performAccessibilityAudit(for: .all) { issue in
        // Return true to ignore a known, documented issue. Never ignore wholesale.
        issue.element?.identifier == "legacyLogo" && issue.auditType == .sufficientElementDescription
    }
}
```

| Audit type | Catches | Maps to |
|---|---|---|
| `.contrast` | Text/background below ratio | 1.4.3 |
| `.dynamicType` | Fixed fonts that don't scale | 1.4.4 |
| `.textClipped` | Truncated text | 1.4.4, 1.4.10 |
| `.sufficientElementDescription` | Missing label | 1.1.1, 4.1.2 |
| `.hitRegion` | Target smaller than guideline (44pt) | 2.5.8 |
| `.elementDetection` | Visible control not exposed | 4.1.2 |
| `.trait`, `.action`, `.parentChild` | Wrong/missing traits, actions, containment | 4.1.2, 1.3.1 |

Run it once per screen and once with a large content size (see §3). Audits find *missing* or
*suspicious* values; they cannot judge whether a label is meaningful or an order sensible.
A passing audit is "automated checks passed", never "verified".

## 2 — Assertions on specific elements

```swift
XCTAssertEqual(app.buttons["close"].label, "Close")   // localized: compare against the loc value
XCTAssertTrue(app.buttons["submit"].isHittable)
let frame = app.buttons["close"].frame
XCTAssertGreaterThanOrEqual(frame.width, 44); XCTAssertGreaterThanOrEqual(frame.height, 44)
```

Query by `accessibilityIdentifier` (stable, never spoken), assert on `label`/`value`.
Do not use the localized label as the identifier.

Unit-testable without UI: the contrast ratio of color tokens. Compute WCAG relative luminance in a
test and assert ≥ 4.5 for text, ≥ 3 for large text and UI components, for each of the light, dark,
and increased-contrast variants.

## 3 — Launch overrides (simulator, UI tests)

```swift
app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
// also useful: -AppleLanguages "(ar)" for RTL / long strings
```

Check at default, `UICTContentSizeCategoryAccessibilityL`, and `…AccessibilityXXXL`. In the simulator,
Xcode's Environment Overrides toggle Dynamic Type, Increase Contrast, and Bold Text live.

## 4 — Accessibility Inspector (Xcode → Open Developer Tool)

- **Audit** tab: same checks as §1 against a running simulator/device.
- **Inspection** pointer: shows label, value, traits, hint, frame, and focus order of the element under it. Verify what VoiceOver *would* say before touching a device.
- **Color Contrast Calculator**: measure a rendered pair; use it for the **calculated** ratio the audit format requires.
- **Notifications** log: confirms `.announcement` / `.layoutChanged` / `.screenChanged` posts fire.

## 5 — Manual matrix (record each as pass / fail / not run)

| Technology | How | Look for |
|---|---|---|
| VoiceOver | Settings → Accessibility → VoiceOver; swipe through the screen | Every control named once, sensible order, state spoken, errors/dialogs announced, nothing decorative read |
| Dynamic Type | Settings → Display & Brightness → Text Size, plus Accessibility → Larger Text at max | No clipping, no overlap, layout reflows, content scrolls |
| Voice Control | Say "Show names" / "Show numbers", then each control's visible name | Every control selectable by its visible text |
| Switch Control | Item scanning on a real device | Every action reachable; custom actions in the menu |
| Full Keyboard Access | Tab / space through the screen (iPad or hardware keyboard) | Focus visible, order logical, no trap |
| Display settings | Increase Contrast, Reduce Motion, Reduce Transparency, Differentiate Without Color, Bold Text, Smart Invert | See `assistive-tech.md` §5 |
| Orientation | Rotate both ways, with keyboard shown | See `orientation.md` |

The agent cannot run these. Report them as **not verified** unless the user did them and said so.

## 6 — CI

- Add the audit test to the UI-test scheme and run on a fixed simulator and content size; fail on issues, keep an explicit ignore list with reasons.
- Treat a newly ignored issue as a review item, not a green build.
