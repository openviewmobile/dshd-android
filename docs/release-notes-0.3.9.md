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
