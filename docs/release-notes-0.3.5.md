# DSHD for Android 0.3.5

This release ships the runtime hardening merged from PR #11 on top of the
Ubuntu 26.04 / Cortex 1.30.2 rootfs pipeline.

## Highlights

- Rootfs installation: single-flight guard, Host stop before replacement,
  rollback, path/symlink/hardlink traversal protection, entry and size caps,
  mandatory SHA-256, free-space pre-check.
- Tar long-link NUL padding fix for Ubuntu CA certificate symlinks.
- Chromium 92 polyfills required by the dsh 0.2.2-rc.1 frontend.
- Host sticky-service recovery, stale-restart guard and bridge credential
  republish.
- WebView origin/debug hardening; rotation during rootfs install no longer
  recreates the activity.
- Provider key migration accepts unquoted YAML; Keystore failures self-heal.
- AGP 9.5.3, Gradle 9.7.1, compileSdk 37.2; targetSdk remains 28.
- Android versionCode 8.

The APK is built and signed by GitHub Actions from the source-built Ubuntu
26.04 rootfs. No local APK is uploaded.

- Asset: `dshd-android-release.apk`
- Size: 166,248,367 bytes
- SHA-256: `46bb733c19581195cfb64db76aa8641526b0b1100c888a8aec69c61e91cc870b`
