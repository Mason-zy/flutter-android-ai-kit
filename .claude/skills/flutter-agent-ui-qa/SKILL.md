---
name: flutter-agent-ui-qa
description: 当需要用 Agent 验证 Flutter 界面（读 Widget Tree、截图、点击、输入、滑动、看日志、Hot Reload），或用 Maestro 对真实 APK 做黑盒回归时使用。
---

# Agent UI 验证（Marionette + Maestro）

## 必读

- `../../../docs/日常开发工作流.md`（三级验证划分与 Marionette 接入）

## 分工

| 工具 | 适用阶段 | 何时用 |
| --- | --- | --- |
| `flutter test` | T0 逻辑/Widget 单测 | 开发期间每次逻辑改动 |
| **Marionette MCP** | T1 运行中 Debug 应用（Widget Tree / 截图 / 点击 / 输入 / 日志 / Hot Reload） | 每次 UI 修改后边改边验（无需系统无障碍） |
| **Maestro** | T2 已安装 APK 的黑盒回归（Semantics Tree） | 功能完成后发版前回归 |

## Marionette 流程

1. 确认项目 `pubspec.yaml` 已包含 `marionette_flutter`（`dev_dependencies`）且 `lib/main.dart` 顶部在 `kDebugMode` 下调用 `MarionetteBinding.ensureInitialized`。
2. 通过 `flutter run -d <设备ID>` 启动应用，拿到 VM Service 地址（`ws://127.0.0.1:<port>/ws`）并调用 Marionette `connect`。
3. 常用操作：
   - `get_interactive_elements`：读取当前界面可交互控件，**不要靠猜坐标点击**；
   - `take_screenshots`：记录前后状态；
   - `tap` / `enter_text` / `scroll_to` / `swipe`：按 `key`、`identifier` 或 `text` 操作；
   - `get_logs`：查看运行时异常与输出；
   - `hot_reload` / `hot_restart`：修改代码后立即验证，不重打 APK。

## Maestro 黑盒回归前提

1. 设备上已手动开启一个无障碍服务；
2. 应用在无障碍服务开启后冷启动（`adb shell am force-stop <pkg> && am start -n ...`）；
3. Maestro flow 中只做断言与操作（避免写入不稳定的 `launchApp`）；
4. 关键控件需具备文本或 `Semantics(identifier:)`。

## 结果解读纪律

- `get_interactive_elements` 返回空时先确认页面是否仍在首帧渲染中，不要误判为空页面。
- 物理外设能力与真机独有权限若在模拟器上缺失，必须如实标记「未验证，需真机验收」，不得伪造通过。
