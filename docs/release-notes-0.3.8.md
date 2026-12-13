# DSHD for Android 0.3.8

This release replaces the 0.3.7 WelcomeNotice suppression with a real
Chromium 92 compatibility fix.

## Fixes

- Polyfill `HTMLElement.inert` and disable pointer events for inert roots.
- Make the preview-notice acknowledgement fail-safe: a settings RPC failure or
  timeout no longer leaves Continue permanently disabled.
- Restore the WelcomeNotice UI.
- Android versionCode 11.
