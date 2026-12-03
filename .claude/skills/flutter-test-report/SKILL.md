---
name: flutter-test-report
description: 当需要运行带覆盖率的 Flutter 单元测试或 Widget 测试、过滤生成代码 lcov、生成 genhtml 或归档测试报告时使用。
---

# Flutter 测试报告

## 必读

- `../../../docs/工程规范.md`（测试与覆盖率 ≥ 80%）

## 脚本入口

优先运行本 skill 附带的报告脚本（自动识别 `.fvmrc` / `flutter`、过滤生成文件并输出统计）：

```bash
python3 .claude/skills/flutter-test-report/scripts/run_flutter_test_report.py \
  --project-root . \
  --target test/path/to/target_test.dart
```

## 工作流

1. 按改动范围将测试文件或目录传给 `--target`；全量仅在明确需要时运行。
2. 保留真实退出码，检查输出目录中的 `test.log`、`lcov.raw.info`、`lcov.info` 和 `summary.md`。
3. 如本机装有 `genhtml`，确认 `html/` 报告生成状态。

## 输出要求

- 给出实际命令、退出码、通过情况与目标模块覆盖率数据。
