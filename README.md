# Flutter & Android AI Development Kit

一套面向 **Flutter / Android** 项目的开源 AI 协同开发脚手架与工作流套件。集成了 **Antigravity / Codex / Claude Code 三端同步 Skills**、**MCP 工具链（Dart / Marionette）**、**`quay` 任务驱动流水线**、**T0/T1/T2 分级验证体系**，以及 **Linux 构建机 + 远端/Windows 设备 ADB 隧道** 的一键配置能力。

> 目标：无论是新建 Flutter/Android 项目，还是接入现有仓库，只需一条命令即可配齐全部 AI 辅助开发规范、MCP 服务、UI 自动化验证、覆盖率门禁与 `quay` 自动研发流。

---

## 核心特性

1. **多 Agent 无缝协同（同一套规范，三端共享）**
   - 根目录 `AGENTS.md`（附可选 `CLAUDE.md` 软链）统一入口；
   - `.claude/skills/`、`.agents/skills/`、`.codex/skills/` 通过相对软链自动同步全部 Skill，Antigravity、Codex、Claude Code 零差异加载。
2. **完整的 MCP 开发与 UI 验证闭环**
   - **Dart MCP**（`dart mcp-server`）：工作区符号解析、静态分析、单测运行；
   - **Marionette MCP**（`marionette_mcp`）：直连运行中的 Debug App 读取控件树、截图、点击/输入、抓取日志与 **Hot Reload**，告别反复打包重装。
3. **`quay` 任务驱动与防踩坑门禁**
   - 预置 `.quay/config.yml`（`flutter analyze` 强制门禁 + 增量优先/每日全量的 `scripts/quay_test_suite.sh`）；
   - 内置 **`quay-task-goal` Skill**：编写 Goal / Task 前自动判定 **T0（免设备）/ T1（UI 设备）/ T2（真机或待实测原生）** 验证分级，强制嵌入工程红线与 `quay` 门禁四件套（`AC`、`DoD`、`Touches`、`ADR-007`）。
4. **双机开发与一键运维脚本**
   - `scripts/bootstrap.sh`：自动检测 Flutter/Dart/JDK/ADB 环境、安装并生成项目级 `.mcp.json`、检查 ADB 隧道与设备状态；
   - `scripts/install-into.sh`：一键把整套 AI 开发套件平铺接入到任何新/旧 Android/Flutter 项目；
   - `scripts/emu`：参数化远程无头模拟器与 `scrcpy` 桌面画面控制器（通过环境变量配置，无硬编码主机名/密码）。

---

## 目录结构

```text
flutter-android-ai-kit/
├── AGENTS.md                        # AI 自动加载总入口（路由、工具时机、分级验证、红线）
├── README.md
├── .mcp.json.example                # Dart + Marionette MCP 模板（bootstrap.sh 自动生成 .mcp.json）
├── .claude/
│   ├── settings.json                # 启用 quay 与项目级 MCP
│   └── skills/                      # 规范 Skill 源目录（.agents/ 与 .codex/ 软链同步）
│       ├── repo-bootstrap/          # 环境、JDK、ADB 隧道与设备检查
│       ├── flutter-feature-development/ # 功能开发最小修改 + Hot Reload + >=80% 单测
│       ├── flutter-agent-ui-qa/     # Marionette MCP + Maestro 黑盒回归
│       ├── flutter-test-report/     # lcov 过滤与 HTML 覆盖率报告归档
│       ├── android-native-build/    # Android C++/NDK/CMake/Conan 构建指南
│       ├── android-apk-release/     # Debug/Release 构建、flavor、SHA256 核对
│       ├── quay-task-goal/          # quay Goal/Task 编排规范与模板
│       └── verifier/                # 完成声明独立核验
├── .quay/
│   └── config.yml                   # quay 配置模板（flutter-analyze 门禁 + 增量测试入口）
├── docs/
│   ├── AI协作规范.md                # AI 工作边界、冲突处理与评审规则
│   ├── 工程规范.md                  # 导入路径、覆盖率>=80%、生成物保护、提交规范
│   ├── 日常开发工作流.md            # 三级开发流（flutter test → Hot Reload+Marionette → APK+Maestro）
│   └── quay使用指南.md              # quay 初始化、Goal/Task 流转、看板与避坑指南
├── goals/                           # quay Goal & AC 存放目录
├── tasks/                           # quay Task 存放目录
└── scripts/
    ├── bootstrap.sh                 # 当前仓库一键初始化与体检
    ├── install-into.sh              # 一键接入任意外部 Flutter/Android 项目
    ├── emu                          # 远程无头模拟器与 scrcpy 控制器（环境变量配置）
    ├── quay_analyze.sh              # quay 静态检查门禁脚本
    ├── quay_test_suite.sh           # quay 增量优先 + 每日全量测试脚本
    ├── check_generated_files.sh     # 禁止手改生成文件校验脚本（可选门禁）
    ├── with_device_lock.sh          # Android 设备独占 flock 锁包装器（防多任务抢设备）
    ├── fast_adb_install.sh          # SHA256 跳过 + 宿主机压缩快传安装脚本
    └── prepare_flutter_worktree.sh  # Flutter/Android 隔离 worktree 依赖一键补齐脚本
```

