---
name: android-wcag
description: Audit and fix Android (Kotlin, Jetpack Compose, XML Views) screens for WCAG 2.2 AA and Android accessibility guidance. Covers color contrast, font scaling (sp, 1.3x–2.0x), TalkBack semantics and content descriptions, Voice Access labels, touch targets, and orientation. Use when asked to audit or fix accessibility, WCAG, TalkBack, font scale, contrast or touch targets on an Android screen. Scaffold status — not yet field-tested.
---

# Android WCAG Skill (scaffold)

Status: checklist, fix patterns and test guide, built from reference material. The iOS skill (`ios-wcag`) is the field-tested reference;
this one has not been run on a real app yet. Say so in the report.

## Step 0 — Discover (read-only)

Detect, don't assume: Compose vs Views vs mixed, Material version, where colors / typography /
themes live (`Color.kt`, `colors.xml`, `themes.xml`), shared components, existing a11y helpers,
test setup. Look for `.android-wcag.md` in the repo root (template: `references/project-config-template.md`).
Ask the user only for what you cannot infer. Two things are never inferred silently: **stop and ask** for
the localization scope (languages, language policy, untranslated marker, remote/server-driven strings;
`patterns.md` §15) and whether you may build or run the app (otherwise use the static-only tier in `testing.md` §0). If the project has no Android module,
say so and ask what to inspect instead.

## Step 1 — Pick one module

| User asks about | Load |
|---|---|
| Colors, contrast, themes | `references/checklist.md` → Color & contrast |
| Font size, scaling, clipped text | `references/checklist.md` → Typography |
| TalkBack, labels, roles, reading order, announcements | `references/checklist.md` → Screen reader |
| Voice Access, Switch Access, touch targets | `references/checklist.md` → Voice Access |
| Rotation, landscape | `references/checklist.md` → Orientation |
| How to fix it: Compose/Views code for names, grouping, group position ("x of y"), row actions, form fields, headings, errors, focus, dialogs, targets, sliders, shared custom-view setup, strings, font scale, motion | `references/patterns.md` |
| How to test or prove a fix: ATF/Espresso/Compose checks, font-scale and TalkBack matrix | `references/testing.md` |
| Evidence from a running app: A11y Auditor (optional, user-run), reading its findings | `references/runtime-audit.md` |
| Text clips, fixed heights, layout that must grow or re-measure at large font scale | `references/text-scaling-layout.md` |
| Finding given as a TalkBack readout/screenshot/screen name; two versions of a screen; a view with no handle | `references/triage.md` (do it first) |
| "Audit", "report", "plan", "review before changing" | `references/audit-workflow.md` |

## Hard rules

1. Audit is read-only. Edit only what the user approved.
2. Never invent color values or sizes — extract them from the project.
3. Fix shared tokens/components once, not per screen. Editing shared code is allowed when the change is
   **additive and defaults to the old behavior** (a new parameter/attribute with a default, no change for
   existing callers) or the user/ticket asks for the shared fix. Additive-only helpers are fine when several screens need them; say so in the report. Either way, list every caller affected and
   which you did not check. A non-additive change: ask first.
4. Don't add `contentDescription` where native semantics already give the right name. Name a control once (parent or child, not both); never put the role or state in the name; decorative content gets `null` / `importantForAccessibility="no"`, not an empty string.
5. Don't edit generated or third-party code.
6. Never install or enable tools on a device (APKs, accessibility services, the runtime auditor) yourself. Offer them and let the user run them.
7. A code scan is not an audit. Mark TalkBack, Voice Access and font-scale results **Not verified**
   unless they were actually run on a device or emulator.

## Before re-reading files

Layout files can change under you: check `git status` (and unsaved layout-editor edits, ask the user) before
re-reading a layout you edited earlier.

## Parallel work

Split by **disjoint files** (one screen's class + its layout per agent). Tell every agent not to touch
shared components or the strings files; collect new strings and shared changes and apply them once, centrally.

## Output

Scope, findings (format in `audit-workflow.md`), files changed, and what was **not** verified, with the verification tier used (`testing.md` §0). For a finding-driven run, include the readout → file mapping and which implementation was live.
