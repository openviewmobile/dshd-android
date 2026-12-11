# GitHub 发布物料清单（v0.3.4）

本清单按“公开仓库 + GitHub Release”整理。仓库已配置 remote
`https://github.com/openviewmobile/dshd-android`，0.3.4 已发布；以下只列
**当前状态**与下次发布前仍需完成的事项。不要为了填清单而提交 keystore、密码或
`dist/`。

## 1. 仓库基础信息

| 物料 | 状态 | 说明 |
| --- | --- | --- |
| 仓库 | ✅ | `openviewmobile/dshd-android`，公开 |
| 一句话描述 | ✅ | `DeepSeek Harness Desktop for Android - a local AI workstation in your pocket.` |
| Topics | ✅ | 见 `docs/github-repo-settings.md` |
| 默认分支 | ✅ | `main` |
| Social preview | ✅ | `docs/assets/social-preview.png`（1280×640） |
| README | ✅ | 英文默认 + 中文版 |
| 分支保护 | ⬜ | 要求 CI 通过、禁止直接 push main（需管理员在网页设置） |
| Secret scanning | ✅ | 仓库设置中已开启 |

## 2. 法律与第三方

| 物料 | 状态 | 说明 |
| --- | --- | --- |
| LICENSE | ✅ | Apache-2.0 |
| NOTICE | ✅ | 仓库与二进制再分发说明 |
| 第三方清单 | ✅ | `docs/third-party.md` |
| CODE_OF_CONDUCT | ✅ | `CODE_OF_CONDUCT.md` |
| CONTRIBUTING | ✅ | `CONTRIBUTING.md` |
| SECURITY | ✅ | `SECURITY.md` |
| 商标/非官方声明 | ✅ | README/NOTICE 已说明非 DeepSeek 官方应用 |

## 3. 发布产物

只上传需要的文件，不要把 `dist/` 全目录或中间 APK 上传。

| 产物 | 状态 | 说明 |
| --- | --- | --- |
| `dshd-android-release.apk` | ✅ | 内置 rootfs，153,197,713 字节（约 146 MB） |
| `dshd-android-release.apk.sha256` | ✅ | `56acd586…6d058`，与 0.3.4 正文一致 |
| rootfs 归档 | ✅ | 由 `build-rootfs-source.sh` 生成，release job 内构建，不再依赖独立资产 |
| 签名证书指纹 | ✅ | 见 `docs/release.md` |
| 发布 keystore 离线备份 | ⬜ **阻塞项** | 需确认密钥与密码已离线分开保存；丢失后无法覆盖升级 |
| 版本号/tag | ✅ | `0.3.4` / `v0.3.4`；`versionCode 7` |
| Release notes | ✅ | `docs/release-notes-0.3.4.md` |

`Full APK release` 工作流现在会校验 `tag` 与 `app/build.gradle.kts` 的
`versionName` 一致，并在构建后自动生成 `.sha256`；不要再手动把 APK 传到
错误的 tag。

## 4. 文档与验收

| 物料 | 状态 | 说明 |
| --- | --- | --- |
| CHANGELOG | ✅ | `CHANGELOG.md` |
| 架构/打包/权限/测试 | ✅ | `docs/architecture.md` 等 |
| 真机验收报告 | ✅ | `evidence/android-acceptance-0.3.2.md`、`0.3.3` 截图 |
| 启动性能报告 | ⚠️ | 数字来自 0.3.2；0.3.3 启动链路未变，待复测 |
| 商店截图 | ⚠️ | 现有截图是 E2E 测试会话（`E2E-OK`），发布前应换真实对话 |
| 已知限制 | ✅ | PDF 文本不可选、Host UI 未全本地化、arm64/Android 9+ |

## 5. CI、模板与仓库治理

| 物料 | 状态 | 说明 |
| --- | --- | --- |
| GitHub Actions | ✅ | `android.yml` 构建 lite debug APK；`release-full.yml` 手动出正式包 |
| Issue / PR 模板 | ✅ | bug / feature / PR checklist |
| Dependabot | ✅ | Gradle、npm、GitHub Actions |
| Release 权限 | ⬜ | 只给维护者；release 资产不可被 PR 修改 |

## 6. 安全与隐私检查（发布前必须做）

- [ ] `git status` 干净，只有预期文件。
- [ ] `gitleaks`/`git log -p` 检查历史中没有 keystore、密码、Provider key、token。
- [ ] `dist/`、`demo/node_modules/`、`demo/frames/`、`*.jks` 均在 `.gitignore`。
- [ ] APK 中不含发布 keystore；`assets/` 只含 rootfs 和前端资源。
- [ ] 发布说明明确：运行时/文件在本地；提示词和文件上下文会发往用户配置的模型端点。
- [ ] 首次启动解包 1–3 分钟、非 Play 分发、targetSdk 28 的兼容性边界已说明。

## 7. GitHub Release 发布步骤

1. 确认 `app/build.gradle.kts` 的 `versionName`/`versionCode` 与目标 tag 一致。
2. 跑 `scripts/check-release-readiness.sh dist/dshd-android-release.apk`，全部 PASS。
3. 在真机跑 `scripts/android-e2e.sh`，4/4 PASS；保存新的验收截图。
4. 用 **Actions → Full APK release** 构建并上传；工作流会生成 `.sha256`。
5. 更新 `docs/release-notes-<version>.md` 与 README 下载链接。
6. 下载刚上传的资产，重新计算 SHA-256，确认与正文一致。
7. 更新 README、Obtainium 与商店描述中的版本信息。

## 8. 当前未完成项

1. **发布 keystore 的离线备份需要维护者确认**。这是发布风险，不是物料缺失。
2. **分支保护仍需管理员在网页设置**（GitHub token 无法创建 ruleset）。
3. **商店/README 截图待用真实会话重拍**。现有 `fastlane` 截图与 README 主图
   内容是 `E2E-OK` 测试对话，且中英文第一张复用同一张图。
4. **YouTube 成片/缩略图/metadata 尚未上传**（文件已生成，需人工上传并替换链接）。
