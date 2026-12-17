---
name: react-native-wcag
description: Audit and fix React Native screens for WCAG 2.2 AA on both iOS and Android. Covers color contrast and themes, allowFontScaling and maxFontSizeMultiplier, accessibility props (label, role, state, hint, live region), VoiceOver and TalkBack behavior, touch targets, and orientation. Use when asked to audit or fix accessibility, WCAG, VoiceOver/TalkBack, font scaling or contrast in a React Native app. Scaffold status — not yet field-tested.
---

# React Native WCAG Skill (scaffold)

Status: checklist-based scaffold. The iOS skill (`ios-wcag`) is the field-tested reference;
this one has not been run on a real app yet. Say so in the report.

## Step 0 — Discover (read-only)

Detect, don't assume: bare RN vs Expo, styling approach (`StyleSheet`, NativeWind,
styled-components), theme and color files, shared components, navigation library, existing
a11y lint/test setup. Ask the user only for what you cannot infer.

RN renders to native views, so every finding needs checking on **both** iOS and Android.
Props differ by platform (`accessibilityLiveRegion` is Android, `accessibilityViewIsModal` is iOS).

## Step 1 — Pick one module

| User asks about | Load |
|---|---|
| Colors, contrast, dark mode | `references/checklist.md` → Color & contrast |
| Font size, scaling, clipped text | `references/checklist.md` → Typography |
| VoiceOver / TalkBack, labels, roles, announcements | `references/checklist.md` → Screen reader |
| Voice control, touch targets, gestures | `references/checklist.md` → Voice & alternative input |
| Rotation, keyboard avoidance | `references/checklist.md` → Orientation |
| "Audit", "report", "plan", "review before changing" | `references/audit-workflow.md` |

## Hard rules

1. Audit is read-only. Edit only what the user approved.
2. Never invent color values or sizes — extract them from the project.
3. Flag every `allowFontScaling={false}`; don't remove one without confirming the design intent.
4. Fix shared components and theme tokens once, but ask before changing shared code.
5. Don't add labels where the visible text already gives the right name.
6. Mark VoiceOver, TalkBack, voice control and font-scale results **Not verified** unless actually
   run on a device or simulator, per platform.

## Output

Scope, findings (format in `audit-workflow.md`), files changed, and what was **not** verified.
