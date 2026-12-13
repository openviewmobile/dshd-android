# DSHD for Android 0.3.9

This release fixes Office document preview.

## Fix

The source-built rootfs contained LibreOfficeKit but no fonts. The wasm
converter therefore failed with “No usable fonts were found”. DejaVu fonts are
now installed in the rootfs.

## Verification

- Physical phone: `dshd-test.docx` rendered correctly through LibreOfficeKit
  wasm to PDF.
- Android versionCode 12.

## Artifact

- Asset: `dshd-android-release.apk`
- Size: 167,497,283 bytes
- SHA-256: `5e07f1383689532b18b1d8473dae086d29a9247d11078fa14b289790277cfb1d`
