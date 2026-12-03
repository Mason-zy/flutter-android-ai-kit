#!/usr/bin/env bash
# check_generated_files.sh — 检查是否手改了代码生成产物（可作为 Task AC 或自定义门禁）
set -euo pipefail

BASELINE="${1:-develop}"
CHANGED=$(git diff --name-only "${BASELINE}...HEAD" 2>/dev/null || true)

if [ -z "$CHANGED" ]; then
  echo "相对 ${BASELINE} 无改动"
  exit 0
fi

FORBIDDEN=$(echo "$CHANGED" | grep -E '\.(g|freezed)\.dart$|^lib/generated/' || true)
if [ -n "$FORBIDDEN" ]; then
  echo "检测到疑似手改生成文件，请确认是否为受控代码生成更新：" >&2
  echo "$FORBIDDEN" >&2
  exit 1
fi

echo "✓ 未检测到生成文件违规修改"
