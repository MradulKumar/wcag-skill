# Runtime audit with A11y Auditor (optional)

[`vivekpanchal/android-wcag-auditor`](https://github.com/vivekpanchal/android-wcag-auditor)
(Apache-2.0) runs Google's Accessibility Test Framework (ATF) against a **running** app through an
`AccessibilityService` and streams findings, with screenshots and element bounds, to a local
dashboard. The target app needs no code or build changes. Use it to turn a code audit into
evidence from real screens.

It is a separate tool, not part of this skill. **Never install, build or enable it yourself**: it
installs an APK and turns on an accessibility service on the user's device. Offer it; let the user run it.

## When to offer it

- The user has a device or emulator (Android 8.0 / API 26+; screenshots need API 30+) and wants evidence beyond a code scan.
- You want the ATF findings in `checklist.md` reproduced on rendered screens, including third-party views and Compose output you cannot fully predict from source.

Skip it when there is no device, or the task is a single-component fix covered by a Compose test (`testing.md`).

## What the user runs

```bash
git clone https://github.com/vivekpanchal/android-wcag-auditor && cd android-wcag-auditor
npm install && npm start                 # dashboard + API on http://localhost:8080 (Node 18+)
cd auditor-app && ./gradlew installDebug # or install a prebuilt APK; the Gradle wrapper jar may need `gradle wrapper` first
adb reverse tcp:8080 tcp:8080
# On device: Settings → Accessibility → A11y Auditor → On
# Dashboard (or the app): set target package, Start Auditing, then use the target app screen by screen
```

It only audits screens the person actually opens, so coverage equals the walkthrough. Ask the user
to visit every screen and state in scope (empty, error, loading, dialogs, large font, dark theme).

## Reading the results

Everything stays on localhost. With the server running, fetch findings instead of asking for screenshots:

```bash
curl -s http://localhost:8080/issues                       # JSON array
curl -s "http://localhost:8080/issues/export?format=csv"   # id,packageName,screen,timestamp,severity,wcagSC,wcagLevel,elementDescription,description,suggestedFix
```

Issue fields: `packageName`, `screen`, `timestamp`, `severity`, `wcagSC`, `wcagLevel`,
`elementDescription`, `description`, `suggestedFix` (usually empty), `screenshot` (base64), `bounds`.
Strip `screenshot` before reading large result sets. Do not `DELETE /issues` (it clears the session) unless asked.

## Turning a finding into our format

1. Locate the source: match `screen` and `elementDescription` to an Activity / composable / layout; search the project, don't guess.
2. Fill the finding block from `audit-workflow.md`. Evidence = the tool's `description` and `bounds`. Severity is yours (P0–P3); the tool's `serious` / `moderate` only distinguishes ATF errors from warnings.
3. Use the criterion from the table below, not the tool's `wcagSC`, where they differ.
4. Fix with `patterns.md`; re-run the same walkthrough to confirm.

| ATF check | Tool reports | Use for WCAG 2.2 | Note |
|---|---|---|---|
| `SpeakableTextPresentCheck` | 1.1.1 A | 1.1.1 / 4.1.2 | Missing name |
| `EditableContentDescCheck` | 4.1.2 A | 4.1.2 | |
| `TouchTargetSizeCheck` | 2.5.5 AAA | 2.5.8 AA (24 px) | 48dp is a platform guideline; flag 24–47dp as P2/P3 per `checklist.md`, not a 2.5.8 failure |
| `TextContrastCheck` | 1.4.3 AA | 1.4.3 | Exact ratios (4.5 / 3.0) |
| `ImageContrastCheck` | 1.4.11 AA | 1.4.11 | |
| `DuplicateSpeakableTextCheck`, `DuplicateClickableBoundsCheck`, `ClassNameCheck`, `RedundantDescriptionCheck` | 4.1.2 A | 4.1.2 (+1.3.1) | |
| `ClickableSpanCheck` | 2.1.1 A | 2.1.1 | API ≤ 26 only |
| `TraversalOrderCheck` | 2.4.3 A | 2.4.3 | |
| `LinkPurposeUnclearCheck` | 2.4.4 A | 2.4.4 | English only |
| anything else | `N/A` | map manually | The tool's map is WCAG 2.1 and covers 12 checks; `TextSizeCheck`, `UnexposedTextCheck` and others come back unmapped |

## Limits to state in the report

- It is ATF, so it finds missing or suspicious values, not wrong or unhelpful ones. TalkBack reading order, label quality, Voice Access, Switch Access and font-scale reflow stay **Manual** (`testing.md`).
- It audits what changed in the accessibility tree; a screen the walkthrough skipped is **Not verified**.
- It is a young third-party project: pin the commit you used in the report, and treat a missing or odd result as a tool limitation, not proof of compliance.
- Data stays on the machine, but screenshots can contain real user data. Use test accounts.
