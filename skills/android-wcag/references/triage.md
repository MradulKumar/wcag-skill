# Triage — from a finding to the code that causes it

Use when the input is a bug/ticket/audit line (a TalkBack readout, a screenshot, a screen name)
rather than "fix class X". Do this **before** editing anything.

## 1 — Map the finding to code

1. Take the **exact** readout string. Grep it as text: every `values*/strings.xml`, layouts
   (`android:text`, `android:contentDescription`, `android:hint`), Kotlin/Java literals,
   `stringResource(...)` call sites.
2. Not found as text? It is probably a **resource name or class name** read as a fallback, or text
   from a library/theme. Grep the drawable/resource name and `tools:`-less default text such as "Button".
3. From the hit, find the owning Activity / Fragment / composable / adapter, then its layout.
4. Run the reachability check (§2) before editing.
5. Find how the view is referenced (id, tag, modifier parameter, or none → §3).

| TalkBack says | Likely cause | Where to look |
|---|---|---|
| "Unlabeled" or only "button"/"image" | Icon-only control with no `contentDescription` / semantics text | `ImageButton`, `ImageView`, `Icon(contentDescription = null)` on a clickable |
| A default word ("Button", "TextView") | Placeholder `android:text`/title left from the layout editor | layout XML |
| Old or untranslated text although code sets new text | Static `android:contentDescription` in XML overrides runtime text; or the locale lacks the string and falls back to the default language | layout XML; `values-xx/strings.xml` |
| Text read twice | Parent and child both named, or description equals visible text | `mergeDescendants`; `contentDescription` equal to `text` |
| Field read without its visible label | Label and input are siblings with nothing joining them | `patterns.md` §12 |
| Item without "x of y", or a wrong one | No collection/group semantics, or position overwritten at bind | `patterns.md` §10 |
| Row has info and an action as separate stops | Not merged into one node with a custom action | `patterns.md` §11 |
| Control skipped | `importantForAccessibility="no"`, `clearAndSetSemantics {}`, `invisibleToUser()`, not focusable | the element and its ancestors |
| Wrong order | Traversal overrides, or layout order | `patterns.md` §4 |
| Stale text after data changes | Description set once, not rebuilt at bind/recomposition | adapter `onBindViewHolder`; `remember` without keys |

Record the readout → file mapping in the report so the user can re-test the same string.

## 2 — Which implementation is live? (reachability)

The same screen may exist twice (a legacy XML/Views screen and a Compose one, two Activities, an old
Fragment next to its replacement). **Never edit the first match.**

1. List every candidate: class names, layouts, composables, nav-graph destinations.
2. For each, find who creates it: manifest `<activity>` plus `startActivity`/intents, nav graph
   destinations and `navigate(...)` calls, `FragmentTransaction`/`FragmentManager` adds,
   `setContentView`/`setContent`, DI or router entries, deep links.
3. Discard candidates whose only creator is commented out, behind a permanently-off flag, or deleted.
4. Check that the **control from the finding exists** in the candidate.
5. If more than one candidate is still reachable and the finding does not decide it, **stop and ask
   the user** which to fix (or both). Report the answer.

## 3 — View with no handle

A Views control with no `android:id` cannot be configured from code; a library composable that takes
no `Modifier` cannot be given semantics. In order, and ask once before the first layout-file edit:

1. **Code-only:** reach it from a known container (`getChildAt`, a typed search, a `tag`) or wrap it
   (Compose: a parent with `semantics`/`clearAndSetSemantics`). Fine for one fix; brittle if the
   layout is reshuffled.
2. **Add an `android:id`** (`@+id/<screen>_<role>`) in the layout, then reference it. Needs approval
   (layout edit); check the id is unique in that file and, for included layouts, in the includer.
3. Never put a **static** `contentDescription` in XML for text that is localized or dynamic.

If `.android-wcag.md` states `Layout-file edits: allowed` or `code-only`, follow it without asking.
