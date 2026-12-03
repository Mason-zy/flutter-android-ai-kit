# AI 协作规范

本文定义 Antigravity、Codex、Claude Code 等 AI 代理在本 Flutter / Android 仓库中的协作方式、事实优先级、工作流与评审要求。

## 1. 事实来源与优先级

仓库内知识按职责读取：

1. `AGENTS.md`：AI 自动加载入口、任务路由和全局硬约束。
2. [工程规范.md](工程规范.md)：导入、测试与覆盖率（≥ 80%）、生成文件保护、日志、敏感区域和提交规范。
3. [日常开发工作流.md](日常开发工作流.md)：开发拓扑、Hot Reload 优先原则、Marionette MCP 与 Maestro。
4. [quay使用指南.md](quay使用指南.md)：`quay` 驱动流程、Goal/Task 编写规范与门禁规则。
5. `.claude/skills/*/SKILL.md`（同步软链至 `.agents/skills/` 与 `.codex/skills/`）：具体任务的执行流程和输出要求。

代码、配置和脚本是确认当前行为的依据；已确认的工程规范是评估实现的依据。

### 文档与实现的冲突处理

当文档与代码、配置或脚本不一致时，先核验当前实现，再区分冲突类型：

- **现状描述失真**：路径、命令、配置值与实现不符且无约束冲突时，修正文档。
- **实现违反约束**：代码不符合明确的工程边界时，记录为偏差或按授权修复，不得仅以现状放宽约束。
- **约束需要调整**：现有约束不再适用时，说明原因、影响与替代规则后更新。

## 2. 任务与资料路由

| 任务 | 专用 Skill | 主要权威输入 |
| --- | --- | --- |
| 新会话/环境检查与设备连接 | `repo-bootstrap` | `docs/日常开发工作流.md` |
| Flutter 功能、页面、状态开发 | `flutter-feature-development` | `docs/工程规范.md`、`docs/日常开发工作流.md` |
| UI 自动化检查（Marionette / Maestro） | `flutter-agent-ui-qa` | `docs/日常开发工作流.md` |
| 运行带覆盖率的 Flutter 测试并归档报告 | `flutter-test-report` | `docs/工程规范.md` |
| C++ / NDK / Conan 原生构建 | `android-native-build` | `docs/日常开发工作流.md` |
| Debug/Release APK 构建与安装验证 | `android-apk-release` | `docs/工程规范.md` |
| 编写、拆解或修订 `quay` Goal / Task 文书 | `quay-task-goal` | `docs/quay使用指南.md`、`docs/工程规范.md` |
| 独立复核“已完成”声明 | `verifier` | 实际实现与权威文档 |
| Git 改动评审与提交摘要 | — | `docs/工程规范.md`、当前 diff |

编写或更新 `quay` Goal（`goals/*.md`）与 Task（`tasks/*.md`）时，必须先遵循 `quay-task-goal` 完成验证分级判断（T0 免设备 / T1 UI 设备 / T2 硬件或待实测原生路径）与项目规范嵌入，再通过 `quay` 内置工具落盘。

## 3. 默认工作流

1. 确认用户目标、允许的修改范围与成功标准（不将评审/诊断请求擅自扩成实现任务）。
2. 检查工作区状态，保留已有或无关改动。
3. 按任务路由读取对应规范与 Skill。
4. 读取目标文件、调用点与真实脚本/配置，做满足目标的最小修改。
5. 按验证分级执行检查（纯文档/skills 改法只验链接、引用与 diff，不强制跑 Flutter 测试）。
6. 汇报改动内容、本轮新鲜验证证据、未验证项与剩余风险。

## 4. 评审与验证纪律

- 审查 Git 改动时检查 `git status --short`、`git diff --staged`、`git diff` 与未跟踪文件，按严重程度列出真实问题与行号范围。
- 完成声明必须附本轮实际执行命令的直接输出；未运行或受阻的检查必须明确说明原因。
- 纯文档和 skill 修改只检查链接、引用和 diff，不为了形式运行 Flutter 测试。
