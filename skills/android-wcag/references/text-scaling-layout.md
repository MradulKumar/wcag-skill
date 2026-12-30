# Font Scale & Self-Sizing Layout — WCAG 1.4.4, 1.4.10, 1.4.12

Text in `sp` (see `checklist.md`) is not enough: the layout must **grow** with it. Use this when text
clips, truncates, overlaps or keeps an old height at 1.3x–2.0x. Adding a scroll container is a
structural change; don't do it from here (§F).

Rule of thumb: **the text decides the height; constraints give it room.** Never the reverse.

## A — Layouts that let text grow

1. **No fixed height on text.** `layout_height="48dp"` → `wrap_content` + `minHeight`; Compose
   `Modifier.height(x)` → `heightIn(min = x)`. Give each row vertical padding so the parent can grow.
   Remove arbitrary caps (`heightIn(max = …)`, a fixed container height). Fixed sizes are for icons only. Also check that an `android:minHeight` isn't ignored because the parent fixes or caps the height.
2. **No equal-height links between rows** (equal weights across rows, `IntrinsicSize` used to match
   rows that can wrap): one wrapping row would stretch the rest. Give each row its own minimum.
3. **No equal distribution of items that can wrap:** weights of 1 on text items, `SpaceEvenly`,
   `layout_weight` on wrapping labels. Use `wrap_content`/`FlowRow`, and weights only where text can't wrap.
4. **Fixed-size icon beside a label:** don't constrain the next view both to the icon's bottom and to
   the label's bottom (ConstraintLayout fights when the label wraps taller). Use a `Barrier` over the
   text (and icon) or drive from the text; align the icon to the label's top.
5. **Fixed-width title column:** `layout_width="120dp"` → `wrap_content` with a minimum and a maximum of about
   45% of the row (`layout_constraintWidth_percent`/`constrainedWidth`, Compose `widthIn(min=…)` with a
   capped weight), so titles wrap by words instead of crushing the value.
6. **Label plus input on one line:** label gets a capped fraction of the row, input fills the rest
   with a minimum height, the row is as tall as the taller one. Don't stack them unless font scale forces it (§B).
7. **Short trailing labels** ("%", a unit): `wrap_content`, no weight, `maxLines=1`, `minWidth`, vertical padding, no ellipsis, no autosize.
8. **Don't shrink body text:** remove `autoSizeTextType`/Compose auto-size from body text, and
   `maxLines`+ellipsis on essential content; shrinking is not growing. (Exception: toolbar titles, §C13.)

## B — Switching layout at large sizes

Threshold: `resources.configuration.fontScale >= 1.3f` (Compose `LocalDensity.current.fontScale`) as a
starting guess, or switch when measured widths no longer fit. Re-evaluate on configuration change and
from layout/measure. There is no font-scale resource qualifier.

9. **Option groups** (radio/checkbox/chips side by side) → one per line past the threshold.
   Views: change `LinearLayout.orientation`, or use a ConstraintLayout `Flow` with wrapping.
   Compose: `FlowRow`/`FlowColumn`, or `if (fontScale >= x) Column else Row`.
   Manual constraint sets: keep two sets, guard with a stored mode flag so it toggles only when the mode
   *changes* (no loop through layout).
10. **Single button wraps to two lines:** at large sizes stretch its container to full width.
11. **Title + value rows at large sizes:** title above value, value full width. Value/unit labels
    unlimited lines; titles give up width first (title weight 1 / `fill = false`, value weight 0).
12. **Buttons:** unlimited lines (`maxLines` large / `Int.MAX_VALUE`, no ellipsis), `minHeight`
    48dp, vertical padding so wrapped titles don't clip. `MaterialButton` insets (`insetTop`/`insetBottom`)
    shrink the drawn box: account for them. Compose: `Modifier.heightIn(min = 48.dp)`, `contentPadding`.

## C — Re-measuring when font scale changes

A font-scale change is a configuration change: the Activity recreates unless the manifest declares
`configChanges="fontScale"`. If it does, you own re-layout in `onConfigurationChanged`.

13. **Toolbar/title views** can't grow the bar: single line, `autoSizeTextType="uniform"` with a sensible
    `autoSizeMinTextSize` (Compose: a size-capped title or a collapsing bar that can grow), heading semantics.
14. **Self-sizing hosts** (a view inside an expanded section, `AndroidView`, a RecyclerView item): after a
    scale change call `requestLayout()`/`notifyItemChanged`/`notifyDataSetChanged`; in `AndroidView` use `update`.
15. **One-off computed heights:** delete heights computed once from text size, especially measured before
    layout (width 0) or never refreshed. If needed, measure at the real width and recompute in `onConfigurationChanged`/`onMeasure`.
16. **Sheet heights:** scale with `sp`→px (`TypedValue.applyDimension(COMPLEX_UNIT_SP, …)`, Compose
    `with(LocalDensity.current) { x.sp.toDp() }`), cap at a percentage of the screen (starting guess 90%),
    recompute on configuration change (`peekHeight`, sheet content).
17. **Keyboard offsets:** no hard-coded scroll amounts. Use `WindowInsetsCompat.Type.ime()` (`imePadding()`,
    `adjustResize`), `requestRectangleOnScreen`, Compose `BringIntoViewRequester`.
18. **Custom controls self-size:** measure from their text at the offered width (`onMeasure` with `StaticLayout`
    or child measure; Compose custom `Layout`), `requestLayout()` when width or font scale changes. The host
    gives a minimum (`minHeight`, `heightIn(min)`), never an exact height.

## D — More cases (growth, proportion, scaling rate)

