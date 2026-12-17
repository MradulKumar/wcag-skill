---
name: web-wcag
description: Audit and fix web (React, Next.js, Angular, Vue, HTML/CSS/JS) pages for WCAG 2.2 AA. Covers color contrast and design tokens, rem-based text scaling, 200%/400% zoom reflow, text spacing, semantic HTML and ARIA, keyboard and focus, screen readers, voice control labels, and target size. Use when asked to audit or fix accessibility, WCAG, ARIA, contrast, keyboard navigation, zoom or focus on a web page or component. Scaffold status — not yet field-tested.
---

# Web WCAG Skill (scaffold)

Status: checklist-based scaffold. The iOS skill (`ios-wcag`) is the field-tested reference;
this one has not been run on a real site yet. Say so in the report.

## Step 0 — Discover (read-only)

Detect, don't assume: framework, styling system (CSS variables, SCSS, Tailwind, CSS-in-JS),
design tokens, shared components, routes, existing a11y tooling (axe, Playwright, Lighthouse),
WebViews embedded in native apps. Ask the user only for what you cannot infer.

## Step 1 — Pick one module

| User asks about | Load |
|---|---|
| Colors, contrast, dark mode | `references/checklist.md` → Color & contrast |
| Font size, zoom, reflow, text spacing | `references/checklist.md` → Typography |
| Screen readers, ARIA, semantics, announcements | `references/checklist.md` → Screen reader |
| Keyboard, focus, voice control, target size | `references/checklist.md` → Keyboard, focus & voice |
| "Audit", "report", "plan", "review before changing" | `references/audit-workflow.md` |

## Hard rules

1. Audit is read-only. Edit only what the user approved.
2. Never invent color values or sizes — extract them from the project.
3. Prefer native HTML over ARIA. Add ARIA only when native semantics can't express it.
4. Fix design tokens and shared components once, but ask before changing shared code.
5. Never apply web ARIA advice to native mobile components.
6. Automated scanners (axe, Lighthouse) catch only part of the issues. Mark screen reader,
   voice control and zoom results **Not verified** unless actually tested.

## Output

Scope, findings (format in `audit-workflow.md`), files changed, and what was **not** verified.
