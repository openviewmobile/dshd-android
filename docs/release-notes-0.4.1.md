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

## Artifact

- Asset: `dshd-android-release.apk`
- Size: 168,628,431 bytes
- SHA-256: `b543dd8928b88561a02d37757d27a1f1985eac36102db5daa9db1c306049c8cc`
