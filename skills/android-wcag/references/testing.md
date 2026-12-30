# Android testing & verification

What each tool can and cannot prove. Use it for the **Validation** field of a finding and to decide
what is **Manual** or **Not verified** in the report. API names move between releases: confirm them
against the project's library versions before writing test code.

## 0 — Static-only tier (when the agent can't build, lint or run an emulator)

Report it as "Static", never as a pass for behavior. Run what applies:
- Every edited layout/manifest parses (`xmllint --noout`), no duplicate `android:id` in a layout.
- Every `R.string.*` / `@string/*` used in changed files exists in `values/strings.xml`, and new accessibility
  strings exist in each in-scope `values-xx` (counts match; no duplicates).
- No hard-coded user-facing literal passed to `contentDescription`, `stateDescription`, `announceForAccessibility`.
- No private method collides with a base-class hook (`applyAccessibility`, `applyColors`, `applyFonts`).
- For any shared component edited: list its usages (`grep -rn <Name>`) and say which were not checked.
- After a merge or rebase, grep every symbol you added (dimens, styles, extension functions, strings) to confirm it still exists.
- Cheap checks when allowed: `./gradlew lint` and `assembleDebug`, plus the XML parse above. Without them,
  report "static checks only" and name what was not tested: font scales 1.0 / 1.3 / 2.0 and the display-size setting, and the devices used.
- Stale `tools:ignore`/`@SuppressLint`/lint-baseline entries for accessibility checks are listed, not removed.

**Hand-off checklist for the user** (everything the agent could not prove), per touched screen:
- [ ] TalkBack readout of each changed element matches the expected string (record it)
- [ ] Swipe order matches visual order; focus lands correctly after open, close and error
- [ ] Position, custom actions, field name/value and sliders read as designed
- [ ] Accessibility Scanner / ATF shows no new issues
- [ ] Font scale at the largest setting and landscape: nothing clipped
- [ ] Each in-scope language reads its own string; Voice Access reaches every control

## 1 — Automated accessibility checks (ATF)

Compose (`androidx.compose.ui:ui-test-junit4-accessibility`):
```kotlin
@Before fun enable() { composeTestRule.enableAccessibilityChecks() }

@Test fun loginScreen_passesChecks() {
    composeTestRule.setContent { LoginScreen() }
    composeTestRule.onRoot().tryPerformAccessibilityChecks()
}
```

Espresso / Views (`androidx.test.espresso:espresso-accessibility`):
```kotlin
@BeforeClass @JvmStatic fun enableChecks() {
    AccessibilityChecks.enable()
        .setRunChecksFromRootView(true)
        .setSuppressingResultMatcher(
            allOf(matchesCheckNames(`is`("TouchTargetSizeCheck")),
                  matchesViews(withId(R.id.custom_chip)))   // document why next to it
        )
}
```
- Keep the suppression list short and justified. A newly suppressed check is a review item, not a green build.
- Run on a fixed device/emulator profile so results are repeatable.
- Accessibility Scanner (Play Store app) on each screen for a quick sweep; same checks, on real rendering.

## 2 — Targeted Compose assertions

```kotlin
composeTestRule.onNodeWithContentDescription(deleteLabel).assertExists().assertHasClickAction()

composeTestRule.onNodeWithText(title)
    .assert(SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading))

composeTestRule.onNodeWithContentDescription(addLabel)
    .assertTouchHeightIsAtLeast(48.dp).assertTouchWidthIsAtLeast(48.dp)
```
Compare against the string resource, not a literal, so localized builds don't break.
Use these as regression tests for a fix you just made; they prove the semantics exist, not that they are good.

## 3 — Font scale

- `@Preview(fontScale = 1.0f / 1.5f / 2.0f)` for review, or a screenshot test per scale.
- Device: Settings → Display → Font size (and Display size). Android 14+ scales nonlinearly up to 200%.
- Compose test:
```kotlin
CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, fontScale = 2f)) { Screen() }
```
- Look for clipped, overlapping or truncated text, buttons that no longer fit, and hidden controls.

## 4 — Contrast unit test

Compute WCAG relative luminance for each foreground/background token pair and assert 4.5 (text),
3.0 (large text, icons, component boundaries), for light and dark. Pairs come from the project's
theme; don't invent them. Over images or gradients, measure at the text bounds; automated tools only warn there.

## 5 — Manual matrix (record pass / fail / not run)

| Configuration | How | Look for |
|---|---|---|
| TalkBack | Settings → Accessibility → TalkBack; swipe right through the screen | Every control named once, sensible order, role and state spoken, dialogs/errors announced, decorative content skipped |
| TalkBack via ADB (emulator) | `adb shell settings put secure enabled_accessibility_services com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService` | Same as above, scripted |
| Font scale | Largest font and display size | No clipping or overlap |
| Voice Access | Say "show labels" / "show numbers", then a control's visible name | Every control selectable by its visible text |
| Switch Access | Auto or step scanning | Every action reachable; custom actions in the menu |
| Keyboard / D-pad | Hardware keyboard Tab, arrows, Enter | Focus visible, order logical, no trap |
| Dark theme / high-contrast text | System toggles | Contrast and states hold |
| Remove animations | Accessibility setting | Motion replaced or stopped |
| Orientation | Rotate with keyboard shown | Nothing clipped, input still visible |

The agent cannot run these. Report them **Not verified** unless the user did and said so.

## 6 — CI

- Run the ATF-enabled UI tests (Compose and Espresso) on every PR.
- Treat a new suppression or `@Ignore` on an accessibility test as a review item.
- A green run is "automated checks passed", never "verified": labels, order and real TalkBack behavior stay Manual.
