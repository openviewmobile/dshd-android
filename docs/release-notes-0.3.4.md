# DSHD for Android 0.3.4

## Download

| Asset | Size | SHA-256 |
| --- | --- | --- |
| `dshd-android-release.apk` (embedded runtime, release-signed) | 153,197,713 bytes | `56acd586cb8ed6205906dce2045c12e7f9bd75cc56caf61cc4638d9c2806d058` |

This release upgrades the embedded Linux base to **Ubuntu 26.04 LTS** and
rebuilds the rootfs from the official Docker image using the Cortex bootstrap
method.

## Runtime

- Ubuntu 26.04.1 LTS, glibc 2.43
- Cortex v1.30.2 hook/bootstrap configuration
- Node.js 24.22.2
- npm 11.19.1 / pnpm 10.34.9
- dsh 0.2.2-rc.1
- Android `versionCode` 7

## Build

The rootfs is no longer extracted from a prebuilt APK. The
`Build rootfs from Ubuntu source` workflow and
`scripts/build-rootfs-source.sh` build it from `ubuntu:26.04`, then embed it
into the signed APK.

Domestic mirrors are used by default for Docker, Ubuntu ports, Node and npm:
`docker.m.daocloud.io`, USTC, and npmmirror.

## Verification

- Rootfs chroot: Node, npm, dsh and glibc 2.43 verified.
- APK build and signature verified locally.
- Device E2E: pending (no Android device attached during this build).

## Notes

The first unpack remains about 2 GB, and the APK is still sideload-only.
Prompts and file context go to the model endpoint configured by the user.
