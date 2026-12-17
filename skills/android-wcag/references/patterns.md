# Android fix patterns (Compose and Views)

Concrete fixes for the findings in `checklist.md`. Match the project's existing style first
(Compose vs Views, string resources, helper functions). User-facing strings come from
`strings.xml` / `stringResource(...)`, never literals (examples use resource ids for brevity).
Check API availability against the project's Compose / AndroidX versions before using a modifier.

## 1 — Names: content descriptions (WCAG 1.1.1, 4.1.2)

Rules: describe the purpose, not the look ("Delete task", not "red trash can"); never include the
role ("Delete button") or state; use `null` for decorative content; give the name once, never on
both a parent and its child.

```kotlin
// Meaningful icon in a clickable container: the name goes on the Icon, IconButton merges it.
IconButton(onClick = onDelete) { Icon(Icons.Default.Delete, contentDescription = stringResource(R.string.delete_task)) }

// Decorative
Icon(Icons.Default.Circle, contentDescription = null)

// Dynamic
Image(painter, contentDescription = stringResource(R.string.profile_photo_of, user.name))
```

Views:
```xml
<ImageButton android:contentDescription="@string/delete_task" />
<ImageView android:importantForAccessibility="no" />   <!-- decorative -->
```
`android:contentDescription="@null"` also marks decorative; do not use an empty string.

## 2 — Grouping and structure (WCAG 1.3.1, 4.1.2)

```kotlin
// One TalkBack stop for a row, with state and a custom action
Row(
    Modifier
        .semantics(mergeDescendants = true) {
            stateDescription = if (task.done) doneText else todoText
            customActions = listOf(CustomAccessibilityAction(toggleLabel) { onToggle(); true })
        }
        .clickable(onClick = onToggle)
) { Checkbox(checked = task.done, onCheckedChange = null); Text(task.title) }

Text(title, Modifier.semantics { heading() })          // heading navigation
Modifier.semantics { role = Role.Switch }              // custom control: set the Role
```
- `clearAndSetSemantics { contentDescription = "…" }` replaces all child semantics; use it for a row whose summary is better than its parts. The visible text must stay inside the spoken text (Label in Name).
- To hide something from TalkBack in Compose: `Modifier.clearAndSetSemantics {}` (or `invisibleToUser()` where available).
- `Checkbox(onCheckedChange = null)` inside a `clickable` row avoids two actionable nodes (see `DuplicateClickableBoundsCheck`).

Views:
```kotlin
ViewCompat.setAccessibilityHeading(titleView, true)
ViewCompat.setStateDescription(toggle, if (on) onText else offText)
ViewCompat.addAccessibilityAction(row, deleteLabel) { _, _ -> delete(); true }
card.isScreenReaderFocusable = true      // card is one stop; children importantForAccessibility="no"
```

## 3 — Dynamic content and errors (WCAG 3.3.1, 4.1.3)

```kotlin
// Status that updates without taking focus
Text("$count results", Modifier.semantics { liveRegion = LiveRegionMode.Polite })

// Blocking error (Assertive only for errors)
OutlinedTextField(
    value = email, onValueChange = onEmail,
    label = { Text(stringResource(R.string.email)) },          // a visible label, not placeholder only
    isError = error != null,
    supportingText = { error?.let { Text(it) } },
    modifier = Modifier.semantics { error?.let { error(it) } }, // TalkBack reads the field as invalid
)
```
- Validate on blur/submit, not per keystroke: each change would be announced.
- Messages say what is wrong and how to fix it, using the field name ("Enter a valid email, for example name@example.com").
- Views: `view.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE`; for one-off messages `view.announceForAccessibility(msg)`; `TextInputLayout.error` is read automatically.

## 4 — Order and focus (WCAG 2.4.3)

