# Rootfs 制作链（完整包内置运行时）

本文整理 DSHD Android APK 中 `assets/rootfs.tar.xz` 的来源、加工步骤、校验值和
当前不可完全复现的部分。

> 当前实现：`scripts/build-rootfs-source.sh` 使用 Cortex 的构建方法，从官方
> `ubuntu:26.04` arm64 Docker 镜像生成基础 rootfs，再安装 Node 24、dsh 和
> Android 补丁。**不再从 Cortex APK 或旧 DSHD APK 中提取 rootfs。**
>
> 基础 Ubuntu 镜像本身仍来自 Docker Hub；仓库固定了 Cortex 1.30.2、Node、dsh 版本，
> 但 Ubuntu apt 包版本仍受构建日期影响。
>
> 本地构建默认使用 `--network host` 和 CN DNS（`223.5.5.5`），避免 Docker bridge
> 的 DNS 在部分网络下无法解析 Ubuntu/Node 源；CI 通过 `DOCKER_DNS` 切到
> `8.8.8.8 1.1.1.1`。

## 1. 总览

```text
ubuntu:26.04 (linux/arm64, Docker)
  + Cortex v1.30.2 hook / extra-rootfs overlay
       │  apt-get update / upgrade
       ▼
Ubuntu 26.04 glibc 2.43 用户态
       │  Node 24.22.2 + npm 11.19.1 + pnpm 10.34.9
       │  + @deepseek-ai/dsh 0.2.2-rc.1 + Android bridge
       ▼
兼容补丁（Chromium 92 / mobile / app-boot / fs / attachment）
       │  strip Node、删非 arm64 预编译、删缓存
       │  scripts/pack-rootfs.sh
       ▼
dist/dshd-rootfs-source.tar.xz
       │  DSHD_EMBED_ROOTFS=... scripts/build-release-apk.sh
       ▼
APK assets/rootfs.tar.xz（xz 原样存储，不再二次压缩）
       │  RootfsInstaller 首次启动流式解包
       ▼
App 私有 files/rootfs
```

## 2. 基础镜像：从 ubuntu:26.04 构建

- 来源：官方 Docker 镜像 `ubuntu:26.04`（`linux/arm64`），按 Cortex v1.30.2
  的构建方法生成；不是从 Cortex APK 提取。
- 用户态：Ubuntu 26.04 arm64，glibc 2.43。
- 运行机制：Cortex 的 `libcortex-hook.so` 把 `/usr`、`/etc`、`/home` 等逻辑路径
  重定向到 App 私有目录；glibc ELF 直接在 Android 内核上运行，不使用 PRoot/VM。
- targetSdk 28 是刻意的：允许从 App 私有目录执行 glibc loader 和 Node。
- 许可证：Cortex Apache-2.0；Ubuntu 包按各自许可证分发，见 `NOTICE` 和
  `docs/third-party.md`。

当前由 `scripts/build-rootfs-source.sh` 自动执行：
`ubuntu:26.04` 容器 → 复制 Cortex 风格 overlay/hook → `apt-get update/upgrade`
→ 安装 Node/dsh → `docker export` → Cortex linker patch → DSHD 补丁 → xz。


## 2.1 Cortex 基础 rootfs 的上游构建方式

DSHD 的 base 来自 **Cortex v1.30.2**（Ubuntu 26.04 LTS / glibc 2.43）。
Cortex 不是用 `debootstrap` 手搓一个最小系统，而是在 GitHub Actions 里用
**官方 Ubuntu Docker 镜像 + 多架构 QEMU + 额外 overlay** 生成 bootstrap：

```text
ubuntu:26.04 (linux/arm64, linux/arm/v7)
  + extra-rootfs overlay
  + libcortex-hook.so
  → apt-get update / upgrade
  → 清理 apt/dpkg 缓存
  → docker export
  → patch-bootstrap-ld.py
  → zstd -19
  → bootstrap-arm64.tar.zst
  → 放进 Cortex APK 的 assets/
```

### 2.1.1 编译 Cortex hook

Cortex 先交叉编译两个 `libcortex-hook`：

- `aarch64-linux-gnu-gcc` → `libcortex-hook-arm64.so`
- `arm-linux-gnueabihf-gcc` → `libcortex-hook-arm.so`

