---
name: repo-bootstrap
description: 当开始 Flutter / Android 开发会话、怀疑环境损坏、或构建/运行前需要确认前置条件时使用。检查 Flutter/Dart/JDK、ADB 连接或远端隧道、设备与模拟器、MCP 配置。
---

# 项目初始化与环境检查

## 何时使用

- 新会话开始，需要确认构建与设备环境可用
- 构建、`pub get` 或安装 APK 失败，需先排除环境因素
- 首次接入本项目或切换分支后首次运行

## 必读

- `../../../docs/日常开发工作流.md`（Hot Reload 优先与隧道拓扑）

## 检查清单

### 1. 一键初始化与工具链检查

```bash
bash scripts/bootstrap.sh
```

核对以下关键版本（如项目存在 `.fvmrc`，优先使用 `fvm flutter`）：

```bash
flutter --version
dart --version
java -version
```

若 Android 构建报 `class file has wrong version 65.0, should be 61.0`，改用 `JAVA_HOME=/path/to/jdk-21` 重新运行，不要擅自降级项目依赖。

### 2. 设备与 ADB 连接（本地或隧道）

若设备插在远端桌面主机并通过反向端口隧道接入：

```bash
export ADB_SERVER_SOCKET=tcp:127.0.0.1:15037
```

检查在线设备：

```bash
adb devices -l
flutter devices
```

### 3. 分支与工作区状态

```bash
git branch --show-current
git status --short
```

保留工作区已有或无关改动，不顺手提交或还原。

### 4. 依赖与模拟器按需检查

```bash
flutter pub get
```

如无真机且需验证纯 UI 流程，可用项目内置脚本管理模拟器；**凡需人工可视化/手动操作，必须用 `emu gui` 启动带侧边栏的原生有头版（不卡）**，避免用 `emu start + see`（`scrcpy` 软编码较卡）：

```bash
scripts/emu gui        # 人工可视化首选：原生有头窗口（GPU 直出，带侧边栏）
scripts/emu start      # 纯后台自动化用：无头启动模拟器
scripts/emu status     # 查看设备与进程状态
scripts/emu stop       # 结束使用后释放宿主内存
```

> 物理外设、真实相机与 Release 签名包需真机验证；涉及特定原生 C++/GPU 路径时，以目标模拟器本轮实测结果为准，不凭旧印象预设结论。