---

## 快速开始

### 方式一：一键接入你的新 / 现有 Android Flutter 项目（推荐）

```bash
git clone <this-repo-url> ~/flutter-android-ai-kit
bash ~/flutter-android-ai-kit/scripts/install-into.sh /path/to/your-flutter-app --with-quay
cd /path/to/your-flutter-app
bash scripts/bootstrap.sh --install-mcp
```

接入后自动获得：
- `AGENTS.md`、`docs/`、`scripts/`、`.claude/skills/`（及 `.agents/skills/`、`.codex/skills/` 三端软链）
- 自动适配本机 `dart` / `marionette_mcp` 路径的 `.mcp.json`
- 开箱即用的 `.quay/config.yml`（含 `flutter-analyze` 与增量测试脚本）

### 方式二：直接基于本仓库初始化

```bash
bash scripts/bootstrap.sh --install-mcp
```

### 可选：Linux 无桌面构建机 + Windows 设备宿主机（ADB 隧道）

如果你的手机或模拟器连在另一台 Windows 主机上，在 Windows 侧建立反向端口转发：

```bash
ssh -N -R 15037:127.0.0.1:5037 -o ServerAliveInterval=30 -o ServerAliveCountMax=3 <linux-host>
```

在 Linux 构建机侧设置环境变量即可透明使用 `adb`、`flutter run`、Marionette 和 Maestro：

```bash
export ADB_SERVER_SOCKET=tcp:127.0.0.1:15037
adb devices -l
flutter devices
```

如需使用 `scripts/emu` 远程控制 Windows 模拟器与 `scrcpy` 画面，配置以下环境变量：

```bash
export EMU_WIN_HOST="user@127.0.0.1"
export EMU_WIN_PORT="22223"
export EMU_SSH_KEY="$HOME/.ssh/id_ed25519"
export EMU_AVD="a35"
```

---

## 日常开发与 `quay` 工作范式

| 改动类型 | 验证分级 | 推荐动作 | 是否需要设备 |
| --- | --- | --- | --- |
| 纯 Dart 逻辑 / 数据层 / 脚本 / 文档 | **T0（免设备）** | `flutter analyze` + 定向 `flutter test --coverage`（≥ 80%） | ❌ 不需要 |
| 页面 UI / 交互 / 导航 / 表单 | **T1（UI 设备）** | `flutter run` + Hot Reload (`r`) + Marionette MCP | ✅ 真机或模拟器 |
| 物理硬件 / Release 打包 / 原生 C++ 兼容性实测 | **T2（真机/实测）** | 真机联调 / Maestro 黑盒回归 / 目标设备实测 | ✅ 真机（或实测验证） |

更多细节见：
- [日常开发工作流](docs/日常开发工作流.md)
- [quay 使用指南](docs/quay使用指南.md)
- [工程规范](docs/工程规范.md)
- [AI 协作规范](docs/AI协作规范.md)
