---
name: flutter-feature-development
description: 当需要在 Flutter/Android 项目中新增或修改功能、页面、状态逻辑时使用。强调影响范围分析、模块边界、最小修改、Hot Reload 迭代与测试补齐。
---

# 常规 Flutter 功能开发

## 必读

- `../../../docs/工程规范.md`（导入路径、测试与覆盖率 ≥ 80%、生成文件保护）
- `../../../docs/日常开发工作流.md`（Hot Reload 优先与分级验证）

## 工作流

### 1. 影响范围分析

改动前先确认：
- 涉及哪些 `lib/features/` 模块与入口页面？
- 是否触碰 `lib/core/`、`lib/di/`、`android/` 或原生桥接？
- 是否有现成同类实现可复用？

### 2. 模块边界与导入规范

- 新业务功能默认落在 `lib/features/<domain>/<feature>/`。
- 同一模块内部优先使用相对路径导入；跨模块与测试文件引用生产代码使用 `package:...`。

### 3. 最小修改

- 只改与目标直接相关的文件，不做无关重构。
- 严禁手改 `lib/generated/**`、`*.g.dart`、`*.freezed.dart` 等生成物。
- 如涉及 UI 改动，为关键可交互控件补齐 `ValueKey` 或 `Semantics(identifier:)`，便于 Marionette / Maestro 定位。

### 4. 迭代方式：Hot Reload 优先

```bash
flutter run -d <设备ID>
# 改 UI/布局/局部逻辑 → 按 r (Hot Reload)
# 改 main()/DI/全局变量 → 按 R (Hot Restart)
```

不要每改几行 Dart 就执行耗时数分钟的 `flutter build apk`。

### 5. 补测与静态检查

- 行为代码与交互组件按 `docs/工程规范.md` 补测，目标覆盖率 ≥ 80%。
- 运行 `flutter analyze` 与改动相关的定向 `flutter test`。
- 纯文档 / skills 改动只核验链接、引用与 diff，不强制运行 Flutter 测试。

## 输出要求

- 列出改动文件、理由与影响范围。
- 附上本轮实际执行的验证命令与真实输出结果；未验证项单独标明。
