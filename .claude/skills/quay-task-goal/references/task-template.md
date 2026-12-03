---
id: <kebab-case-task-id>
title: <简短任务标题>
status: todo
labels:
  - <feature | bugfix | refactor | gap | qa>
parent: null
children: []
extra: {}
goal_ac: <可选，如 AC-001>
---
## Proposal

### 流程与规范前置
1. 验证分级：**T0（免设备）/ T1（UI 设备）/ T2（真机/硬件/原生实测）** —— <写明判定理由；T0 显式声明无需启动模拟器/真机>。
2. 必读项目 Skill：<如 `flutter-feature-development`；UI 验证加 `flutter-agent-ui-qa`；原生加 `android-native-build`>。
3. 工程红线（遵循 `AGENTS.md` 与 `docs/工程规范.md`）：
   - 模块落位 `lib/features/<domain>/<feature>/`，同模块相对导入，跨模块用 `package:`；
   - 禁止手改 `lib/generated/**`、`*.g.dart`、`*.freezed.dart` 等生成文件；
   - 关键动作补充清晰日志与职责注释，不原样记录认证秘密。

### 改动方案
1. <文件/模块 1>：<具体改动点；UI 控件补充 `ValueKey` / `Semantics(identifier:)`>
2. 单元测试（`test/features/<domain>/<feature>/...`）：<覆盖正常、异常与边界分支>
3. <!-- dedup-ref --> <如引用其他 task id 说明相关但机制独立的原因；无关联可删去本条>

## AC

- [ ] `bash scripts/quay_analyze.sh` 退出码 0（零 issue）。
- [ ] `flutter test test/features/<domain>/<feature>/ --coverage --reporter compact` 退出码 0（新增/改动模块行覆盖率 ≥ 80%）。
- [ ] <具体业务结构/行为校验命令，退出码 0>。
- [ ] <仅 T1/T2 填写，T0 删除本条：设备运行/截图/日志校验命令退出码 0（APK SHA256 一致时跳过重传）>。

## DoD

- 真实对象经过机制：<T0 写清命令与覆盖率；T1/T2 写清设备序列号、截图与日志路径；物理硬件缺席时流转 `needs-human`>。
- 改动边界：未升级 Flutter/Gradle/无关依赖，未手改生成文件或签名配置，保留工作区无关改动。
- 门禁要求：以上 AC 均通过 `task_check` / `task_write` 勾选（未手改复选框），均为本轮新鲜执行结果。

## ADR-007 暗轴记录

该轴仍暗,理由:<说明为何不涉及 L_D/L_G 架构度量变化；若涉及则改为 `- L_D: ...` / `- L_G ...` 数值读数>

## Touches

- <lib/features/.../example.dart>
- <test/features/.../example_test.dart>
- tasks/<kebab-case-task-id>.md