19. **Containers must grow with their last child.** A fixed-height parent, or a ConstraintLayout child with a
    top constraint but no bottom constraint to its parent, stops the parent from growing. Parent
    `wrap_content`; constrain the last child to the parent's bottom
    (`app:layout_constraintBottom_toBottomOf="parent"`, plus `layout_constrainedHeight="true"` if needed).
20. **Weights, percents and ratios break when fixed heights relax.** Symptom: one view becomes very long, or
    one row takes all the space and others collapse. Cause: `layout_weight` in a vertical `LinearLayout`,
    `layout_constraintHeight_percent`, `dimensionRatio`, chain styles combined with `wrap_content`. Use
    `wrap_content` with no weight on vertical rows. Before relaxing heights, check `weightSum`,
    `layout_constraintVertical_weight` and chain styles.
21. **A row squeezed by its parent shows only its first line.** Give the row `minHeight`, make the label's
    `maxLines` unbounded, and use bias/chains that can't compress the row below its text; `ellipsize="none"`
    on labels that must wrap.
22. **Images tied to the row by a ratio grow with it** (`dimensionRatio="1:1"` between an icon and a row that
    grows). Cap the icon (`layout_constraintWidth_max` or a fixed size), center it vertically, and pin the
    text column to the parent, not to the icon.
23. **Percent or bias-based vertical positions don't adapt.** Flag them as "proportional layout" in the
    report and don't scale their height at the full font rate.
24. **Scale rate matches the content that scales.** A card with an icon and a short title can grow at about
    half the rate; a text-heavy card at the full rate. Read the scale from `resources.configuration.fontScale`
    (Compose `LocalDensity.current.fontScale`). Starting guess, not a rule: confirm with a real render.
25. **Text that doesn't scale.** Symptom: a title, button or badge ignores the system font size. Grep for
    `textSize` in dp, `COMPLEX_UNIT_PX`, `setTextSize(COMPLEX_UNIT_DIP, …)`, Compose `.dp.value.sp` hacks,
    overrides that ignore `fontScale`, and `autoSizeTextType` used to shrink text. To cap a badge, clamp in
    code for that one view (`min(fontScale, 2f)`); **never cap below 2×** (WCAG 1.4.4), and list every cap in the report.
26. **Labels sized from single-line text** (`paint.measureText`): remove computed widths/heights. Use
    `wrap_content` with padding, unbounded `maxLines`, and `layout_constraintWidth_max` /
    `layout_constraintEnd_toEndOf` with `layout_constrainedWidth="true"` so a long tag wraps.
27. **A text column beside an image pushes the content below it.** `Barrier`
    (`constraint_referenced_ids` = image and text, direction bottom); constrain the next view below the barrier.
28. **A button stretched to the container's bottom swallows spare room.** `wrap_content` height,
    `minHeight="48dp"`, no `match_parent` or bottom-to-bottom pin; allow multi-line text (no `singleLine`).
29. **When space is short, text is squeezed last.** `LinearLayout`: text `layout_weight=0`, let the button
    absorb the loss. `ConstraintLayout`: higher `layout_constraintHeight_min` on the text.
30. **Shared scaling helpers** are fine if additive and named distinctly from subclass members (no clashes).
    Re-apply them when a view is re-inflated or the configuration changes.

## E — Horizontal list inside a vertical list

Cause of trouble: the nested horizontal list reports a height that depends on its items, and measuring it
inside the vertical list is unreliable; row heights also change when the user changes font size.
- Choose the row (and card) height from a few **font-scale groups** read from `resources.configuration.fontScale`.
  Starting groups: ≤ 1.15, ≤ 1.3, ≤ 1.7, above (largest standard scale is 2.0 on recent versions, lower on older ones).
- Each group's height comes from the **tallest content measured in that group** (render the tallest card at
  the group's scale); don't invent values; if you can't measure, mark them `[manual]`.
- Return the **same height** from the outer row and the inner card.
- **Test groups in one direction:** smallest-first with `<=`, or largest-first with `>=`. Mixing the order makes
  a branch unreachable, so the last group never applies.
- Recompute when the scale changes: a font-scale change recreates the Activity by default; if the manifest
  declares `configChanges="fontScale"`, handle `onConfigurationChanged` and call `notifyDataSetChanged()`.
- Compose: a `LazyColumn` row containing a `LazyRow` needs a bounded height: `Modifier.heightIn(min = …)`
  driven by the same groups from `LocalDensity.current.fontScale`.

## F — Layout-file edits, and what not to do

- **Parse every edited XML as XML** (`xmllint --noout <file>`); check no duplicate `android:id` in a layout.
- Give each new view/constraint a **unique, readable `android:id`** (`@+id/<screen>_<role>`).
- **Stale suppressions:** don't remove `tools:ignore`, `@SuppressLint` or lint-baseline entries for accessibility
  checks (`ContentDescription`, `LabelFor`, `ClickableViewAccessibility`, touch target) silently; list them for the user.
- **Adding a scroll container is structural** (ask first). Without doing it, **list the screens that will
  overflow at the largest font scale**, including content hidden behind a bottom bar or the keyboard.

## Checklist

- [ ] No fixed height on text; rows own padding; no equal-height links between rows
- [ ] Wrapping items not equally distributed; title columns min + ~45% max
- [ ] Option groups and title/value rows switch layout past the threshold, state-guarded
- [ ] Buttons wrap, ≥ 48dp, padded; body text not auto-shrunk
- [ ] Toolbar title scales; hosts re-measure; no one-off computed heights; keyboard via insets
- [ ] XML parses, ids unique, stale suppressions and overflow screens reported
