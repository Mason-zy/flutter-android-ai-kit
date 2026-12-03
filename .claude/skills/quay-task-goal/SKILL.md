---
name: quay-task-goal
description: 在本 Android/Flutter 项目（搭配 quay 任务驱动与可选 ADB 设备隧道）中编写、拆解或修订 quay Goal（goals/*.md）与 Task（tasks/*.md）文书时使用。负责判定验证分级（免设备 / UI 设备 / 真机或待实测原生路径）、嵌入项目开发范式与工程规范，并满足 quay 机械门禁要求。
---

# `quay` Goal / Task 文书编写规范（Android 通用版）

本 skill 是 `AGENTS.md` 与 `docs/AI协作规范.md` 在 `quay` 派单阶段的执行规范，适用于 **Antigravity、Codex、Claude Code** 以及 `quay` 自动立案/拆解流程（与 `quay` 内置 `quay-file-task`、`author`、`goal` 配合使用：本 skill 管**内容标准、验证分级与项目范式**，`quay` 内置 skill 管**ABI 落盘与机械校验**）。

## 必读入口

- `../../../AGENTS.md`（全局硬约束、工具时机、验证分级）
- `../../../docs/工程规范.md`（导入路径、覆盖率 ≥ 80%、生成文件保护、日志与安全）
- `../../../docs/日常开发工作流.md`（Hot Reload 优先、Marionette MCP、可选双机隧道）
- `../../../docs/quay使用指南.md`（`quay` 驱动机制与防踩坑规则）

## 核心原则

1. **先判验证分级，再写 AC/DoD**：如果改动明确不需要上设备（T0），**严禁**为了形式在 task 里硬塞启动模拟器或真机的步骤；需要上设备（T1/T2）时，写清目标设备、复用已有安装包规则与证据格式。
2. **禁止未经实测预设结论**：物理外设（真实传感器/外设、蓝牙、Wi-Fi 直连、真实相机、Release 签名包）天然需要真机；但对于特定原生 C++ / GPU 渲染路径在当前模拟器上能否跑通，**不得凭历史旧结论预设“必崩”**，需要验证时以本轮真实运行日志/截图为准。
3. **跨代理统一约束**：task 内的 `## Proposal` 必须显式路由项目 skill，保证无论是哪个 Agent 接手执行，都走同一套工作范式。

---

## 第一步：判定验证分级（T0 / T1 / T2）

| 分级 | 适用改动范围 | 是否需要设备 | 必写 AC / 验证要求 |
| --- | --- | --- | --- |
| **T0：免设备（静态 + 单测）** | 纯 Dart 业务逻辑、数据模型、接口封装、状态机重构、脚本/文档、已有单测覆盖且明确不改 UI 与原生层 | **不需要**（禁止无意义拉起模拟器/真机） | `bash scripts/quay_analyze.sh` 退出码 0 + 定向 `flutter test ... --coverage` 通过且改动模块行覆盖率 ≥ 80%（纯文档/脚本免 Flutter 测试，验语法/链接） |
| **T1：UI / 交互验证** | 新增或修改页面、布局、导航入口、表单校验、交互反馈 | **需要设备**（在线真机优先；无真机时可用模拟器） | 除 T0 要求外，补齐关键控件 `ValueKey` / `Semantics(identifier:)`；优先用热重载 + Marionette MCP（如已接入）或幂等冒烟脚本（自带种子数据、用 `with_device_lock.sh` 防并发抢设备、用 `fast_adb_install.sh` 复用同 SHA256 或压缩快传） |
| **T2：真机硬件 / 原生 / 端到端** | 物理外设通信、蓝牙/Wi-Fi 直连、真机相机、Release 签名/渠道包、跨端完整后端联调、或原生 C++/GPU 兼容性实测 | **真机**（或经实测确认可用的目标环境） | 除 T0 要求外，写明真实对象经过机制与实测证据；**涉及物理硬件且当前无真机在线时，要求流转 `needs-human` 阻塞说明，严禁伪造通过**；原生渲染在模拟器能否运行以本轮实测结果为准 |

---

## 第二步：编写 Goal（`goals/GOAL-*.md` 与 `goals/AC-*.md`）

按 [goal-template.md](references/goal-template.md) 起草：
1. 必须包含「目标 / 范围 / 不在范围 / 运行与联调环境（如涉及 T1/T2）/ 参考 / 退出条件」。
2. 凡涉及 UI 或端到端功能的 Goal，必须同时覆盖**工程静态底线**（`flutter analyze`、≥ 80% 覆盖率）与**真实运行态 AC**。
3. 动态验收脚本默认校验证据完整性与 commit 祖先关系，**不得设置恒定 24h 墙钟自失效**，仅允许显式可选 `--max-age`。

---

## 第三步：编写 Task（`tasks/*.md`）

按 [task-template.md](references/task-template.md) 起草，确保包含：
1. **Frontmatter 与前置 Skill 路由 + Worktree 初始化**：在 `## Proposal` 开头点名下游 Skill（`flutter-feature-development` / `flutter-agent-ui-qa` / `android-native-build` / `android-apk-release` / `repo-bootstrap`），并提示隔离 worktree 先执行 `bash scripts/prepare_flutter_worktree.sh`。
2. **项目工程红线**：模块导入规范、生成文件保护、日志与安全、关键动作中文注释与日志。
3. **可机械判定的 `## AC`**：命令行退出码 0 断言，注明只能通过 `task_check` / `task_write` 勾选 `- [x]`。
4. **诚实的 `## DoD`**：写清真实对象经过机制与改动边界（T0 明确写出“免跑模拟器与真机”）。
5. **`## Touches` 防漂移清单**：精确列出所有修改/新建文件路径（含测试文件与 `tasks/<id>.md` 本身）。
6. **`## ADR-007 暗轴记录` 与 `<!-- dedup-ref -->`**：不涉及架构度量变化时写 `该轴仍暗,理由:...`；非前置依赖的关联任务引用带阻塞词时在段首加 `<!-- dedup-ref -->`。

---

## 第四步：落盘前自检清单

- [ ] 已按机制去重并确认是否合并同 `Touches` 的 open 任务。
- [ ] T0/T1/T2 分级准确——不该跑设备的没硬塞设备，该跑设备的写清复用规则与真实边界。
- [ ] 未把未经当前环境实测的模拟器限制写成绝对禁止项。
- [ ] `## Proposal` 已路由下游 Skill 并嵌入覆盖率 ≥ 80% 与生成文件保护。
- [ ] `## AC`、`## DoD`、`## Touches`、`## ADR-007 暗轴记录` 完整，且通过 `task_write` 落盘。