- Default order follows layout; fix the layout before reaching for overrides.
- Compose: `Modifier.semantics { isTraversalGroup = true }` on the container, `traversalIndex = 0f/1f/…` on children (lower first, Compose 1.5+).
- Views: `accessibilityTraversalBefore/After` (watch for cycles, `TraversalOrderCheck`).
- **Dialogs and sheets:** use `AlertDialog`, `Dialog`, `ModalBottomSheet`; they trap focus and announce their title. Custom overlays: `Modifier.semantics { paneTitle = "Filters"; isTraversalGroup = true }`, move focus in with `FocusRequester` in a `LaunchedEffect`, and hide the content behind (`importantForAccessibility="noHideDescendants"` in Views).
- Dismissal always has a visible Close control **and** `BackHandler` / back press. Tap-outside alone is not enough.
- On close, focus returns to the control that opened it.
- Views: `ViewCompat.setAccessibilityPaneTitle(view, title)` for panes that change without an Activity change.

## 5 — Touch targets (WCAG 2.5.8)

```kotlin
IconButton(onClick = onFav) { Icon(Icons.Default.Star, stringResource(R.string.favorite), Modifier.size(24.dp)) } // 48dp box from IconButton
Modifier.minimumInteractiveComponentSize()                      // custom clickable
Modifier.defaultMinSize(minWidth = 48.dp, minHeight = 48.dp)    // fallback
```
Material 3 components already enforce 48dp; check custom `clickable`/`Box`/`Surface` and anywhere
`LocalMinimumInteractiveComponentSize` was overridden. Keep about 8dp between adjacent targets.
Views: size to 48dp with `selectableItemBackgroundBorderless`, or `parent.post { parent.touchDelegate = TouchDelegate(rect, child) }`.

## 6 — Voice Access & Switch Access (WCAG 2.5.1, 2.5.3)

- Voice Access matches the visible text / accessible name: keep the visible label inside the accessible name, short and speakable. An icon-only button with no name can only be reached by number.
- Gesture-only features (swipe to dismiss, drag to reorder, long-press) need `customActions` or a visible button ("Move up", "Move down"):

```kotlin
Modifier.semantics {
    customActions = listOf(
        CustomAccessibilityAction(moveUp)   { move(item, Up);   true },
        CustomAccessibilityAction(moveDown) { move(item, Down); true },
    )
}
```
- Custom views: focusable, clickable, a role, and `AccessibilityDelegate` actions.
- Time-limited UI (snackbars): long enough to reach, or dismissible/recoverable.

## 7 — Font scale (WCAG 1.4.4, 1.4.10)

- Text in `sp` only (`fontSize = 14.sp`, `android:textSize="14sp"`); prefer `MaterialTheme.typography` / `?attr/textAppearance*`.
- No fixed heights on text containers; use `wrap_content`, `heightIn(min = …)`, `minLines`.
- Never clamp `fontScale` globally. Large scales (Android 14+ goes to 200%, nonlinear) must reflow: switch `Row` to `Column` or `FlowRow` when width is tight.
- Preview and test: `@Preview(fontScale = 2f)`, plus a screenshot or UI test at 1.3x and 2.0x.

## 8 — Motion (WCAG 2.2.2, 2.3.3)

Android has no dedicated "reduce motion" API. The "Remove animations" setting sets animation scales to 0,
which apps read as a heuristic:

```kotlin
fun animationsDisabled(c: Context) =
    Settings.Global.getFloat(c.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
```
When true: use `snap()` or a crossfade instead of slide, zoom or parallax; stop autoplaying video, carousels and Lottie, or give a pause control. Essential feedback (progress) stays.

## 9 — Contrast and color (WCAG 1.4.1, 1.4.3, 1.4.11)

- Use theme tokens (`MaterialTheme.colorScheme.onSurface`), not raw `Color(0xFF…)`, then verify pairs; Material tokens help but custom palettes can still fail.
- Never convey state by color only: add an icon, text, or pattern.
- Focus and selection indicators ≥ 3:1 in light and dark themes.
- Verify token pairs in a unit test (see `testing.md`).
