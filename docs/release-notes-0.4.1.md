# DSHD for Android 0.4.1

## Fix

The Chromium 92 `inert` polyfill included a global
`[inert] { pointer-events: none }` rule. The onboarding modal is portaled under
the app root, so this rule made its Continue button unclickable on a fresh
profile. The rule has been removed; the `inert` property compatibility setter
remains.

## Verification

- Fresh install, physical phone: preview notice opens and Continue dismisses it.
- Android versionCode 14.
