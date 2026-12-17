# Web checklist (React, Next.js, Angular, Vue, plain HTML/CSS/JS)

Status: **scaffold** — derived from the audit specification, not yet field-tested on a real site.
Extract real values from the project; never invent colors, sizes or names.

## Color & contrast — WCAG 1.4.1, 1.4.3, 1.4.11

- **Find:** CSS custom properties, SCSS variables, Tailwind config, design tokens, CSS-in-JS themes, `prefers-color-scheme` / dark theme.
- **Ratios:** normal text 4.5:1, large text 3:1, UI component boundaries, icons and focus indicators 3:1.
- **States, checked separately:** default, hover, focus, active, selected, disabled, error, success; light and dark.
- **Also:** color-only information, placeholders, text over images or gradients, overlays, `forced-colors` / high-contrast mode.
- **Report:** original color, suggested replacement, calculated ratio, affected components, shared-token change needed (yes/no).

## Typography & text scaling — WCAG 1.4.4, 1.4.10, 1.4.12

- **Find:** `px` vs `rem` / `em` / `%`, root font-size overrides, fixed heights, `overflow: hidden`, `line-height` and letter-spacing, responsive type.
- **Test at:** 100%, 200% text resize, 200% browser zoom, 400% zoom (320 CSS px wide, no two-direction scrolling), and with the WCAG 1.4.12 text-spacing overrides applied.
- **Check:** no clipping or overlap, no horizontal scroll for text content, forms and modals stay usable.

## Screen reader — WCAG 1.1.1, 1.3.1, 1.3.2, 2.4.3, 2.4.6, 4.1.2, 4.1.3

- **Prefer native HTML** (`button`, `a`, `label`, `fieldset`, landmarks, heading levels). Use ARIA only where native semantics cannot do the job; the first rule of ARIA is not to use it.
- **Check:** accessible name, role and state for every control (`aria-label`, `aria-labelledby`, `aria-expanded`, `aria-selected`, `aria-current`); heading hierarchy; landmarks; image `alt` (empty for decorative); form labels and error association (`aria-describedby`, `aria-invalid`); live regions (`aria-live`, `role="status"`) for dynamic content; dialogs trap and restore focus (`role="dialog"`, `aria-modal`).
- Never apply web ARIA advice to native mobile components.

## Keyboard, focus & voice — WCAG 2.1.1, 2.4.3, 2.4.7, 2.4.11, 2.5.1, 2.5.3, 2.5.8

- Everything operable by keyboard, logical tab order, no keyboard traps, visible focus that is not hidden by sticky headers (2.4.11).
- Visible label is contained in the accessible name (Label in Name); duplicate or ambiguous link text ("click here") flagged.
- Pointer gestures and drag have single-pointer alternatives; target size at least 24 CSS px (2.5.8).
- Honor `prefers-reduced-motion`.

## Validation tools

axe-core, Lighthouse, Playwright accessibility tests, browser zoom and text-spacing tests are **Automated** or **Manual** as noted. NVDA, JAWS, VoiceOver and Voice Control behavior are **Manual** evidence only; automated tools find roughly a third of real issues, so never report a clean axe run as compliance.
