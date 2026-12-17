# React Native checklist

Status: **scaffold** — derived from the audit specification, not yet field-tested on a real app.
Extract real values from the project; never invent colors, sizes or names.

React Native renders to native views, so every finding must be verified on **both** iOS
(VoiceOver) and Android (TalkBack). The same prop can behave differently on each.

## Color & contrast — WCAG 1.4.1, 1.4.3, 1.4.11

- **Find:** theme files, `StyleSheet`, NativeWind / Tailwind config, styled-components themes, `useColorScheme` / `Appearance`, light and dark palettes.
- **Ratios:** normal text 4.5:1, large text 3:1, UI boundaries and icons 3:1.
- **States, checked separately:** default, pressed, focused, selected, disabled, error, success; light and dark.
- **Also:** color-only information, placeholders, text over images, overlays.
- **Report:** original color, suggested replacement, calculated ratio, affected components, shared-token change needed (yes/no).

## Typography & font scaling — WCAG 1.4.4, 1.4.10, 1.4.12

- **Find:** `allowFontScaling={false}` (flag every use), `maxFontSizeMultiplier`, `PixelRatio.getFontScale()`, fixed `height` / `lineHeight`, `numberOfLines` on essential text, custom fonts.
- **Test at:** iOS Dynamic Type including accessibility sizes; Android font scale 1.3x, 1.5x, 2.0x and the largest the device allows.
- **Check:** no clipped or overlapping text, buttons and inputs grow with text, nothing essential truncated.

## Screen reader — WCAG 1.1.1, 1.3.1, 1.3.2, 2.4.3, 4.1.2, 4.1.3

- **Props:** `accessible`, `accessibilityLabel`, `accessibilityHint`, `accessibilityRole`, `accessibilityState`, `accessibilityValue`, `accessibilityActions` / `onAccessibilityAction`, `accessibilityLiveRegion` (Android), `accessibilityElementsHidden` (iOS), `importantForAccessibility` (Android), `accessibilityViewIsModal` (iOS).
- **APIs:** `AccessibilityInfo.announceForAccessibility`, `AccessibilityInfo.setAccessibilityFocus`, `AccessibilityInfo.isScreenReaderEnabled`.
- **Check:** every touchable has a label, role and state; decorative images are hidden; related items are grouped with `accessible`; reading and focus order is logical; modals move focus and hide the content behind them; errors and dynamic content are announced.
- Don't add labels where the visible text already gives the right name.

## Voice & alternative input — WCAG 2.1.1, 2.5.1, 2.5.3, 2.5.8

- Visible label matches the accessible name; repeated controls are distinguishable; icon-only buttons are named.
- Custom gestures have an alternative (`accessibilityActions`); touch targets at least 44pt (iOS) / 48dp (Android); WCAG minimum is 24 CSS px.
- Passing this list does not prove Voice Control / Voice Access works; test the real feature.

## Orientation & layout — WCAG 1.3.4, 1.4.10

- Works in portrait and landscape; keyboard avoidance and safe areas handled; scrollable where content can grow.

## Validation tools

`eslint-plugin-react-native-a11y` and Jest with React Native Testing Library (`getByRole`, `getByLabelText`) are **Automated**. Detox or Appium can drive the app, but VoiceOver, TalkBack, Voice Control, Voice Access and font-scale behavior are **Manual** evidence on a device or simulator.
