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
test setup. Ask the user only for what you cannot infer. If the project has no Android module,
say so and ask what to inspect instead.

## Step 1 — Pick one module

| User asks about | Load |
|---|---|
| Colors, contrast, themes | `references/checklist.md` → Color & contrast |
| Font size, scaling, clipped text | `references/checklist.md` → Typography |
| TalkBack, labels, roles, reading order, announcements | `references/checklist.md` → Screen reader |
| Voice Access, Switch Access, touch targets | `references/checklist.md` → Voice Access |
| Rotation, landscape | `references/checklist.md` → Orientation |
| How to fix it: Compose/Views code for names, grouping, errors, focus, dialogs, targets, font scale, motion | `references/patterns.md` |
| How to test or prove a fix: ATF/Espresso/Compose checks, font-scale and TalkBack matrix | `references/testing.md` |
| Evidence from a running app: A11y Auditor (optional, user-run), reading its findings | `references/runtime-audit.md` |
| "Audit", "report", "plan", "review before changing" | `references/audit-workflow.md` |

## Hard rules

1. Audit is read-only. Edit only what the user approved.
2. Never invent color values or sizes — extract them from the project.
3. Fix shared tokens/components once, not per screen, but ask before changing shared code.
4. Don't add `contentDescription` where native semantics already give the right name. Name a control once (parent or child, not both); never put the role or state in the name; decorative content gets `null` / `importantForAccessibility="no"`, not an empty string.
5. Don't edit generated or third-party code.
6. Never install or enable tools on a device (APKs, accessibility services, the runtime auditor) yourself. Offer them and let the user run them.
7. A code scan is not an audit. Mark TalkBack, Voice Access and font-scale results **Not verified**
   unless they were actually run on a device or emulator.

## Output

Scope, findings (format in `audit-workflow.md`), files changed, and what was **not** verified.
