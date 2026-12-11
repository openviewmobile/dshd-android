# Android 验收证据索引（2026-11-10）

仓库只保留经过筛选的少量截图；早期迭代中约 20 张 `ui-*.png` 未随公开仓库发布，
原链接已失效。需要复现时请按 [testing.md](../docs/testing.md) 的矩阵在真机重跑。

## 0.3.3

- 启动覆盖层（英文）：`acceptance-0.3.3/05-startup-overlay-en.png`
- 对话工作区（英文，E2E 冒烟测试会话）：`acceptance-0.3.3/04-chat-en.png`

## 0.3.2

- 原生 PDF 渲染：`acceptance-0.3.2/01-pdf-text-native.png`
- 320 CSS px PDF：`acceptance-0.3.2/02-pdf-text-320.png`
- 320 CSS px composer：`acceptance-0.3.2/03-320-placeholder.png`
- 对话工作区（中文，E2E 冒烟测试会话）：`acceptance-0.3.2/04-chat-normal.png`
- 启动覆盖层（中文）：`acceptance-0.3.2/05-startup-overlay.png`

## 文本证据

| 主题 | 文件 |
| --- | --- |
| 权限矩阵 | `android-permissions-2026-11-10.txt` |
| Host 恢复 | `android-host-recovery.txt` |
| 服务与 Host | `android-service-host.txt` |
| 发布 E2E / 签名 / 就绪检查 | `android-release-e2e.txt`、`android-release-signing.txt`、`android-release-readiness*.txt` |
| UI 修复记录 | `android-ui-fixes.txt`、`ui-screens.txt` |
| Provider / 存储 / rootfs | `android-provider-settings.txt`、`android-rootfs-url.txt`、`android-resume-download.txt` |

> 截图中的 `E2E-OK` 是自动化冒烟测试的固定回复，不代表产品演示内容。
