# `.ios-wcag.md` — project config template

Copy to your repo root as `.ios-wcag.md` and fill in. The skill reads it in Step 0 so it doesn't
have to guess. Every field is optional; delete what doesn't apply.

```markdown
# ios-wcag project config

- Target WCAG level: AA
- Colors: <asset catalog path / central registry type, e.g. `ColorRegistry.swift`>
  - High-contrast supported: yes/no (asset catalog "High Contrast" appearance slots)
  - Color properties must be computed (`static var`), not stored: yes/no
- Fonts: <font helper, e.g. `setDynamicFont(...)`, or "system fonts only">
- Accessibility helpers: <file, or "use bundled AccessibilityHelpers.swift">
- Localization:
  - Mechanism: <`NSLocalizedString` | `String(localized:)` | custom `.localized()` | translation-service SDK>
  - Accessibility key convention: `ax_<screen>_<element>_<label|hint|announcement>`
  - Languages that receive accessibility keys: <e.g. en, es, fr-CA>
  - New-key placement: append at end of file, under `/* Accessibility — <Screen> */`
  - Language policy for `ax_` keys: designated languages only | all languages
  - Placeholder marker for untranslated copies: `(TRANSLATE)`
  - Remote / server-driven strings: <none | file or SDK name> — new keys go to: <strings files | remote | both>
- Interface-file edits (hand-adding outlets to storyboards/XIBs): allowed | code-only
- Agent may build/run the app: yes | no (no → static-only verification, `testing.md` §0)
- Screen UI sources: <storyboards | xibs | code | mixed>
- Languages: <Swift | Objective-C | mixed> (ObjC bridges for color/font helpers: <names>)
- Tests: <unit target name> / <UI test target name>
- Do-not-touch paths: <vendored frameworks, generated code>
- Screen progress tracking: <where — never commit per-screen status into the workflow docs>
```
