# wcag-skill

Agent skills that bring apps to **WCAG 2.2 AA**, one skill per platform. They work in
**Claude Code** and **GitHub Copilot** (VS Code, Copilot CLI, coding agent) from one source.

| Skill | Platform | Status |
|---|---|---|
| `ios-wcag` | UIKit (Swift / Objective-C) | Implemented, used on real screens |
| `android-wcag` | Kotlin, Compose, Views | Checklist + fix patterns + test guide; not field-tested |
| `web-wcag` | React, Next.js, Angular, Vue, HTML/CSS/JS | Scaffold — checklist only, not field-tested |
| `react-native-wcag` | React Native (iOS + Android) | Scaffold — checklist only, not field-tested |

All four share the same audit → approve → implement → validate flow
(`references/audit-workflow.md`, kept identical across skills by `scripts/validate.sh`).
The rest of this README describes `ios-wcag`.

It is project-independent: on first use it discovers your project's conventions (colors, fonts,
localization, helpers) instead of assuming any.

## What it covers

| Rule set | Reference | WCAG |
|---|---|---|
| Dynamic Type fonts, high-contrast colors, observer wiring | `references/fonts-contrast.md` | 1.4.3, 1.4.4, 1.4.11 |
| VoiceOver elements, labels/hints, reading order, focus, dialogs, tables, localized a11y strings, touch targets | `references/accessibility-elements.md` | 1.1.1, 1.3.1, 2.4.3, 2.5.8, 3.3.1, 4.1.2, 4.1.3 |
| Portrait + landscape: scroll views, keyboard handling, rotation, VoiceOver order | `references/orientation.md` | 1.3.4, 1.4.4, 1.4.10 |
| Voice Control, Switch Control, Full Keyboard Access, custom actions, Reduce Motion, Differentiate Without Color, Large Content Viewer, headings | `references/assistive-tech.md` | 1.4.1, 2.1.1, 2.3.3, 2.5.1, 2.5.3 |
| Layout that grows with text size: heights, stacks, large-size layout switches, re-measuring | `references/text-scaling-layout.md` | 1.4.4, 1.4.10, 1.4.12 |
| Finding → code triage (readout to file, which screen is live, controls with no outlet) | `references/triage.md` | any |
| Accessibility audit in XCUITest, Inspector, manual test matrix | `references/testing.md` | evidence for all |

The `android-wcag` skill has matching `triage.md`, `text-scaling-layout.md`, `project-config-template.md` and `patterns.md` §10–15.

Plus `assets/AccessibilityHelpers.swift` — optional drop-in helpers (`makeButton`, `makeDecorative`,
`announceError`, `setDynamicFont`, …).

## Install

**Claude Code plugin (all four skills):**

```
/plugin marketplace add MradulKumar/wcag-skill
/plugin install wcag@wcag-skill
```

Skills then appear as `wcag:ios-wcag`, `wcag:android-wcag`, `wcag:web-wcag`, `wcag:react-native-wcag`.

**Script install (Claude Code + Copilot, or a single skill):**

```bash
git clone https://github.com/MradulKumar/wcag-skill && cd wcag-skill

./install.sh --list                                # available skills
./install.sh ios-wcag /path/to/your/ios-project    # Claude Code + Copilot, project-level (commit the result)
./install.sh web-wcag --global                     # Claude Code only, all projects (~/.claude/skills)
```

Project install writes:
- `.claude/skills/ios-wcag/` — Claude Code
- `.github/skills/ios-wcag/` — Copilot agent skills
- `.github/prompts/ios-wcag.prompt.md` — Copilot Chat `/ios-wcag` entry point

Manual install: copy `skills/ios-wcag/` to either location above.

## Use

```
Claude Code:  "Use ios-wcag to make LoginViewController WCAG compliant."
              "Use ios-wcag orientation on SettingsViewController."
Copilot:      /ios-wcag   (or ask in agent mode: "apply the ios-wcag skill to ...")
```

Optional: copy `skills/ios-wcag/references/project-config-template.md` to `.ios-wcag.md` in your
repo root and fill it in, so the agent doesn't have to ask about your conventions.

## Honest limits

- The agent edits code and layouts; **it cannot run VoiceOver.** Every run ends with a list of what
  wasn't verified — test focus order and announcements on a device or simulator.
- UIKit only. SwiftUI is out of scope for now (contributions welcome).
- High-contrast color values come from design; the skill will not invent hex values.

## Contributing

PRs welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Most valuable: new cases you hit on real
screens, with the rule that fixed them.

## License

Apache-2.0 — see [LICENSE](LICENSE).
