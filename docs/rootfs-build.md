# Rootfs 制作链（完整包内置运行时）

本文整理 DSHD Android APK 中 `assets/rootfs.tar.xz` 的来源、加工步骤、校验值和
当前不可完全复现的部分。

> 结论先说：**它不是仓库里的 debootstrap 脚本从零生成的**。当前 rootfs 来自
> Cortex 的 Ubuntu 24.04 arm64 用户态，在设备上 provision 出 Node 24 + dsh，
> 再经过兼容补丁、裁剪、脱敏和打包得到。仓库能复现“从已有 rootfs 到 APK”的
> 加工和构建，但还不能从 Ubuntu 基础镜像一键重建整套运行时。

## 1. 总览

```text
Cortex APK（Apache-2.0）
  └─ Ubuntu 24.04 arm64 glibc rootfs
       │  复制到测试机 /data/data/com.dshd.android/files/rootfs
       ▼
Node 24 + npm/pnpm + @deepseek-ai/dsh + Android bridge
       │  兼容补丁（Chromium 92 / mobile / app-boot / fs / attachment）
       ▼
strip + 删非 arm64 预编译 + 删缓存
       │  scripts/pack-rootfs.sh
       ▼
fixed22-nativepdf tar.xz（约 143 MB）
       │  DSHD_EMBED_ROOTFS=... scripts/build-release-apk.sh
       ▼
APK assets/rootfs.tar.xz（xz 原样存储，不再二次压缩）
       │  RootfsInstaller 首次启动流式解包
       ▼
App 私有 files/rootfs
```

## 2. 基础镜像：Cortex 的 Ubuntu 24.04

- 来源：Cortex Android APK（`org.cortex.terminal`）的
  `/data/data/org.cortex.terminal/files/cortex`。
- 用户态：Ubuntu 24.04 arm64，glibc。
- 运行机制：Cortex 的 `libcortex-hook.so` 把 `/usr`、`/etc`、`/home` 等逻辑路径
  重定向到 App 私有目录；glibc ELF 直接在 Android 内核上运行，不使用 PRoot/VM。
- targetSdk 28 是刻意的：允许从 App 私有目录执行 glibc loader 和 Node。
- 许可证：Cortex Apache-2.0；Ubuntu 包按各自许可证分发，见 `NOTICE` 和
  `docs/third-party.md`。

`scripts/install-cortex-rootfs.sh` 做的是复制和初始修补，不负责从 Ubuntu 镜像
创建这个基础 rootfs。

## 3. Runtime Provision（历史步骤，未完全脚本化）

在 Cortex 终端中把运行时装进 rootfs，最终目录：

```text
/opt/node24/                         # 官方 Linux arm64 Node 24
  bin/node                           # strip 后约 99 MB
  lib/node_modules/npm
  lib/node_modules/pnpm
  lib/node_modules/@deepseek-ai/dsh  # dsh 本体
    lib/bin.js
    node_modules/@deepseek-ai/dsh-web-frontend
    node_modules/@deepseek-ai/dsh-app-boot
    ...
/home/                               # HOME
```

然后：

- 写入 `home/.dsh` 的 profile 骨架；
- 安装 `@deepseek-ai/dsh` 及其前端、原生依赖；
- 加 `xdg-user-dir` shim，让默认 Workspace 指向 `$HOME/Documents`；
- 安装 `@deepseek-ai/dsh-android-bridge` 插件；
- 删除测试期的 npm/apt 缓存，避免把本机历史带进发布包。

**复现缺口**：Node 24 的获取、`npm install`/`pnpm`、dsh 版本锁定和 Cortex 基础
镜像获取没有形成单一脚本；这是当前 rootfs 制作链最不“可复现”的一段。

## 4. 兼容补丁

发布版 rootfs 中的 dsh 前端和工具不能直接跑在 Android WebView / App 沙箱里，
需要以下补丁：

| 脚本 | 作用 |
| --- | --- |
| `scripts/patch-rootfs-webview.sh` | 把 Chromium 92 polyfill 写进 `dsh-web-frontend/dist/index.html` |
| `scripts/patch-rootfs-chromium92.sh` | 替换 terminal/PDF/resources 的兼容客户端 bundle |
| `scripts/patch-rootfs-mobile-css.sh` | 注入移动端 CSS 和 JS 修复 |
| `scripts/patch-rootfs-appboot.sh` | 修复 Android 上 root Include / HMR reload 取不到 loader 的问题 |
| `scripts/patch-rootfs-fs-search-paths.sh` | 把 `/home`、`/tmp` 的 rg 搜索路径映射到 `CORTEX_ROOT` |
| `scripts/patch-rootfs-attachment-android.sh` | 遇到 Android 不可读祖先目录时停止 fsync 向上遍历，避免附件上传 EACCES |
| `scripts/install-bridge-plugin.sh` | 安装模型可调用的 Android bridge 插件 |
| `scripts/install-cortex-rootfs.sh` | 复制 Cortex rootfs、加 xdg shim、替换前端、隐藏 settings WelcomeNotice |

这些脚本都假设目标 rootfs 已经存在，并且 `opt/node24/lib/node_modules/@deepseek-ai/dsh`
目录完整。

## 5. 裁剪与打包

### 5.1 strip / 删非 arm64 文件

`scripts/slim-rootfs.sh`：

