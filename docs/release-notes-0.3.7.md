# DSHD for Android 0.3.7

This release fixes the remaining blocking WelcomeNotice modal on the physical
Huawei WebView 12 phone.

## Fixes

- Suppress the legacy dsh Preview Notice modal that could not be dismissed on
  the Huawei WebView.
- Preserve the Chromium 92 static-block, AbortSignal and WebView cache fixes
  from 0.3.6.
- Android versionCode 10.

## Verification

- Physical phone: empty workspace opens without a blocking modal.
- Chat composer, agent response, terminal, permissions and storage dialogs
  verified.
- `scripts/android-e2e.sh`: 4/4 PASS on the fixed rootfs.

## Artifact

- Asset: `dshd-android-release.apk`
- Size: 166,796,271 bytes
- SHA-256: `06de78a72069491922342fe44bd224be20b2aa1b9bb35e1e5f7c6739e1bd8c81`
