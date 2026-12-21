# Text Scaling & Self-Sizing Layout — WCAG 1.4.4, 1.4.10, 1.4.12

Fonts that scale (`fonts-contrast.md`) are not enough: the layout must **grow** with the text.
Use this when text clips, truncates, overlaps or stays at an old height at larger content sizes.
Adding a scroll view is a structural change and lives in `orientation.md`; do not do it from here (§D).

Rule of thumb: **the text decides the height; constraints give it room.** Never the reverse.

## A — Constraints that let text grow

1. **No fixed height on text.** Change `height == N` on text-bearing views to `height >= N` (same
   constant) and give each row top/bottom padding to its container so the parent can grow. Remove
   arbitrary caps (`height <= 5000`, a fixed container height).
2. **No equal-height links between rows.** Remove `rowA.height == rowB.height`; one row that wraps
   would stretch all the others. Give each row its own `>=` minimum.
3. **Stack distribution:** don't use `fillEqually`/`fillProportionally` on stacks whose items can
   wrap. Use `fill`.
4. **Fixed-size icon beside a label:** don't pin the next view's top both exactly to the icon's
   bottom and at-least to the label's bottom — when the label wraps taller than the icon the two
   conflict. Drive the layout from the text label only; the icon aligns to the label.
5. **Fixed-width title column:** replace `title.width == N` with `width >= N` and
   `width <= ~45% of the row` (starting guess), so titles wrap by words instead of crushing the value.
6. **Label plus input on one line:** the label gets a capped fraction of the row, the input fills
   the rest and keeps a minimum height; the row is as tall as the taller of the two. Don't stack
   them vertically unless the size category forces it (§B).
7. **Trailing short labels** ("%", a unit): hugging and compression resistance 1000, vertical
   padding, `numberOfLines = 1`, no shrinking.
8. **Don't shrink body text:** remove `minimumScaleFactor`/`adjustsFontSizeToFit` from body labels;
   shrinking text is not growing the layout. (Exception: navigation title views, §C13.)

## B — Switching layout at large sizes

Threshold: `traitCollection.preferredContentSizeCategory >= .extraExtraLarge` (starting guess; or
switch when measured widths no longer fit). Re-evaluate from the font setup, the text-size
handler and `layoutSubviews`/`viewDidLayoutSubviews`.

9. **Option groups** (radio/checkbox buttons, pills) side by side → one per line past the threshold.
   - Stack views: change `axis`.
   - Manual constraints: keep two constraint sets and toggle them. Capture the interface-file
     constraints at runtime (outlets or by identifier) rather than recreating them. Guard with a
     stored `isCompact`-style flag so the toggle runs only when the mode *changes* and can't loop
     through layout.
10. **Single button wraps to two lines:** at large sizes stretch its container to the full row width
    so the title wraps by words.
11. **Title + value rows at accessibility sizes:** switch to title above value, value full width.
    Value and unit labels get `numberOfLines = 0` and required compression resistance; titles give
    up width first.
12. **System buttons:** `titleLabel.numberOfLines = 0` and `.byWordWrapping`, a minimum height of
    at least 44 pt (`heightAnchor >= 44`), and vertical content insets so wrapped titles don't clip.
    A `UIButton.Configuration` ignores `titleLabel.font`: set fonts through its title-attributes
    transformer, and insets through `configuration.contentInsets` (`contentEdgeInsets` is deprecated
    since iOS 15):
    ```swift
    config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { var a = $0; a.font = scaledFont; return a }
    config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)
    ```

## C — Re-measuring when the text size changes

13. **Navigation title views.** A label in the bar can't grow the bar: set
    `adjustsFontForContentSizeCategory = true`, `numberOfLines = 1`, shrink-to-fit with a minimum
    scale factor (e.g. 0.6), and the `.header` trait.
14. **Self-sizing hosts** (a view embedded in a table cell or expanded section) keep their old height
    unless told. In the text-size handler call `invalidateIntrinsicContentSize()` on the embedded
    view, then make the host re-measure (`tableView.beginUpdates(); endUpdates()` inside
    `DispatchQueue.main.async`, or `collectionViewLayout.invalidateLayout()`).
15. **One-off computed heights:** delete heights computed once from fonts — especially measured at
    frame width 0 or never refreshed. If one is truly needed, measure at the real width after layout
    and recompute in the text-size handler.
16. **Sheet heights:** scale with `UIFontMetrics.default.scaledValue(for:)`, cap at a percentage of
    the screen (starting guess 90%), recompute on a size-category change.
17. **Keyboard scroll offsets:** don't hard-code them; derive from the field's frame converted into
    the scroll view's coordinates (`scrollView.convert(field.bounds, from: field)`), then
    `scrollRectToVisible` or adjust insets by the keyboard frame.
18. **Custom controls self-size.** `intrinsicContentSize` comes from the labels' measured height at
    the current width (`sizeThatFits(CGSize(width: bounds.width, height: .greatestFiniteMagnitude))`);
    call `invalidateIntrinsicContentSize()` when the width or content size category changes. The
    host pins a minimum height with `>=`, never `==`.

## D — Editing interface files, and what not to do

- **Parse every edited xib/storyboard as XML** (`xmllint --noout <file>`) and check there are no
  duplicate constraint `id`s in it.
- Give each new constraint a **unique, readable `id`** so diffs stay reviewable.
- **Stale `ambiguous="YES"`** flags: don't clear them silently; list them in the report for the
  user to confirm in the editor.
- **Adding a scroll view is structural** (`orientation.md`; ask first). Without doing it, **list the
  screens that will overflow at the largest sizes**, including any content hidden behind a bottom bar.

## Checklist

- [ ] No `height ==` on text; rows own their padding; no equal-height links between rows
- [ ] Stacks with wrapping items use `fill`
- [ ] Title columns: `>= N` and `<= ~45%`; label+input rows as in §A6
- [ ] Option groups and title/value rows switch layout past the threshold, state-guarded
- [ ] Buttons: wrap, ≥ 44 pt, insets, configuration-aware fonts
- [ ] Nav title view scales; embedded hosts re-measure; no one-off computed heights
- [ ] Interface files parse, ids unique, ambiguous flags and overflow screens reported
