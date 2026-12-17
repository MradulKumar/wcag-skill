# Contributing

Thanks for improving ios-wcag. The skill is plain Markdown plus one Swift file — no build step.

## What makes a good PR

1. **A new case from a real screen**: a pattern the references don't cover (e.g. a bottom sheet in
   landscape, a SwiftUI-hosted view). Add the rule to the right file under `skills/ios-wcag/references/`
   and include the failure it prevents ("X silently no-ops", "crashes when…").
2. **A correction**: wrong API, outdated iOS behavior, a rule that conflicts with another.
3. **Generalization**: anything still assuming one project's setup.

## Rules for the content

- **Project-neutral.** No company, app, or internal type names. `scripts/validate.sh` fails on
  known leaks; if you spot a new kind, add it to the pattern list there.
- **Each rule says why.** One line on the failure mode beats a bare instruction.
- **Concrete over general**: show the code or the exact check.
- **Keep `SKILL.md` short.** It's loaded every time; detail belongs in `references/`, and every
  reference must be linked from `SKILL.md` (CI enforces this).
- Never invent design values (e.g. contrast hex codes) — mark them `[manual]`.
- `description:` in `SKILL.md` frontmatter is what triggers the skill: ≤ 1024 chars, say *what* and *when*.

## Before you open the PR

```bash
bash scripts/validate.sh     # must print OK
```
and, if you changed a rule, try it on a real screen with Claude Code or Copilot and say in the PR
what you ran and what you did **not** verify (build, simulator, VoiceOver on device).

## Process

Fork → branch → PR against `main`. One topic per PR. A maintainer reviews for accuracy and
neutrality; WCAG-semantics changes may ask for a citation (WCAG/HIG/Apple docs link).

By contributing you agree your work is licensed under the [Apache License 2.0](LICENSE), and you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md). Report security problems privately, see [SECURITY.md](SECURITY.md).
