#!/usr/bin/env bash
# fast_adb_install.sh — 校验设备 APK SHA256 并在需要时压缩快传安装
#
# 用途：
#   1. 比对设备已安装 APK 与目标 APK 的 SHA256，一致则跳过重复安装；
#   2. 若配置了远端 Windows SSH 通道（EMU_WIN_HOST），通过 scp -C 压缩传到远端后
#      在宿主机本地执行 adb install（大幅缩短大 APK 跨隧道耗时）；
#   3. 否则回退为标准 adb install -r -t。
#
# 用法：
#   bash scripts/fast_adb_install.sh <serial> <package> <apk_path> [--force]
#
# 可选环境变量（远端 Windows 加速模式）：
#   EMU_WIN_HOST   Windows SSH 目标（例：user@127.0.0.1）
#   EMU_WIN_PORT   Windows SSH 端口（默认：22223）
#   EMU_SSH_KEY    SSH 私钥路径（默认：$HOME/.ssh/id_ed25519）
#   EMU_ADB_WIN    Windows 侧 adb.exe 路径（默认：adb）
set -euo pipefail

if [ $# -lt 3 ]; then
  echo "用法: $0 <serial> <package> <apk_path> [--force]" >&2
  exit 2
fi

SERIAL="$1"
PKG="$2"
APK_PATH="$3"
FORCE=0
if [ "${4:-}" = "--force" ]; then
  FORCE=1
fi

if [ ! -f "$APK_PATH" ]; then
  echo "[fast-install] 找不到 APK：$APK_PATH" >&2
  exit 1
fi

export ADB_SERVER_SOCKET="${ADB_SERVER_SOCKET:-tcp:127.0.0.1:15037}"
ADB="${ADB_BIN:-$(command -v adb || echo "$HOME/Android/Sdk/platform-tools/adb")}"

LOCAL_SHA="$(sha256sum "$APK_PATH" | awk '{print $1}')"
echo "[fast-install] 目标 APK SHA256=$LOCAL_SHA" >&2

if [ "$FORCE" != "1" ]; then
  INSTALLED_PATH="$("$ADB" -s "$SERIAL" shell pm path "$PKG" 2>/dev/null | head -n 1 | tr -d '\r' | sed 's/^package://')"
  if [ -n "$INSTALLED_PATH" ]; then
    REMOTE_SHA="$("$ADB" -s "$SERIAL" shell "sha256sum '$INSTALLED_PATH'" 2>/dev/null | awk '{print $1}' | tr -d '\r')"
    if [ "$REMOTE_SHA" = "$LOCAL_SHA" ]; then
      echo "[fast-install] 设备已安装同一 APK（SHA256 一致），跳过安装" >&2
      exit 0
    fi
  fi
fi

WIN_HOST="${EMU_WIN_HOST:-}"
WIN_PORT="${EMU_WIN_PORT:-22223}"
WIN_KEY="${EMU_SSH_KEY:-$HOME/.ssh/id_ed25519}"
ADB_WIN="${EMU_ADB_WIN:-adb}"

install_via_win_scp() {
  [ -n "$WIN_HOST" ] && [ -f "$WIN_KEY" ] || return 1
  local remote_name="fast_install_${LOCAL_SHA:0:12}.apk"
  echo "[fast-install] 通过压缩通道传包到宿主机并本地安装（$remote_name）..." >&2
  scp -C -P "$WIN_PORT" -i "$WIN_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    "$APK_PATH" "${WIN_HOST}:AppData/Local/Temp/${remote_name}" >/dev/null || return 1

  local ps_cmd="\$apk=(Join-Path \$env:TEMP '${remote_name}'); & '$ADB_WIN' -s $SERIAL install -r -t \$apk; \$rc=\$LASTEXITCODE; Remove-Item -Force \$apk -ErrorAction SilentlyContinue; exit \$rc"
  local enc
  enc=$(printf '%s' "$ps_cmd" | iconv -f UTF-8 -t UTF-16LE | base64 -w0)
  ssh -p "$WIN_PORT" -i "$WIN_KEY" -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=15 \
    "$WIN_HOST" "powershell -NoProfile -EncodedCommand $enc" | tr -d '\r'
}

if install_via_win_scp; then
  echo "[fast-install] 宿主机加速安装完成" >&2
  exit 0
fi

echo "[fast-install] 使用标准 adb install -r -t..." >&2
if ! "$ADB" -s "$SERIAL" install -r -t "$APK_PATH"; then
  echo "[fast-install] 覆盖安装失败，尝试先卸载再重装..." >&2
  "$ADB" -s "$SERIAL" uninstall "$PKG" >/dev/null 2>&1 || true
  "$ADB" -s "$SERIAL" install -r -t "$APK_PATH"
fi