hook 是 ELF 的 `LD_PRELOAD` 库，负责把 `/usr`、`/etc`、`/home` 等逻辑路径
重定向到 App 私有目录。CI 会检查 16 KB page alignment 和 glibc 版本上限
（v1.30.2 是 `<= 2.43`）。

### 2.1.2 准备 extra-rootfs overlay

在 `docker cp` 之前，CI 先构造一个 `extra-rootfs/`，内容包括：

- **APT**：`APT::Sandbox::User "root"`、关闭 APT seccomp、强制 IPv4、
  禁用翻译/语言包；
- **Ubuntu ports 源**：`noble`、`noble-updates`、`noble-backports`、
  `noble-security`；
- **包版本 pin**：把 `libc6`、`libc-bin`、`libc-dev-bin`、`locales` 固定住，
  防止 apt 升级到与 Android seccomp 不兼容的版本；
- **CA 证书**：`cacert.pem` + 多个 `cert.pem`/`ca-bundle.crt` 路径；
- **Ubuntu keyring**：archive/cloudimage/removed-keys 等 `.gpg`；
- **dpkg 表**：`cputable`、`tupletable`、`triplettable`；
- **系统配置**：`/etc/passwd`、`/etc/group`、`hosts`、`resolv.conf`、
  `nsswitch.conf`、`/etc/profile.d/01cortex.sh`；
- **容器维护工具 stub**：`ldconfig`、`start-stop-daemon`、`policy-rc.d`、
  `systemd-*` 等，避免容器内脚本在 Android 上做不该做的事；
- **Cortex 服务包装**：`scripts/setup-extra-rootfs.sh` 写入
  `/usr/local/bin/service`、autostart 等。

这些 overlay 决定了 rootfs 在 Android 上能不能跑、apt 能不能用、以及哪些
libc 包不能被升级。

### 2.1.3 在官方 Ubuntu 容器里更新

核心命令对应 v1.30.2 的 workflow：

```bash
docker pull --platform linux/arm64 ubuntu:26.04
CID=$(docker create --platform linux/arm64 ubuntu:26.04 sleep 1800)

docker cp libcortex-hook-arm64.so "$CID":/usr/lib/libcortex-hook.so
docker cp extra-rootfs/. "$CID":/
docker start "$CID"

docker exec "$CID" apt-get update
docker exec "$CID" apt-get -y --no-install-recommends upgrade
docker exec "$CID" apt-get clean
```

随后清理：

- `/var/cache/apt/archives/*.deb`
- `/tmp/*`
- `/var/lib/apt/lists` 下的 `*_Packages`
- apt/dpkg lock 文件

最后：

```bash
docker stop "$CID"
docker export "$CID" > app/src/main/assets/bootstrap-arm64.tar
```

`docker export` 导出的是容器**扁平化 rootfs**，不是 Docker image；这正是
Cortex 需要塞进 APK 的 bootstrap tar。

### 2.1.4 patch-bootstrap-ld.py

导出的 tar 还不能直接在 Android 上跑。`scripts/patch-bootstrap-ld.py` 做三件关键事：

1. **绕过 Android seccomp 不支持的 syscall**
   - `set_robust_list`：改成 NOP；
   - `clone3`：改成返回 `ENOSYS`；
   - `rseq`：改成返回 `ENOSYS`。
   这些补丁同时扫 ELF 的可执行段，覆盖 glibc 和一些静态/动态二进制。

2. **去掉 `/home/ubuntu`，把绝对符号链接改成相对链接**
   避免 Docker 基础镜像里的用户目录和绝对路径在 Android 上出错。

3. **在 dpkg status 中 hold 住 libc 相关包**
   - `libc6`
   - `libc-bin`
   - `libc-dev-bin`
   - `locales`
   这样用户之后 `apt upgrade` 时不会把 Cortex 补过的 glibc 升回不兼容版本。

### 2.1.5 zstd 压缩和 APK 内置

```bash
zstd -19 -T0 --rm -f \
  app/src/main/assets/bootstrap-arm64.tar \
  -o app/src/main/assets/bootstrap-arm64.tar.zst
```

Cortex 把所有架构的 bootstrap 放进 APK assets；发布时再按 APK 架构裁掉另一
架构的 asset，并用 `zipalign`/`apksigner` 处理。

Cortex App 首次启动时由 `BootstrapManager` 从 `assets/bootstrap-arm64.tar.zst`
解包，设置 owner/mode，然后写入 `.cortex_version`。

