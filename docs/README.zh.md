# Android 项目文档

项目入口与快速开始见 [../README.zh.md](../README.zh.md)（中文）或 [../README.md](../README.md)（English）。

| 文档 | 内容 |
|---|---|
| [architecture.md](architecture.md) | APK/rootfs/Host/WebView 架构、启动链路、安全边界 |
| [packaging.md](packaging.md) | 包名、图标、release 签名、屏幕适配、SD 卡工作区 |
| [permissions.md](permissions.md) | Android 权限矩阵、权限中心、agent 原生桥与不接入清单 |
| [testing.md](testing.md) | 真机 E2E、验收矩阵、复跑方式 |
| [../evidence/android-acceptance-0.3.2.md](../evidence/android-acceptance-0.3.2.md) | 0.3.2 逐屏验收、修复与已知问题 |
| [third-party.md](third-party.md) | 第三方组件与再分发清单 |
| [demo.md](demo.md) | 首次使用 GIF/中英文语音演示的素材与重建方法 |
| [release.md](release.md) | 构建、签名、rootfs 托管、发布门禁 |
| [rootfs-build.md](rootfs-build.md) | 从 Ubuntu 26.04 源码构建 rootfs、补丁与可复现性说明 |
| [full-release.md](full-release.md) | 完整内置 rootfs APK 的 GitHub Actions 发布流程 |
| [release-notes-0.3.4.md](release-notes-0.3.4.md) | 0.3.4 发布说明与下载校验值 |
| [release-notes-0.3.2.md](release-notes-0.3.2.md) | 0.3.2 发布说明与下载校验值 |
| [startup-performance.md](startup-performance.md) | 启动耗时测量、优化与后续空间 |
| [public-repo-security.md](public-repo-security.md) | 公开仓库安全/隐私审计与清理记录 |
| [github-release-checklist.md](github-release-checklist.md) | GitHub 发布物料、校验、阻塞项 |
| [youtube-promo.md](youtube-promo.md) | YouTube 中英文宣传片、标题/简介/缩略图 |
| [rootfs-size.md](rootfs-size.md) | rootfs 体积构成、strip/裁剪审计与可选变体 |
| [research/device-local-runtime.md](research/device-local-runtime.md) | 设备本地运行方案（Termux/PRoot/Cortex） |
| [research/android-device-audit.md](research/android-device-audit.md) | Android 真机审计与产品化限制 |
| ../evidence/android-acceptance-2026-11-10.md | 首次全量验收与证据索引 |
| ../evidence/android-iteration-2026-11-10.md | 0.2.0–0.3.0 图标/签名/存储/权限/内置 rootfs 增量验收 |
| ../evidence/android-permissions-2026-11-10.txt | 权限、二次确认与原生桥真机验证原始记录 |
| [adr/](adr/) | 与本项目相关的 ADR（直接 APK 分发、全本地范围） |
