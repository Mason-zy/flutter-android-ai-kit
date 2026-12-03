#!/usr/bin/env bash
# bootstrap.sh — 当前 Flutter / Android AI 开发仓库一键检查与 MCP/Skill 配齐脚本
#
# 用法：
#   bash scripts/bootstrap.sh                 # 检查工具链、ADB 隧道、生成 .mcp.json、同步 skill 软链
#   bash scripts/bootstrap.sh --install-mcp   # 若本机未激活 marionette_mcp，自动执行 dart pub global activate
set -euo pipefail

INSTALL_MCP=0
for arg in "$@"; do
  case "$arg" in
    --install-mcp) INSTALL_MCP=1 ;;
    -h|--help)
      sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "未知参数: $arg" >&2
      exit 2
      ;;
  esac
done

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT_DIR"

echo "=== 1. 检查基础工具链 ==="
if [ -f ".fvmrc" ] && command -v fvm >/dev/null 2>&1; then
  FLUTTER_BIN="$(command -v fvm)"
  FLUTTER_CMD=(fvm flutter)
  DART_BIN="$(fvm which dart 2>/dev/null || command -v dart || true)"
else
  FLUTTER_BIN="$(command -v flutter || true)"
  FLUTTER_CMD=(flutter)
  DART_BIN="$(command -v dart || true)"
fi

if [ -n "$FLUTTER_BIN" ]; then
  echo "✓ Flutter: $("${FLUTTER_CMD[@]}" --version 2>/dev/null | head -n 1)"
else
  echo "⚠ 未找到 flutter（请确认 PATH 或安装 FVM）"
fi

if [ -z "$DART_BIN" ] && [ -n "$FLUTTER_BIN" ]; then
  FLUTTER_REAL="$(readlink -f "$(command -v flutter)" 2>/dev/null || true)"
  if [ -n "$FLUTTER_REAL" ] && [ -x "$(dirname "$FLUTTER_REAL")/cache/dart-sdk/bin/dart" ]; then
    DART_BIN="$(dirname "$FLUTTER_REAL")/cache/dart-sdk/bin/dart"
  fi
fi

if [ -n "$DART_BIN" ]; then
  echo "✓ Dart: $DART_BIN ($("$DART_BIN" --version 2>&1))"
else
  echo "⚠ 未找到 dart，请先配置 Flutter/Dart SDK"
fi

command -v java >/dev/null 2>&1 && echo "✓ Java: $(java -version 2>&1 | head -n 1)" || echo "⚠ 未找到 java"
command -v adb >/dev/null 2>&1 && echo "✓ ADB: $(adb --version 2>&1 | head -n 1)" || echo "⚠ 未找到 adb"

echo ""
echo "=== 2. 同步三端 Skill 软链 (.claude / .agents / .codex) ==="
mkdir -p .claude/skills .agents/skills .codex/skills
for src in .claude/skills/*; do
  [ -d "$src" ] || continue
  name="$(basename "$src")"
  for target in .agents/skills .codex/skills; do
    dst="$target/$name"
    if [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
      ln -s "../../.claude/skills/$name" "$dst"
      echo "✓ 已链接 $dst -> ../../.claude/skills/$name"
    fi
  done
done
echo "✓ 当前有效 Skill 数量: $(find .claude/skills -mindepth 1 -maxdepth 1 -exec test -f '{}/SKILL.md' \; -print | wc -l)"

echo ""
echo "=== 3. 配置项目级 .mcp.json (dart + marionette) ==="
MARIONETTE_SNAP=""
PUB_CACHE_DIR="${PUB_CACHE:-$HOME/.pub-cache}"
if [ -d "$PUB_CACHE_DIR/global_packages/marionette_mcp/bin" ]; then
  MARIONETTE_SNAP="$(find "$PUB_CACHE_DIR/global_packages/marionette_mcp/bin" -maxdepth 1 -name 'marionette_mcp.dart*.snapshot' | head -n 1 || true)"
fi

if [ -z "$MARIONETTE_SNAP" ] && [ "$INSTALL_MCP" = "1" ] && [ -n "$DART_BIN" ]; then
  echo "正在激活 marionette_mcp..."
  "$DART_BIN" pub global activate marionette_mcp
  MARIONETTE_SNAP="$(find "$PUB_CACHE_DIR/global_packages/marionette_mcp/bin" -maxdepth 1 -name 'marionette_mcp.dart*.snapshot' 2>/dev/null | head -n 1 || true)"
fi

DART_CMD="${DART_BIN:-dart}"
if [ -n "$MARIONETTE_SNAP" ]; then
  cat > .mcp.json <<JSON
{
  "mcpServers": {
    "dart": {
      "command": "${DART_CMD}",
      "args": [
        "mcp-server"
      ]
    },
    "marionette": {
      "command": "${DART_CMD}",
      "args": [
        "${MARIONETTE_SNAP}"
      ]
    }
  }
}
JSON
  echo "✓ 已生成 .mcp.json（marionette 使用本地 snapshot：$MARIONETTE_SNAP）"
else
  cat > .mcp.json <<JSON
{
  "mcpServers": {
    "dart": {
      "command": "${DART_CMD}",
      "args": [
        "mcp-server"
      ]
    },
    "marionette": {
      "command": "${DART_CMD}",
      "args": [
        "pub",
        "global",
        "run",
        "marionette_mcp"
      ]
    }
  }
}
JSON
  echo "✓ 已生成 .mcp.json（未检测到 snapshot，使用 dart pub global run marionette_mcp；可执行 --install-mcp 预装）"
fi

echo ""
echo "=== 4. 检查脚本权限与设备连接 ==="
chmod +x scripts/bootstrap.sh scripts/install-into.sh scripts/emu scripts/quay_analyze.sh scripts/quay_test_suite.sh scripts/check_generated_files.sh scripts/with_device_lock.sh scripts/fast_adb_install.sh scripts/prepare_flutter_worktree.sh 2>/dev/null || true

if command -v adb >/dev/null 2>&1; then
  if [ -n "${ADB_SERVER_SOCKET:-}" ]; then
    echo "使用 ADB_SERVER_SOCKET=$ADB_SERVER_SOCKET"
  fi
  adb devices -l 2>&1 || echo "⚠ 无法连接 adb（如使用远程隧道请先设置 ADB_SERVER_SOCKET=tcp:127.0.0.1:15037）"
fi

echo ""
echo "✅ Bootstrap 完成。请阅读 AGENTS.md 与 docs/日常开发工作流.md 开始协作。"
