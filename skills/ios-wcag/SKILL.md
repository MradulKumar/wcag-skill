---
name: ios-wcag
description: Make iOS (UIKit, Swift/Objective-C) screens WCAG 2.2 AA compliant. Covers Dynamic Type fonts and high-contrast colors, VoiceOver elements/labels/hints/reading order/focus, localized accessibility strings, and portrait+landscape orientation with scroll views and keyboard handling. Use when asked to audit or fix accessibility, WCAG, VoiceOver, Dynamic Type, contrast, touch targets, or landscape layout on an iOS screen or view controller.
---

# iOS WCAG Skill

Workflow for bringing UIKit screens to WCAG 2.2 AA. It is project-independent: it discovers
your project's conventions first, then applies three rule sets screen by screen.

## Step 0 — Discover project conventions (always first)

Look for `.ios-wcag.md` in the repo root (template: `references/project-config-template.md`).
If absent, infer from the code, and **ask the user** only for what you cannot infer. Two things are
never inferred silently: **stop and ask** for the localization scope (languages, placeholder marker,
remote/server-driven string source — see `accessibility-elements.md` §4) and whether you may build or
run the app (otherwise use the static-only tier in `testing.md` §0):

- Color source of truth (asset catalog? central registry? none yet?) and high-contrast support
- Font helper / custom fonts (or system fonts only)
- Existing accessibility helpers (else offer `assets/AccessibilityHelpers.swift`)
- Localization system, accessibility-key prefix, and which languages are in scope
- UI source per screen: Storyboard, XIB, or code
- Whether the project already has a unit/UI test target

**Map the project's existing helpers first** (the references use the bundled names; the project's names win
over `assets/AccessibilityHelpers.swift`). Run, and record what each finds:
```bash
grep -rnE "func (makeButton|makeHeading|makeDecorative|setAccessibility)" --include=*.swift --include=*.m .
grep -rnE "func (setDynamicFont|setDynamicCustomFont|scaledFont)|UIFontMetrics" --include=*.swift .
grep -rnE "ContrastMode|HighContrast|isDarkerSystemColorsEnabled" --include=*.swift .
grep -rnE "Registry|Palette|UIColor\(named:" --include=*.swift . | head
grep -rn "accessibilityViewIsModal\|announceScreenChange" --include=*.swift .
grep -rhoE '"ax_[a-z0-9_]+"' --include=*.strings . | sort -u | head -50     # existing a11y keys, then their prefix
```
Read each helper's body (including its `nil` handling) before calling it. If a project helper exists, use it;
offer the bundled one only when nothing equivalent is found.

If `.ios-wcag.md` is missing, ask **once** for the in-scope languages and key prefix, and offer to create the
file from the template so later runs don't re-infer them. Don't reuse existing keys silently to dodge the question.

Never invent project paths or type names. Use what exists; propose additions, don't assume them.

## Step 1 — Pick the scope

| User asks about | Load |
|---|---|
| Landscape, rotation, keyboard hiding fields, clipped content, scroll view | `references/orientation.md` |
| Fonts, Dynamic Type, contrast, colors | `references/fonts-contrast.md` |
| Text clips/truncates/overlaps at large sizes, fixed heights, layout that must grow or re-measure when text size changes | `references/text-scaling-layout.md` |
| VoiceOver, labels, hints, reading order, focus, announcements, localization of a11y strings, touch targets | `references/accessibility-elements.md` |
| Voice Control, Switch Control, keyboard access, custom actions/gestures, Reduce Motion, Differentiate Without Color, Large Content Viewer, headings/rotors | `references/assistive-tech.md` |
| How to test or prove a fix, accessibility audit in XCUITest, Inspector, manual test matrix | `references/testing.md` |
| A ticket/finding given as a VoiceOver readout, screenshot or screen name (no file named); two versions of a screen; a control with no outlet | `references/triage.md` — do it before Step 2 |
| "Make this screen WCAG compliant" | the three core files in the order below; add `assistive-tech.md` when the screen has gestures, custom controls, motion, or color-only state |
| "Audit", "report", "plan", "review before changing" | `references/audit-workflow.md` (read-only audit → approval → implement → validate), plus the module file above: contrast/typography → `fonts-contrast.md`, VoiceOver/Voice Control → `accessibility-elements.md`, orientation → `orientation.md` |

