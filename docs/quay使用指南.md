# `quay` 使用指南（Android / Flutter 集成版）

本文说明如何在接入本套件的 Android / Flutter 项目中配置和使用 `quay`（Goal / Task 自动化驱动流水线）。

---

## 一、项目内已集成的 `quay` 组件

- **配置模板**：`.quay/config.yml`
  - `providers.native`：启用本地 `tasks/` 与 `goals/` 目录。
  - `gates.fixed`：`flutter-analyze`（调用 `./scripts/quay_analyze.sh`，确保零 analyze issue）。
  - `loop.test_command`：`bash scripts/quay_test_suite.sh`（增量测试优先，24 小时或高风险路径自动全量）。
- **文书规范 Skill**：`quay-task-goal`（`.claude/skills/quay-task-goal/SKILL.md`，已同步软链至 `.agents/skills/` 与 `.codex/skills/`）。

---

## 二、标准使用流程

### 1. 初始化与看板启动

```bash
# 如尚未初始化 quay，可先检查插件或执行 quay init（注意保留本套件的 .quay/config.yml）
# 启动 Web 看板（可选，默认监听 127.0.0.1:17890）
quay serve --host 127.0.0.1 --port 17890
```

若 `quay` 跑在远程 Linux 服务器上，本地可通过 SSH 端口转发在浏览器查看看板：

```bash
ssh -L 17890:127.0.0.1:17890 <linux-host>
# 浏览器打开 http://127.0.0.1:17890
```

### 2. 起草 Goal 与 Task（必过 `quay-task-goal`）

无论是人类开发者、Antigravity、Codex 还是 Claude Code 起草文书，都必须遵守：

1. **先判验证分级**：
   - **T0（免设备）**：纯逻辑 / 数据模型 / 脚本 / 文档 → 不启动模拟器或真机；
   - **T1（UI 设备）**：页面、交互、导航 → 在线设备热重载 + Marionette 或轻量冒烟（APK SHA256 一致时跳过重传）；
   - **T2（硬件 / 原生 / 发版）**：物理外设或真机端到端（无真机时流转 `needs-human`）。
2. **套用标准模板**：
   - Goal 模板：`.claude/skills/quay-task-goal/references/goal-template.md`
   - Task 模板：`.claude/skills/quay-task-goal/references/task-template.md`
3. **通过 `quay` ABI 落盘**：先以 `todo` 建单，校验完整后推进 `ready`。

---

## 三、写好 Task 最易踩的 5 个坑（门禁清单）

1. **`## Touches` 漏写文件**：`quay` 合入前会运行 `anti-drift-touches-check`，**任何改动或新建的文件（包括新建 `*_test.dart` 和 `tasks/<id>.md` 自身）未列在 `## Touches` 中都会拦截失败**。
2. **手改 `- [ ]` 复选框**：执行者只能通过 `quay` 的 `task_check` / `task_write` 工具更新 `## AC` 勾选状态，不要手改字符。
3. **`<!-- dedup-ref -->` 漏加导致卡死在 `todo`**：正文引用其他任务 id 且同段出现 `阻塞` / `前置` / `先完成` / `depends_on` 等字样时，若非真正前置依赖，段落首行必须加 `<!-- dedup-ref -->`。
4. **缺失 `## ADR-007 暗轴记录`**：不涉及架构依赖指标变化时，需明确写 `该轴仍暗,理由:<说明>`。
5. **动态证据 24h 自失效**：如果 Goal 含设备冒烟脚本 AC，不要把“证据年龄 ≤ 24h”作为默认失败条件，应校验截图/日志完整性与 commit 祖先关系，将时间限制改为显式可选参数（如 `--max-age`）。
6. **Worktree 准备与单设备并发防踩踏**：
   - 在隔离 worktree 内先执行 `bash scripts/prepare_flutter_worktree.sh` 补齐 `pubspec_overrides.yaml`、`pubspec.lock`、`jniLibs`、`conanoutput_android` 与签名文件；
   - 操作设备前用 `bash scripts/with_device_lock.sh <serial> ...` 加独占锁，并用 `bash scripts/fast_adb_install.sh <serial> <pkg> <apk>` 实现 SHA256 复用与压缩快传。

---

## 四、分支模型注意事项

- 请核对 `.quay/config.yml` 中的 `loop.fork_baseline` 与当前团队分支策略（如 `develop` / `main`）。
- 需要注意部分版本的 `quay` 机械 `fan-in` 默认以 `develop`（或 `goal/GOAL-XXX`）作为合入基线；如果你的项目有独立的受保护远端分支，建议让本地 `develop` 作为集成沙箱，或使用 Goal 分支隔离验证后再人工整理合入受保护分支。
