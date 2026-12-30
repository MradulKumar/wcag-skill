# Android fix patterns (Compose and Views)

Concrete fixes for the findings in `checklist.md`. Match the project's existing style first
(Compose vs Views, string resources, helper functions). User-facing strings come from
`strings.xml` / `stringResource(...)`, never literals (examples use resource ids for brevity).
Check API availability against the project's Compose / AndroidX versions before using a modifier.

Use this file for the **smallest change that fixes the finding**. A one-element fix touches that
element (or the screen's existing a11y setup); don't introduce a base class, delegate layer or
helper just to host it. **Read the project's own a11y helpers first:** equivalents differ on `null`
(`contentDescription = null` clears; a helper may keep the old value instead).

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
- **Headings carry only their title:** `heading()` with no `stateDescription`, no position, and no
  `contentDescription` equal to the visible text (it reads twice).
- `clearAndSetSemantics { contentDescription = "…" }` replaces all child semantics; use it for a row whose summary is better than its parts. The visible text must stay inside the spoken text (Label in Name).
- To hide something from TalkBack in Compose: `Modifier.clearAndSetSemantics {}` (or `invisibleToUser()` where available).
- **Title and value read as one element:** a container with `importantForAccessibility="yes"` and a
  `contentDescription` (or an accessibility delegate) of "title: value", children `importantForAccessibility="no"`
  (build the text from the live strings, rebuild on change). Compose: `Modifier.semantics(mergeDescendants = true)`.
  A label beside an input uses `android:labelFor` or `TextInputLayout`'s label instead (§12).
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
- Voice Access: remove placeholder visible text such as the layout editor's default "Button"; a
  button with no visible text still needs a `contentDescription`. Android has no alternate-spoken-names
  API: put the word users will most likely say first in the name.
- Gesture handled in an `OnTouchListener`/`GestureDetector` is invisible to TalkBack's double-tap
  (it sends `ACTION_CLICK`): provide an `OnClickListener`/`clickable` or an accessibility action.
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
- **Resolved colors don't follow theme changes.** `GradientDrawable.setStroke`, shadows, `Paint`s in custom
  views, and `ContextCompat.getColor(applicationContext, …)` resolve once (and the application context
  ignores night mode). Resolve from the view's context/theme attribute inside one `applyColors()`
  and re-run it on `uiMode` change; in Compose don't `remember` a resolved color without keys.
- **No stored color constants** (`val` in a singleton/companion, a `lateinit` resolved at init): compute at use.
- **State colors** (error, success, selected, invalid): store the *state*; `applyColors()` re-applies the
  current state's colors. Normal-theme values stay exactly as they were.

## 10 — Position in a group ("x of y") (WCAG 1.3.1, 4.1.2)

Native lists, `RadioGroup`, `TabLayout` and Compose `selectableGroup()` + `Role.RadioButton` already
report position; don't add it there. For chips, checkboxes and custom groups:
- **Semantics first:** Compose `collectionInfo = CollectionInfo(rowCount, columnCount)` on the container and
  `collectionItemInfo = CollectionItemInfo(rowIndex, 1, columnIndex, 1)` on items; Views via an
  accessibility delegate (`CollectionInfoCompat`/`CollectionItemInfoCompat`).
- Fall back to a localized format string (`"%1$s, %2$d of %3$d"`, positional args) only if semantics can't express it.
  Reuse an existing key.
- **Stable order:** index by an explicit list or a sort key, never layout child order.
- Count only members that take part; recompute when the set changes.
- **State separate from position:** `selected`/`Role`/`stateDescription`, never baked into the name.
- **A component that rebuilds its own description** (`onBindViewHolder`, recomposition, a `bind()`)
  overwrites a position set from outside: pass the position in as state/parameter and compose the
  description inside that rebuild.
- Radio/segmented: "Double tap to select" comes from the click label (`Modifier.clickable(onClickLabel = …)`,
  `ViewCompat.replaceAccessibilityAction`), built from localized parts; selected state from `selected`.

## 11 — One row, info plus action

One node with the action as a custom action, instead of two stops:
```kotlin
Row(Modifier.semantics(mergeDescendants = true) {
    if (canAdd) customActions = listOf(CustomAccessibilityAction(addLabel) { if (canAdd) { onAdd(); true } else false })
}) { Text(title); IconButton(onClick = onAdd, enabled = canAdd, modifier = Modifier.clearAndSetSemantics {}) { … } }
```
- Hide the old control from TalkBack (`clearAndSetSemantics {}` / `importantForAccessibility="no"`), keep it for touch.
- Guard the disabled state: no action offered, handler returns `false`. Rebuild at every bind.
- Rows driven by a touch/gesture listener have no click to call: add an `OnClickListener`/`clickable` or
  override the accessibility click so double-tap activates it; custom actions are for the *secondary* actions.

## 12 — Form field labels (WCAG 1.3.1, 2.5.3, 3.3.2, 4.1.2)

- **Name vs value:** the name says what the field *is*; the text/`stateDescription` says what it *holds*.
  Never put the value in `contentDescription` of an editable field (`EditableContentDescCheck`).
- **Sibling visible label:** Views `labelFor` (or `TextInputLayout`), Compose `label =` on the field; hide the
  sibling label from TalkBack only if the field now speaks it.
- **Dropdowns/pickers:** `Role.DropdownList`/`Button`, name = field name, current selection as the value.
- **Free-text/notes fields:** a **persistent visible label**; a hint/placeholder disappears and isn't a label.
- **Checkbox/radio groups:** group title as a heading; each option's text as its name; state and position per §10.
- Errors per §3, next to the field.

## 13 — Custom views and holders with shared setup

For custom views/ViewHolders: put overridable `applyAccessibility()`, `applyColors()`, `applyFonts()`
hooks in the base class once. Register configuration/accessibility listeners (`AccessibilityManager`
state listeners, `ComponentCallbacks`) **idempotently** in `onAttachedToWindow` and remove them in
`onDetachedFromWindow`; subclasses call the hooks from their `init`/`bind`. A font-scale or `uiMode`
change re-runs them.
- **No duplicate observers:** if a base class already registers one, subclasses don't (colors would apply twice).
- **Dynamic subviews** (rows/checkboxes built from model data) get fonts, colors and accessibility applied
  *after* they are built; the building code calls the setup again at its end.
- No private subclass method may share a name with a base-class hook.

## 14 — Targets, useless controls, availability

- **Checkbox captions are tappable** with a hit area ≥ 48dp (`Modifier.toggleable` on the row, or caption
  forwarding to the control). Don't add listeners in `onResume`/`onStart` with `addXListener`-style calls
  (they accumulate and can toggle twice): set once, or use idempotent setters (`setOnClickListener`).
- **Transparent overlay over a row:** move the click to the row itself, give the row the combined label and
  `Role.Button`, and hide the overlay from TalkBack (`importantForAccessibility="no"` / `clearAndSetSemantics {}`).
- **Useless controls:** a full-size transparent clickable with an empty handler → remove it, or
  `importantForAccessibility="no"` / `clearAndSetSemantics {}`; decorative images `contentDescription = null`.
- **Announce availability:** when a control becomes available ("send again" after a timer), announce on the
  disabled → enabled transition only, preferably via a polite live region or `stateDescription` change;
  `announceForAccessibility` for one-offs (check its deprecation against the project's target API).
- **Sliders:** one adjustable node: Compose `progressBarRangeInfo` + `setProgress`; Views
  `AccessibilityNodeInfo.RangeInfo` + `ACTION_SET_PROGRESS`/scroll actions; `stateDescription` for the value;
  min/max in the hint; no change when read-only/disabled. The host sets the name.

## 15 — Strings

All accessibility strings and error messages come from resources (never literals). Use the project's
prefix (default `a11y_<screen>_<element>_<label|hint|state>`), including error messages. Which `values-xx`
folders receive them is the **language policy** (designated languages or all) from `.android-wcag.md`;
if missing, ask. Android silently falls back to the default language for a missing translation, so a missing
copy is not a visible failure. Search existing strings before adding; append, don't reorder.

## 16 — Keyboard, IME and error focus

- Every `EditText`/field sets `inputType` and an IME action: `imeOptions="actionNext"` between fields,
  `actionDone` on the last. Multi-line fields need an explicit way to close the keyboard (a visible Done
  control or an IME action); handle `onEditorAction` to clear focus.
- **Focus the error after the keyboard closes** only when TalkBack is on
  (`AccessibilityManager.isTouchExplorationEnabled`), only if the field was edited and that same field has
  the error. Send `sendAccessibilityEvent(TYPE_VIEW_FOCUSED)` (or a polite announcement) on the error view
  after a short delay; set `accessibilityLiveRegion` on the error so later text changes are announced.
