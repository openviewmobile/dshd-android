# DSHD for Android 0.3.6

This release fixes the Chromium 92 / Huawei WebView blank-screen regression found
on the physical LGE-AN10 test phone.

## Fixes

- Replace unsupported ES2022 class static blocks in the dsh Vite bundle.
- Add `AbortSignal.throwIfAborted` to the frontend and browser plugin clients.
- Clear WebView cache/history after rootfs replacement.
- Source-build the Ubuntu 26.04 rootfs with the corrected compatibility patches.
- Android versionCode 9.

## Verification

- `ktlintCheck`, `detekt`, unit tests and debug/release builds pass.
- Physical phone: fresh rootfs unpack, provider, chat UI and terminal verified.
- `scripts/android-e2e.sh`: 4/4 PASS on the physical phone.