- `strip --strip-unneeded opt/node24/bin/node`：118 MB → 99 MB；
- 删除 `node-pty` 的 win32/darwin/linux-x64 prebuild；
- 删除 pnpm 的 darwin/win32 reflink 和 x64 fastlist；
- 保留 `node-pty/prebuilds/linux-arm64` 和 pnpm arm64 路径；
- `--clean` 可选删除 source map/类型/测试/文档，但正式包默认不开启，以保留
  agent 的真实能力。

### 5.2 脱敏打包

`scripts/pack-rootfs.sh <rootfs-dir> <out.tar.xz>`：

- `COPYFILE_DISABLE=1 tar --no-xattrs` 避免 macOS AppleDouble/xattr 产生 `._*`；
- 排除运行态和本机数据：

```text
home/.dsh/sessions
home/.dsh/storages
home/.dsh/logs
home/.dsh/cache
home/.dsh/.credentials.yaml
home/.dsh/.anonymous-user-id
home/Documents/deepseek-harness/default-workspace/*
home/.npm/_cacache
home/.npm/_logs
var/cache/*
var/lib/apt/lists/*
var/log/*
tmp/*
```

- `.tar.xz` 使用 `xz -6 -T0`；`.tar.gz` 使用 `gzip -9`；
- 输出 SHA-256。

需要特别说明：这个脚本**不是通用的 secret scanner**。它没有显式排除
`home/.ssh`、`home/.gnupg`、`home/.npmrc` 等所有可能路径；发布前还需要人工
检查归档。当前 sanitized 归档中：

- 没有 `.ssh`；
- `.gnupg/trustedkeys.gpg` 只是可信公钥，不是私钥；
- `.npmrc` 只有 `registry=https://registry.npmmirror.com`，没有 token；
- 没有用户 sessions/storages/credentials。

## 6. 嵌入 APK

构建时：

```bash
DSHD_EMBED_ROOTFS=dist/dshd-rootfs-arm64-webview-pnpm-appboot-mobile-fixed22-nativepdf.tar.xz \
scripts/build-release-apk.sh
```

Gradle 的 `app/build.gradle.kts`：

1. 计算输入 rootfs 的 SHA-256，写入 `BuildConfig.ROOTFS_VERSION`；
2. `copyEmbeddedRootfs` 把归档复制到 generated assets，命名为 `rootfs.tar.xz`；
3. `androidResources { noCompress += "xz" }`，APK 内保持 xz 原样存储；
4. `RootfsInstaller` 用内嵌的 XZ 解码器和流式 tar 读取器解包，避免一次性解压
   到内存；
5. 解包完成后写 `files/rootfs.version`，值为该归档 SHA-256；升级时 hash 变化
   才替换 rootfs，并迁移 `.dsh`、Documents、workspace、SSH/GPG、`.npmrc` 等
   用户数据。

## 7. 公开发布的 sanitized rootfs

`rootfs-0.3.2` Release 中的文件：

```text
dshd-rootfs-arm64-webview-pnpm-appboot-mobile-fixed22-nativepdf-sanitized.tar.xz
149,726,672 bytes
SHA-256 0c91ec900505963afe6cb7e2240bd0161a1d59bd46dc1a6e3a397c7395b18635
```

它不是重新从目录打包，而是由 `.github/workflows/publish-rootfs.yml` 从生产签名
APK 中提取：

```bash
unzip -p dshd-android-release.apk assets/rootfs.tar.xz > ...-sanitized.tar.xz
```

这样公开的 rootfs 与 APK 内置运行时字节一致，可用于复现完整 APK 构建。

## 8. 0.3.3 的实际链路

- rootfs 输入：`rootfs-0.3.2` 资产，SHA-256 `0c91...`；
- 构建：`Full APK release` workflow
  <https://github.com/openviewmobile/dshd-android/actions/runs/44850733394>；
- APK：152,755,693 bytes；
- APK SHA-256：`031fc5a5c6931268f6582f7f3bab0a2de62c9e95cef27f87f5954c0ed0106292`；
- 签名：DSHD release key；
- 真机：LGE-AN10 / Android 12，安装 + E2E 4/4 通过。

## 9. 当前可复现性边界

| 阶段 | 仓库可复现 | 说明 |
| --- | --- | --- |
| Cortex 基础 rootfs 获取 | 否 | 需要 Cortex APK/设备提取 |
| Node/dsh 安装 | 否 | 历史手工 provision，无单一脚本 |
| 兼容补丁 | 是 | 脚本齐全，但依赖已有 dsh 目录 |
| strip/裁剪 | 是 | `slim-rootfs.sh` |
| 脱敏打包 | 部分 | `pack-rootfs.sh` + 人工归档检查 |
| 嵌入/签名 APK | 是 | Gradle + GitHub Actions |
| 从 APK 提取公开 rootfs | 是 | `publish-rootfs.yml` |

如果要做到真正“一键从零重建”，下一步应补：

1. 固定 Cortex 基础 rootfs 来源和 SHA-256；
2. 把 Node 24、pnpm、dsh 版本和安装命令写成脚本；
3. 把全部补丁串成幂等 pipeline；
4. 用固定 owner/time 的确定性 tar，并生成 SBOM；
5. 在 CI 中做 secret scan 和归档内容检查。
