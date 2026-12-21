# Font Scale & Self-Sizing Layout — WCAG 1.4.4, 1.4.10, 1.4.12

Text in `sp` (see `checklist.md`) is not enough: the layout must **grow** with it. Use this when text
clips, truncates, overlaps or keeps an old height at 1.3x–2.0x. Adding a scroll container is a
structural change; don't do it from here (§D).

Rule of thumb: **the text decides the height; constraints give it room.** Never the reverse.

## A — Layouts that let text grow

1. **No fixed height on text.** `layout_height="48dp"` → `wrap_content` + `minHeight`; Compose
   `Modifier.height(x)` → `heightIn(min = x)`. Give each row vertical padding so the parent can grow.
   Remove arbitrary caps (`heightIn(max = …)`, a fixed container height).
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

## D — Layout-file edits, and what not to do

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
