# Full embedded-rootfs APK release

The normal `Android APK` workflow builds a **lite debug APK** for every push.
`Full APK release` builds the rootfs from the official Ubuntu 26.04 Docker
image, embeds it, signs the APK, and attaches it to a GitHub Release.
**No local APK is uploaded and no prebuilt rootfs is downloaded.**

The same pipeline runs locally: `scripts/build-rootfs-source.sh` produces the
archive and `scripts/build-release-apk.sh` embeds and signs it. GitHub Actions
is used for the production signing secrets and for publishing, not because
local builds are unsupported.

## Prerequisites

Repository secrets:

- `ANDROID_KEYSTORE_BASE64` — base64 of the release `.jks`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

GitHub-hosted runners must provide Docker and QEMU (the workflow installs QEMU).
The rootfs build uses `scripts/build-rootfs-source.sh`, which pins Cortex
v1.30.2, Ubuntu 26.04, Node 24.22.2, npm 11.19.1, pnpm 10.34.9 and dsh 0.2.2-rc.1.

## Run

From GitHub: **Actions → Full APK release → Run workflow**. Enter the release
tag (for example `v0.3.4`). The workflow refuses to run when the tag does not
match `versionName` in `app/build.gradle.kts` or does not exist on `origin`.
It also refuses to replace an APK already attached to that release unless
`allow_overwrite` is enabled, so bump `versionCode` / `versionName` and create a
new tag for every public build. The workflow:

1. builds `dist/dshd-rootfs-source.tar.xz` from `ubuntu:26.04` using the Cortex
   overlay, hook, linker patches and DSHD runtime;
2. decodes the keystore into the runner temp directory;
3. builds `assembleRelease` with `DSHD_EMBED_ROOTFS` via
   `scripts/build-release-apk.sh`;
4. verifies the APK signature and writes a SHA-256 file;
5. uploads a workflow artifact;
6. attaches the APK and checksum to the GitHub Release.

The signing password is passed only through environment variables and is never
printed. Keep an offline keystore backup before using this for production.
