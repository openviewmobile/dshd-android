# Build and release provenance

This page records how the public 0.3.5 APK was produced. All artifacts were
built and signed by GitHub Actions; no local APK was uploaded.

## Production APK

| Item | Value |
| --- | --- |
| Release | <https://github.com/openviewmobile/dshd-android/releases/tag/v0.3.5> |
| Asset | `dshd-android-release.apk` |
| Size | 166,248,367 bytes |
| SHA-256 | `46bb733c19581195cfb64db76aa8641526b0b1100c888a8aec69c61e91cc870b` |
| Signing certificate | DSHD Project Release, SHA-256 `1C:98:8D:F8:9D:62:51:A1:B6:C8:AA:1D:74:C3:5F:4C:39:4A:0E:C0:CF:52:A9:4A:A9:B6:AD:F3:EF:4D:36:EC` |
| Rootfs | Built from `ubuntu:26.04` / Cortex 1.30.2; hash recorded in the workflow artifact |

## Source and build chain

1. The **full APK** was built and signed by the `Full APK release` workflow at
   <https://github.com/openviewmobile/dshd-android/actions/runs/48782795501>
   from commit `dc0103b`; the APK was later
   attached to the `v0.3.5` release, whose tag is aligned with the current
   source after documentation updates (payload unchanged).
2. It built the rootfs from `ubuntu:26.04` with `scripts/build-rootfs-source.sh`
   (Cortex 1.30.2 hook/overlay, Node 24.22.2, dsh 0.2.2-rc.1), then built
   `assembleRelease` and signed it with the release keystore from GitHub
   Actions Secrets. No prebuilt rootfs was downloaded.
3. The production-signed APK and its SHA-256 file were uploaded to the
   `v0.3.5` Release. A local 0.3.5 build was compiled and signed; the arm64
   emulator E2E was previously verified for 0.3.4. Physical-device E2E was not
   repeated for this release.
4. Later documentation commits do not change the APK payload.

## Verification

```bash
sha256sum dshd-android-release.apk
# 46bb733c19581195cfb64db76aa8641526b0b1100c888a8aec69c61e91cc870b

apksigner verify --print-certs dshd-android-release.apk
unzip -l dshd-android-release.apk | grep assets/rootfs.tar.xz
unzip -p dshd-android-release.apk assets/rootfs.tar.xz | sha256sum
# compare with the hash printed by the Full APK release workflow
```

## Reproducibility and limitations

- The full build is reproducible from the `rootfs-0.3.2` asset and the
  repository secrets while both remain available.
- Keep an offline backup of the release keystore; losing it prevents future
  upgrades.
- The SBOM at [../sbom.spdx.json](../sbom.spdx.json) is a manual inventory and
  does not replace the license files inside the rootfs.
