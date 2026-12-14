# DSHD for Android 0.4.0

## Fixes

- Plugin detail pages no longer crash when a `session-maybe` scope adapter is
  temporarily absent.
- Added `URL.canParse` for Chromium 92.
- SenseVoice speech worker now launches with the rootfs Node binary. Under the
  Android loader `process.execPath` points at `ld-linux`, which made the worker
  fail with `invalid ELF header`.
- Voice input pipeline VERIFIED on the physical phone through recording and
  recognition (silence reports no speech).
- Android versionCode 13.

## Artifact

- Asset: `dshd-android-release.apk`
- Size: 167,561,067 bytes
- SHA-256: `c21554e168477767671047ab10f3a6b29e49626d146cad8afc28f8b1d1b78c02`
