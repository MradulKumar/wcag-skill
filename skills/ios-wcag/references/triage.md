# Triage — from a finding to the code that causes it

Use when the input is a bug/ticket/audit line (a VoiceOver readout, a screenshot, a screen name)
rather than "fix class X". Do this **before** the per-screen order in `SKILL.md`.

## 1 — Map the finding to code

1. Take the **exact** readout string. Grep it as visible text: localization files, storyboards/XIBs
   (`text="…"`, `title="…"`), Swift/ObjC string literals.
2. Not found as text? It is probably an **asset or identifier name** read as a fallback. Grep it
   against asset names (`image="name"`, `UIImage(named: "name")`, `#imageLiteral`) and
   `accessibilityIdentifier`.
3. From the hit, find the owning view controller / cell / component, then its scene or nib.
4. Run the reachability check (§2) before editing anything.
5. Find how the control is referenced (outlet, tag, or none → §3).

| VoiceOver reads | Likely cause | Where to look |
|---|---|---|
| An asset or file name | Image-only control with no label; VoiceOver falls back to the image name | Asset name in storyboards/XIBs/code; set a localized label |
| An internal ID (`btnClose`) | Identifier or storyboard label used as the spoken label | `accessibilityConfiguration` in the scene; `accessibilityIdentifier` assigned to `accessibilityLabel` |
| Old or untranslated text although code sets new text | Static label in the storyboard overrides runtime text (`accessibility-elements.md` §1 step 3) | `<accessibility key="accessibilityConfiguration" label=…>` |
| "button" with no name | Icon-only button without label | Button with an image and no title |
| Field value but not its visible label | Label and field are siblings, nothing joins them | `accessibility-elements.md` §12 |
| Text read twice ("Title, Title") | Value equals label, or parent and child are both elements | `accessibilityValue`; child `isAccessibilityElement` |
| Item without "x of y", or a wrong one | No group position, or position overwritten by the component's own refresh | `accessibility-elements.md` §10 |
| Row has info and an action as separate stops | Not merged into one element with a custom action | `accessibility-elements.md` §11 |
| Control skipped | `isAccessibilityElement = false`, hidden, or missing from `accessibilityElements` | the screen's `setupAccessibility()` |
| Wrong order | `accessibilityElements` order or frame order | `accessibility-elements.md` §1 step 5 |
| Stale text after data changes | Label set once, not rebuilt on bind | `accessibility-elements.md` §2.6 |

Record the readout → file mapping in the report so the user can re-test the same string.

## 2 — Which implementation is live? (reachability)

The same screen may exist twice (a legacy and a current implementation, or an old storyboard
scene next to a newer class). **Never edit the first match.**

1. List every candidate: class names, storyboard scenes/identifiers, nib names that match the screen.
2. For each, find who creates it: `instantiateViewController(withIdentifier:)`, segues,
   `init`/nib loading, `present`/`push` calls, router/coordinator entries.
3. Discard candidates whose only creator is commented out, behind a permanently-off flag, or deleted.
4. Check that the **control from the finding exists** in the candidate (a control present in only
   one implementation settles it).
5. If more than one candidate is still reachable and the finding does not decide it, **stop and ask
   the user** which to fix (or both). Report the answer.

## 3 — Control with no outlet

A control defined in a storyboard/XIB with no `IBOutlet` cannot be configured from the controller.
Pick in this order, and ask once before the first interface-file edit:

1. **Code-only lookup** (no interface-file edit): `viewWithTag(_:)` if it has a tag,
   an `accessibilityIdentifier` search, or a typed subview search from a known container.
   Fine for a one-off fix; brittle if the layout is reshuffled.
2. **Add an `IBOutlet`**: declare it on the controller, then hand-add the matching
   `<outlet property="…" destination="<control id>" id="…"/>` to that controller's
   `<connections>` in the storyboard/XIB XML. Needs user approval (hand-edited XML). Validate with
   `xmllint --noout <file>` and make sure `destination` is the control's real `id` in the same
   scene. For an Objective-C controller the property goes in the header or a class extension.
3. Never set a **static** label in Interface Builder for text that is localized or dynamic.

If `.ios-wcag.md` states `Interface-file edits: allowed` or `code-only`, follow it without asking.
