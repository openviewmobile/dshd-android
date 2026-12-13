# DSHD for Android 0.3.8

This release replaces the 0.3.7 WelcomeNotice suppression with a real
Chromium 92 compatibility fix.

## Fixes

- Polyfill `HTMLElement.inert` and disable pointer events for inert roots.
- Make the preview-notice acknowledgement fail-safe: a settings RPC failure or
  timeout no longer leaves Continue permanently disabled.
- Restore the WelcomeNotice UI.
- Android versionCode 11.

## Artifact

- Asset: `dshd-android-release.apk`
- Size: 166,189,839 bytes
- SHA-256: `7512d22cb0093ad5600be28fab5f1a6f85e52dbe6211f80c78f017f94c529341`
