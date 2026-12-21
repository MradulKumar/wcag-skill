# `.android-wcag.md` — project config template

Copy to your repo root as `.android-wcag.md` and fill in. The skill reads it in Step 0 so it doesn't
have to guess. Every field is optional; delete what doesn't apply.

```markdown
# android-wcag project config

- Target WCAG level: AA
- UI toolkit: <Compose | Views | mixed>; Material version: <2 | 3>
- Colors / themes: <Color.kt, colors.xml, themes.xml>; dark theme: yes/no
- Existing accessibility helpers: <file / modifier names, or none>
- Localization:
  - Languages in scope for accessibility strings: <e.g. default, es, fr-rCA>
  - Language policy: designated languages only | all languages
  - Accessibility string prefix: `a11y_<screen>_<element>_<label|hint|state>` (or the project's own)
  - Untranslated-copy marker: <e.g. `<!-- TRANSLATE -->`; none>
  - Remote / server-driven strings: <none | source> — new strings go to: <strings.xml | remote | both>
- Layout-file edits (adding `android:id`s, editing XML): allowed | code-only
- Agent may build/run the app: yes | no (no → static-only verification, `testing.md` §0)
- Tests: <unit / androidTest modules>
- Do-not-touch paths: <generated, vendored, third-party>
```