Load only the reference files you need.

If the input is a finding rather than a class name, run `references/triage.md` first: map the
readout to code, decide which implementation is live, then continue below.

### Which references to load for "make this screen compliant"

Load `accessibility-elements.md` and `fonts-contrast.md` always, **plus**:
- `orientation.md` when the screen has fixed heights, fields, a sheet/popup, or can clip in landscape or at large text;
- `text-scaling-layout.md` when any text-bearing view has an exact height or width constraint;
- `assistive-tech.md` when the screen has a tap-gesture view, a custom control, motion, color-only state, or swipe/long-press actions;
- `triage.md` when the input is a finding rather than a class.
State which you loaded and which you skipped, with the reason.

## Step 2 — Per-screen order (full compliance)

1. **Orientation / layout** — layout moves first, because elements change container, not identity.
2. **Fonts & contrast**, then text-growth layout (`text-scaling-layout.md`) when text can clip
3. **Accessibility elements & localization**
4. **Verify**, then report.

Read the whole screen first: view controller, its XIB/storyboard scene, base class, subclass overrides.
**Re-read the view, interface file and controller right before editing**, and run `git status` and
`git log -- <file>` to see what is committed or changed since you last looked; files may change under you.

## Hard rules (apply in every mode)

1. **Ask before structural changes.** Adding a scroll view, or any layout change beyond fonts/colors, needs user confirmation of placement. If the user named the class and asked for orientation work, **or explicitly asked to fix clipping/cut-off content**, that counts as approval: proceed with best-fit anchors and list the structural change in the summary.
2. **Don't change shared helpers/base classes/components for one screen's quirk.** Handle screen-specific
   behavior in the screen's own class. Editing a shared component is allowed when the change is
   **additive and defaults to the old behavior** (a new property that is `nil`/`false` by default,
   no change for existing callers), or when the user/ticket asks for the shared fix. Either way,
   list every caller affected and which you did not check. A non-additive change: ask first.
3. **Pure relocation.** Moving views must not change their size, spacing, or inter-item constraints.
4. **Never hardcode user-facing accessibility strings.** Route through the project's localization system.
5. **Do not touch vendored/third-party code or generated files.**
6. **Don't mark work verified unless it was.** Say plainly what was not built, run on a simulator, or tested with VoiceOver.
7. **When a screen exposes a case the references don't cover**, finish with the closest rule, then tell the user what was new and propose a rule (this is how the references grow — see CONTRIBUTING.md).

## Parallel work

When splitting a run across agents, split by **disjoint files** (one screen's class + its xib/storyboard
per agent). Tell every agent not to touch shared components or the strings files; collect new keys
and shared-component changes and apply them once, centrally.

## Task status vocabulary

`[pending]` not started · `[done]` completed · `[manual]` needs a human decision/design input — stop and ask · `[skip]` intentionally skipped, with reason.

## Output of each run

Report briefly:
- Scope applied and screen(s)
- Decisions + reasons (e.g. scroll view needed / not needed)
- Files changed and what changed
- Anything outside the patterns that had to be done
- What was NOT verified (build / device / VoiceOver) and the verification tier used (`testing.md` §0)
- For a finding-driven run: readout → file mapping and which implementation was live

## Assets

`assets/AccessibilityHelpers.swift` — drop-in role/announcement/font helpers the references call
by name (`makeButton`, `makeDecorative`, `setAccessibility`, `announceScreenChange`,
`setDynamicFont`). Offer it only if the project has no equivalent.
