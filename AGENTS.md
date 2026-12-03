# AGENTS.md

本文是 AI 代理（Antigravity、Codex、Claude Code）在本 Flutter / Android 仓库中的自动加载入口，只保留任务路由和全局硬约束。详细政策以 `docs/` 下权威文档为准。

## 项目基本事实

- 项目为 Flutter / Dart 移动应用（支持 Android；若含 iOS 或 C++ 原生层请按仓库实际结构适配）。
- 执行 Flutter 命令时优先检测 `.fvmrc` 与 `fvm`，存在时使用 `fvm flutter`，否则使用 `flutter`，并在结果中说明实际命令。
- 业务代码按功能职责组织在 `lib/features/`，基础设施位于 `lib/core/`，依赖注入与组合根位于 `lib/di/`。
- 如项目配置了 Android 多渠道 flavor（如 `china` / `google`），构建或运行时请显式确认默认或目标 flavor。

## 权威文档

- `docs/工程规范.md`：导入路径、测试与覆盖率（≥ 80%）、文案、生成文件保护、日志安全与提交说明。
- `docs/日常开发工作流.md`：环境拓扑、Hot Reload 优先原则、Marionette MCP、Maestro 与设备分工。
- `docs/AI协作规范.md`：AI 工作边界、事实优先级、冲突处理、默认流程与代码评审。
- `docs/quay使用指南.md`：`quay` 任务驱动、`Goal/Task` 生命周期与避坑指南。

## 任务路由

| 任务 | 入口 |
| --- | --- |
| 新会话启动、环境/ADB 隧道/设备前置检查 | `repo-bootstrap` |
| 新增或修改 Flutter 功能、页面、状态逻辑 | `flutter-feature-development` |
| Agent 验证界面（Marionette / Maestro） | `flutter-agent-ui-qa` |
| 运行带覆盖率的 Flutter 测试并生成 lcov/HTML 报告 | `flutter-test-report` |
| 改动 C++/NDK、重建 Android arm64 原生库 | `android-native-build` |
| 构建 Debug/Release APK、安装验证、SHA256 核对 | `android-apk-release` |
| 编写、拆解或修订 `quay` Goal / Task 文书 | `quay-task-goal` |
| 独立复核“已完成”声明 | `verifier` |
| Git 改动评审、提交摘要、问题排查 | `docs/AI协作规范.md` |

## 验证分级（T0 / T1 / T2）与工具时机

| 分级与场景 | 用哪个 | 不要用 |
| --- | --- | --- |
| **T0 免设备**：纯业务逻辑、数据模型、脚本、文档 | `flutter analyze` + 定向 `flutter test` | 不要无意义启动模拟器或 `flutter build apk` |
| **T1 UI/交互**：改页面、布局、导航、表单 | `flutter run` + Hot Reload (`r`/`R`) + **Marionette MCP** | 不要每次改 Dart 都重打完整 APK |
| **T2 真机/发版**：物理硬件、Release 签名、黑盒回归 | 真机调试 / **Maestro**（开无障碍 + 冷启动） / `flutter build apk` | 不满足条件时不硬跑；未实测的模拟器能力不预设结论 |
| **启停远程模拟器 / 人工可视化** | `scripts/emu gui`（人工看画面首选，带侧边栏不卡）；`emu start`（纯自动化无头）；`emu stop` | 需人工看画面时**勿用** `emu start` + `emu see`（`scrcpy` 软编码卡顿），也不要手拼隧道命令 |

## 全局硬约束

- 同一功能模块内部优先使用相对路径导入；跨模块、跨分层及测试文件引用生产代码使用 `package:...`。
- 禁止手改代码生成产物（`lib/generated/**`、`*.g.dart`、`*.freezed.dart` 及 Pigeon 生成文件）；修改源定义后重新生成。
- 禁止在日志、上报或回复中原样暴露验证码、密码、Token 等客户端认证秘密。
- 新增或重构行为代码与交互组件时补充单测/Widget 测试，目标覆盖率 ≥ 80%；默认只跑最小相关测试。
- 纯文档、skills 与规范改动只核验链接、引用与 diff，不强制跑 Flutter 测试。
- 编写、拆解或修订 `quay` Goal / Task 文书（含人工起草、多代理协同与 `quay` 自动立案）必须参考 `quay-task-goal` skill：按改动范围合理判定 T0/T1/T2，禁止对无需设备验证的改动强行要求跑模拟器或真机，并嵌入 `quay` 门禁四件套（可判定 `AC`、真实边界 `DoD`、全量 `Touches`、`ADR-007` 暗轴记录）。
- 保留工作区已有或无关改动，只暂存当前任务文件。
- 完成声明必须附本轮新鲜验证证据；未验证项与阻塞点要如实列出。
- Git 提交说明默认使用中文 Conventional Commits 格式。
