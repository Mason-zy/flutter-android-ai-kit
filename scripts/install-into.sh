#!/usr/bin/env bash
# install-into.sh — 一键将本套 Flutter/Android AI 开发工具与规范铺入目标项目
#
# 用法：
#   bash scripts/install-into.sh <目标项目路径> [--with-quay] [--force]
#
# 选项：
#   --with-quay   同时复制 .quay/config.yml、goals/ 与 tasks/ 目录
#   --force       覆盖目标项目已有的同名规范文档与脚本（默认跳过已有文件，不破坏现有定制）
set -euo pipefail

TARGET=""
WITH_QUAY=0
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --with-quay) WITH_QUAY=1; shift ;;
    --force) FORCE=1; shift ;;
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      echo "未知参数: $1" >&2
      exit 2
      ;;
    *)
      if [ -z "$TARGET" ]; then
        TARGET="$1"
      else
        echo "多余参数: $1" >&2
        exit 2
      fi
      shift
      ;;
  esac
done

if [ -z "$TARGET" ]; then
  echo "用法: bash scripts/install-into.sh <目标项目路径> [--with-quay] [--force]" >&2
  exit 2
fi

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
mkdir -p "$TARGET"
TARGET_ROOT="$(cd "$TARGET" && pwd -P)"

copy_file() {
  local rel="$1"
  local src="$KIT_ROOT/$rel"
  local dst="$TARGET_ROOT/$rel"
  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] && [ "$FORCE" != "1" ]; then
    echo "跳过已存在文件: $rel（如需覆盖请加 --force）"
    return 0
  fi
  cp -f "$src" "$dst"
  echo "✓ 写入: $rel"
}

echo "正在将 Flutter/Android AI Kit 安装到: $TARGET_ROOT"

copy_file "AGENTS.md"
copy_file ".mcp.json.example"
copy_file ".claude/settings.json"

for doc in "AI协作规范.md" "工程规范.md" "日常开发工作流.md" "quay使用指南.md"; do
  copy_file "docs/$doc"
done

for s in "bootstrap.sh" "emu" "quay_analyze.sh" "quay_test_suite.sh" "check_generated_files.sh" "with_device_lock.sh" "fast_adb_install.sh" "prepare_flutter_worktree.sh"; do
  copy_file "scripts/$s"
  chmod +x "$TARGET_ROOT/scripts/$s"
done

# 复制所有规范 skill 源目录（不复制软链，后面由 bootstrap.sh 重建三端软链）
mkdir -p "$TARGET_ROOT/.claude/skills"
for skill_dir in "$KIT_ROOT/.claude/skills"/*; do
  [ -d "$skill_dir" ] || continue
  skill_name="$(basename "$skill_dir")"
  dst_skill="$TARGET_ROOT/.claude/skills/$skill_name"
  if [ -e "$dst_skill" ] && [ "$FORCE" != "1" ]; then
    echo "跳过已存在 Skill: .claude/skills/$skill_name"
  else
    rm -rf "$dst_skill"
    cp -r "$skill_dir" "$dst_skill"
    echo "✓ 写入 Skill: .claude/skills/$skill_name"
  fi
done

if [ "$WITH_QUAY" = "1" ]; then
  copy_file ".quay/config.yml"
  mkdir -p "$TARGET_ROOT/goals" "$TARGET_ROOT/tasks"
  echo "✓ 已初始化 .quay/config.yml、goals/、tasks/"
fi

echo ""
echo "正在目标项目执行 bootstrap.sh..."
(cd "$TARGET_ROOT" && bash scripts/bootstrap.sh)
