#!/usr/bin/env bash
# quay 静态检查门禁脚本（flutter analyze）
set -euo pipefail

if [ -f ".fvmrc" ] && command -v fvm >/dev/null 2>&1; then
  FLUTTER_CMD=(fvm flutter)
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER_CMD=(flutter)
else
  FLUTTER_CMD=("${QUAY_FLUTTER_BIN:-$HOME/opt/flutter/bin/flutter}")
fi

exec "${FLUTTER_CMD[@]}" analyze "$@"
