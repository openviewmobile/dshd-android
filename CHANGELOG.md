# Changelog

## Unreleased

- Upgrade to Android Gradle Plugin 9.5.3 and Gradle 9.7.1. Kotlin now comes
  from AGP's built-in Kotlin support; the separate `org.jetbrains.kotlin.android`
  plugin is no longer applied.
- Build against Android 17.2 (API 37.2); `targetSdk` stays at 28 because the
  glibc rootfs is executed from app-private storage.
- Harden rootfs installs: process-wide single-flight guard, stop the Host before
  replacing the tree, restore the previous rootfs when the new archive is
  unusable, reject path/symlink/hardlink traversal, cap archive entries/size,
  require a 64-hex SHA-256 for downloads and pre-check free space.
- Recover a killed Host service (`START_STICKY` with a null intent) and guard
  against stale restart threads; republish the Android bridge credentials before
  every Host start.
- WebView hardening: DevTools only in debug/opt-in builds, strict loopback
  origin check and external links opened outside the WebView.
- Provider keys that can no longer be decrypted now fall back to the setup form
  instead of trapping the app.
- Add JVM tests for tar path rules and provider profile generation.
- Add the Chromium 92 polyfills required by the dsh 0.2.2-rc.1 frontend
  (`Promise.withResolvers`, `AbortSignal.any/timeout`, `Object.hasOwn`,
  `Array.prototype.findLast/findLastIndex`); without them the new rootfs
  rendered a non-interactive workspace picker.
- Fix tar long-link metadata (NUL padding) so Ubuntu CA certificate symlinks
  install correctly; surface rootfs install errors instead of replacing them
  with the generic setup screen.
- Rootfs build: install `git`/`perl`, extract Node on the host, use host
  networking plus configurable DNS, and verify the built archive in CI.
- Refresh 0.3.4 docs (Ubuntu 26.04, rootfs build chain, release/tag defaults).

## 0.4.1 — 2026-12-15

- Remove the `[inert] { pointer-events: none }` rule from the Chromium 92
  polyfill; the onboarding modal is portaled under the app root, so the rule
  made Continue unclickable on a fresh profile.
- versionCode 14.

## 0.4.0 — 2026-12-15

- Fix plugin detail pages by tolerating missing session scope adapters.
- Polyfill `URL.canParse` for Chromium 92.
- Launch the SenseVoice worker with the rootfs Node binary; `process.execPath`
  is the ELF loader under Android and previously caused "invalid ELF header".
- Verified voice recording and the recognition pipeline on the physical phone
  (silence correctly reports "no speech recognized").
- versionCode 13.

## 0.3.9 — 2026-12-13

- Add DejaVu fonts to the source-built rootfs so LibreOffice wasm can render
  Office documents.
- Verified `.docx` preview on the physical phone.
- versionCode 12.

## 0.3.8 — 2026-12-13

- Add an `HTMLElement.inert` polyfill for Chromium 92.
- Make the preview-notice acknowledgement fail-safe with a timeout instead of
  leaving Continue permanently disabled.
- Restore the WelcomeNotice UI; remove the 0.3.7 blanket suppression.
- versionCode 11.

## 0.3.7 — 2026-12-12

- Disable the legacy dsh WelcomeNotice modal that blocked touch input on the
  Huawei WebView 12 build.
- Keep the Chromium 92 static-block / AbortSignal / cache fixes from 0.3.6.
- versionCode 10.

## 0.3.6 — 2026-12-12

- Fix Chromium 92 / Huawei WebView 12 frontend compatibility: replace ES2022
  class static blocks, add `AbortSignal.throwIfAborted`, and shim the API
  gateway browser client.
- Clear WebView cache/history after a rootfs upgrade so the new frontend is
  not masked by the previous cached page.
- Rebuild the rootfs from the fixed Ubuntu 26.04 source pipeline.
- versionCode 9.

## 0.3.5 — 2026-12-11

- Merge the 0.3.4 runtime hardening work: rootfs install single-flight and
  rollback, tar path traversal protection, Chromium 92 polyfills, Host
  recovery, WebView origin/debug hardening and JVM tests.
- AGP 9.5.3 / Gradle 9.7.1 / compileSdk 37.2.
- versionCode 8.

## 0.3.4 — 2026-12-11

- Rootfs base is now built from the official `ubuntu:26.04` Docker image using
  the Cortex bootstrap method, instead of extracting a prebuilt rootfs from an
  APK. The pipeline pins Cortex v1.30.2, Node 24.22.2, npm 11.19.1,
  pnpm 10.34.9 and dsh 0.2.2-rc.1.
- Ubuntu 26.04 LTS / glibc 2.43; Cortex 1.30.2 hook; versionCode 7.
- Domestic-first mirrors for Docker, Ubuntu ports, Node and npm
  (`docker.m.daocloud.io`, USTC, npmmirror).
## 0.3.3 — 2026-11-21

- Migrate the native Android shell from Java to Kotlin (`MainActivity`,
  `BootOverlay`, `HostKeepAliveService`, `RootfsInstaller`, bridges, provider
  and storage helpers). Behavior, UI, intents and storage layout are unchanged;
  the signed Kotlin build passes the 4/4 device E2E.
- Kotlin DSL + version catalog, `jvmToolchain(17)`, ktlint, detekt and
  `testDebugUnitTest`; CI runs all of them before building the APK.
- VersionCode 6; standard root-level Gradle layout, Kotlin DSL and AGP 8.13.1.

## 0.3.2 — 2026-11-10

- Fix blank text/embedded-font PDF pages with a native Android `PdfRenderer`
  bridge; keep PDF.js for page count and zoom, with the old path as fallback.
- Fix the 320 CSS px composer placeholder with a short, fully visible hint.
- Replace the white/flashy launch with a branded dark boot overlay, staged
  status copy, rootfs byte progress and a smooth reveal after the WebUI is ready;
  add a matching Android 12 splash/window background and dark native tabs.
- Bump the embedded rootfs to `fixed22-nativepdf` (143 MB, 144 MB APK,
  versionCode 5).
- Replace the mixed-language demo with separate Chinese-only and English-only
  three.js motion videos and neural narration.
- Name the product explicitly: DSHD = **DeepSeek Harness Desktop**; the launch
  screen subtitle now shows the full name.
- Reduce boot-overlay redraw work, start readiness probing at first paint, and
  document cold/warm startup timings in `docs/startup-performance.md`.
- Add 16:9 English/Chinese YouTube promos, thumbnails and upload metadata.

## 0.3.1 — 2026-11-10

- Embed the patched `fixed21-compat` rootfs by default (140 MB APK).
- Fix Chromium 92 compatibility for the terminal, document/PDF preview and
  `dsh-resource://` file addresses.
- Provider settings: keep the current API key when the field is blank,
  prefill the saved base URL/model, add a visible Back action and Android
  back handling; strip accidental quotes from saved values.
- Make the narrow-screen document path wrap instead of hiding its beginning.
- Add Apache-2.0 license, NOTICE, third-party inventory and GitHub templates.

## 0.3.0 — 2026-11-10

- Embed the rootfs in the APK; import on first launch.
- Preserve `.dsh`, Documents, workspace, SSH/GPG and npm config across APK
  rootfs upgrades; version the embedded image by SHA-256.
- Add the small `DSHD_EMBED_ROOTFS=none` APK variant.
- Fix attachment chooser, Android bridge paths and mobile settings layout.

## 0.2.x

- Native Android shell, Cortex/Node/dsh host, first-run provider setup,
  runtime permissions with high-risk confirmation, storage switching,
  E2E harness and release checks.
