#!/usr/bin/env bash
# with_device_lock.sh — Android 设备独占锁包装器（基于 flock）
#
# 用途：防止多个 quay worker 或自动化脚本同时向同一台设备推包、安装或点击 UI 导致冲突。
#
# 用法：
#   bash scripts/with_device_lock.sh <serial> <command> [args...]
#
# 环境变量：
#   DEVICE_LOCK_DIR      锁文件目录（默认：$HOME/.cache/android-ai-kit/locks）
#   DEVICE_LOCK_TIMEOUT  等待锁超时秒数（默认：900，设为 0 表示非阻塞立即失败）
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "用法: $0 <device-serial> <command> [args...]" >&2
  exit 2
fi

SERIAL="$1"
shift

LOCK_DIR="${DEVICE_LOCK_DIR:-$HOME/.cache/android-ai-kit/locks}"
TIMEOUT="${DEVICE_LOCK_TIMEOUT:-900}"
SAFE_SERIAL="$(printf '%s' "$SERIAL" | tr -c 'A-Za-z0-9_.-' '_')"
LOCK_FILE="${LOCK_DIR}/${SAFE_SERIAL}.lock"

mkdir -p "$LOCK_DIR"

if [ "${DEVICE_LOCK_HELD:-}" = "$SAFE_SERIAL" ]; then
  exec "$@"
fi

exec 9>"$LOCK_FILE"
if [ "$TIMEOUT" = "0" ]; then
  if ! flock -n 9; then
    echo "[device-lock] 设备 $SERIAL 正被其他任务占用（锁：$LOCK_FILE）" >&2
    exit 1
  fi
else
  echo "[device-lock] 等待设备锁：$SERIAL（超时 ${TIMEOUT}s）" >&2
  if ! flock -w "$TIMEOUT" 9; then
    echo "[device-lock] 等待设备 $SERIAL 锁超时（${TIMEOUT}s）" >&2
    exit 1
  fi
fi

export DEVICE_LOCK_HELD="$SAFE_SERIAL"
echo "[device-lock] 已获取设备锁：$SERIAL" >&2
"$@"
