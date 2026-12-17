# Audit → Approve → Implement → Validate

Use this when the user wants an **audit** (or a plan) before any code changes. For a direct
"fix this screen" request, skip to the per-screen order in `SKILL.md`.

## 1. Audit (read-only)

Pick one module, one screen or component set. Never edit files in this phase.

| Module | WCAG |
|---|---|
| Color & contrast | 1.4.1, 1.4.3, 1.4.11 |
| Typography & text scaling | 1.3.1, 1.4.4, 1.4.10, 1.4.12 |
| Screen reader | 1.1.1, 1.3.1, 1.3.2, 2.4.3, 2.4.6, 4.1.2, 4.1.3 |
| Voice control & input | 2.1.1, 2.5.1, 2.5.3, 2.5.8, 4.1.2 |
| Orientation / layout | 1.3.4, 1.4.10 |

The platform's `SKILL.md` says which reference file holds the checks for each module.

Granularity (ask which, default to screen): **project** (design-system risks) →
**component** (reusable views) → **screen** (rendered screens, states, interactions).

Record cross-module issues (touch targets, focus, reduced motion, localization expansion)
as separate findings; do not silently widen the audit.

## 2. Finding format

One block per finding:

```
ID:            <MODULE>-NNN            (CON, TYP, SR, VC, ORI)
Component:     <class / view>          Screen: <name>
File:          <path:line>
Current:       <what the code/AT exposes today>
Expected:      <what it should expose>
WCAG:          <criterion + level>     Platform guidance: <native guideline / API>
Evidence:      <code excerpt, measured ratio, or test result>
User impact:   <barrier>
Severity:      P0 | P1 | P2 | P3
Recommendation:<fix>                   Effort: Low | Medium | High
Depends on:    <shared token / base class / helper>
Validation:    <automated check or manual assistive-technology step>
Code-detectable: yes | needs manual verification
```

| Severity | Meaning |
|---|---|
| P0 | Blocks essential functionality |
| P1 | Major barrier |
| P2 | Moderate issue |
| P3 | Minor improvement |

Severity is a project priority, not a WCAG classification.

Contrast findings must give: original color, suggested replacement, **calculated** ratio,
affected components, and whether it needs a shared-token change. Never invent values — extract
them from the project.

## 3. Report

Write three sections (a single file is fine):

1. **Summary** — scope, framework, finding counts by severity, key risks, coverage and limits.
2. **Findings** — the blocks above.
3. **Plan** — fix order, quick wins, shared-component fixes, effort, regression risks.

## 4. Approval gate

Stop after the report. Approval may be per module, per screen, or per finding.
Apply **only** what was approved. Ask again before scope expansion or architectural changes
(new base class, new scroll container, token renames).

## 5. Implement

1. Re-read the files (they may have changed since the audit).
2. State exact files and the proposed change; list dependencies.
3. Apply approved changes only; follow the hard rules in `SKILL.md`.
4. Record every modified file.

## 6. Validate

Label each result with its evidence type:

| Type | Meaning |
|---|---|
| Automated | Static check, UI test, or the platform's accessibility audit tool |
| Manual | Done with a real screen reader / voice control / text scaling on device, emulator or browser |
| Not verified | Needs a device, OS setting or human not available here |

Re-check each fixed finding against its own "Validation" line. **A manual requirement is
never a pass because the code looks right.** Never claim overall WCAG conformance from one
module's results.

## Engineering rules

- Detect, never assume (framework, design system, tokens).
- A code scan is not a complete audit.
- Don't add accessibility labels where native semantics already give the right answer.
- Don't overwrite user changes without approval.
- Keep evidence for every finding.