### 2.1.6 版本差异与可复现性

- DSHD 使用的是 **Cortex v1.30.2** 的 Ubuntu 26.04 rootfs；
- Cortex 当前 main 已切到 **Ubuntu 26.04 LTS / glibc 2.43**，构建流程类似，
  但基础镜像、包版本和 pin 规则已经变化；
- 上游只用 `ubuntu:26.04` 标签，没有 pin 到 image digest；
- `apt-get update/upgrade` 的包版本随时间变化，没有 Ubuntu snapshot 日期；
- 因此即使同一份 workflow，不同日期构建出的 rootfs 也可能不同。

这也是为什么 DSHD 记录的是 **具体 rootfs 归档 SHA-256**，而不是一句
“Ubuntu 26.04”。

上游参考：

- Cortex 仓库：<https://github.com/ssfuisu/cortex>
- v1.30.2 workflow：  
  <https://github.com/ssfuisu/cortex/blob/v1.30.2/.github/workflows/build-release.yml>
- linker/status patch：  
  <https://github.com/ssfuisu/cortex/blob/v1.30.2/scripts/patch-bootstrap-ld.py>
- extra-rootfs：  
  <https://github.com/ssfuisu/cortex/blob/v1.30.2/scripts/setup-extra-rootfs.sh>
- 启动解包逻辑：  
  <https://github.com/ssfuisu/cortex/blob/v1.30.2/app/src/main/java/org/cortex/terminal/runtime/BootstrapManager.kt>

## 3. Runtime Provision（已由脚本自动执行）

`build-rootfs-source.sh` 在 Ubuntu 容器内安装运行时，最终目录：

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
- Node 在构建主机上先解压，再 `docker cp` 进容器，避免 QEMU 下 GNU tar
  的 `openat` 兼容问题；容器只负责 apt 和 npm；
- 安装 `git`、`perl`、`openssh-client` 等 agent 常用工具；
- 删除测试期的 npm/apt 缓存，避免把本机历史带进发布包。

运行时版本和安装命令现在都写在脚本中：Node 24.22.2、npm 11.19.1、
pnpm 10.34.9、`@deepseek-ai/dsh@0.2.2-rc.1`；npm 安装脚本使用
`--allow-scripts`，确保 node-pty、koffi 等原生模块生成。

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
DSHD_EMBED_ROOTFS=dist/dshd-rootfs-source.tar.xz \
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

`Build rootfs from Ubuntu source` workflow 直接上传
`dshd-rootfs-source.tar.xz` + `.sha256` 作为 workflow artifact；
`publish-rootfs.yml` 仍可把某个已签名 APK 里的 `assets/rootfs.tar.xz` 抽出来，
作为可复现构建的 rootfs 资产发布：

```bash
unzip -p dshd-android-release.apk assets/rootfs.tar.xz > \
  dshd-rootfs-source-sanitized.tar.xz
```

历史资产 `rootfs-0.3.2`（149,726,672 bytes，SHA-256 `0c91ec90…86b35`）来自
0.3.2 APK；0.3.4 起不再从旧 APK 提取，rootfs 由源码构建生成。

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
| Cortex 基础 rootfs 获取 | 是（依赖 Docker tag） | `scripts/build-rootfs-source.sh`，从 `ubuntu:26.04` 生成 |
| Node/dsh 安装 | 是（版本固定） | 脚本安装 Node 24.22.2、npm/pnpm、dsh 0.2.2-rc.1 |
| 兼容补丁 | 是 | 脚本齐全，依赖已安装的 dsh 目录 |
| strip/裁剪 | 是 | `slim-rootfs.sh` |
| 脱敏打包 | 是（需人工抽查） | `pack-rootfs.sh` + 归档检查 |
| 嵌入/签名 APK | 是 | Gradle + GitHub Actions |
| 从 APK 提取公开 rootfs | 是 | `publish-rootfs.yml` |

如果要做到真正“一键从零重建”，下一步应补：

1. 把 `ubuntu:26.04` 固定到 image digest，避免 tag 漂移；
2. 固定 Ubuntu snapshot/apt 包版本；
3. 把全部补丁串成幂等 pipeline；
4. 用固定 owner/time 的确定性 tar，并生成 SBOM；
5. 在 CI 中做 secret scan 和归档内容检查。
