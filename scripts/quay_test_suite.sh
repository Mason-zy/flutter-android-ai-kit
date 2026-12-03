#!/usr/bin/env bash
# quay 增量优先 + 每日全量测试入口
# 兼容 quay mechanical fan-in 传入的取值参数（--for-task / --buckets / --root 等）
set -euo pipefail

scriptName=$(basename "$0")
logInfo() { echo "[${scriptName}] $1"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --for-task|--buckets|--root|--state-dir|--runner|--log-file|--run-id)
      shift 2
      ;;
    --test-concurrency=*|--allow-thin)
      shift
      ;;
    -*)
      shift
      ;;
    *)
      echo "[${scriptName}] error: 不接受位置参数: $1" >&2
      exit 2
      ;;
  esac
done

rootDir=$(cd "$(dirname "$0")/.." && pwd)
cd "$rootDir"

if [ ! -f "pubspec.yaml" ]; then
  logInfo "未检测到 pubspec.yaml（纯模板仓库或非 Flutter 目录），跳过 Flutter 测试"
  exit 0
fi

gitCommon=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)
mainRoot=${gitCommon%/.git}
for f in pubspec_overrides.yaml pubspec.lock; do
  [ -f "$f" ] && continue
  if [ -n "$mainRoot" ] && [ -f "$mainRoot/$f" ]; then
    cp "$mainRoot/$f" "$f"
    logInfo "已从 ${mainRoot} 补齐 ${f}"
  fi
done

if [ -f ".fvmrc" ] && command -v fvm >/dev/null 2>&1; then
  FLUTTER_CMD=(fvm flutter)
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER_CMD=(flutter)
else
  FLUTTER_CMD=("${QUAY_FLUTTER_BIN:-$HOME/opt/flutter/bin/flutter}")
fi

logInfo "执行依赖准备: ${FLUTTER_CMD[*]} pub get"
"${FLUTTER_CMD[@]}" pub get

concurrency="${QUAY_TEST_CONCURRENCY:-8}"
baseline="${QUAY_TEST_BASELINE:-develop}"
fullMarker="${mainRoot:-$rootDir}/.quay/.last-full-suite"
now=$(date +%s)

runFull() {
  logInfo "执行全量测试（$1）"
  "${FLUTTER_CMD[@]}" test --concurrency="$concurrency"
  mkdir -p "$(dirname "$fullMarker")" 2>/dev/null || true
  date +%s > "$fullMarker" 2>/dev/null || true
}

if [ "${QUAY_FULL_SUITE:-0}" = "1" ]; then
  runFull "QUAY_FULL_SUITE=1"
  exit $?
fi

if [ -f "$fullMarker" ]; then
  lastFull=$(cat "$fullMarker" 2>/dev/null || echo 0)
  case "$lastFull" in ''|*[!0-9]*) lastFull=0 ;; esac
  if [ $((now - lastFull)) -ge 86400 ]; then
    runFull "距上次全量已超过 24 小时"
    exit $?
  fi
else
  runFull "尚无全量记录"
  exit $?
fi

currentBranch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
if [ "$currentBranch" = "$baseline" ]; then
  runFull "当前分支即基线 $baseline"
  exit $?
fi

changed=$(git diff --name-only "${baseline}...HEAD" -- 'lib/' 'test/' 'pubspec.yaml' 'pubspec.lock' 2>/dev/null || true)
if [ -z "$changed" ]; then
  logInfo "相对 $baseline 无 Dart/Pubspec 改动，跳过测试"
  exit 0
fi

if echo "$changed" | grep -qE '^(lib/core/|lib/di/|pubspec\.yaml|pubspec\.lock)'; then
  runFull "改动涉及高风险路径（core/di/pubspec）"
  exit $?
fi

tests=()
while IFS= read -r f; do
  [ -z "$f" ] && continue
  case "$f" in
    test/*) [ -f "$f" ] && tests+=("$f") ;;
    lib/*.dart)
      rel=${f#lib/}
      candidate="test/${rel%.dart}_test.dart"
      [ -f "$candidate" ] && tests+=("$candidate")
      testDir=$(dirname "test/$rel")
      if [ -d "$testDir" ]; then
        while IFS= read -r t; do
          tests+=("$t")
        done < <(find "$testDir" -maxdepth 1 -name '*_test.dart' -type f 2>/dev/null)
      fi
      ;;
  esac
done <<< "$changed"

if [ ${#tests[@]} -gt 0 ]; then
  mapfile -t tests < <(printf '%s\n' "${tests[@]}" | sort -u)
fi

if [ ${#tests[@]} -eq 0 ]; then
  logInfo "改动未映射到任何测试文件，跳过测试（增量模式）"
  exit 0
fi

logInfo "执行增量测试: ${#tests[@]} 个测试文件"
"${FLUTTER_CMD[@]}" test "${tests[@]}" --concurrency="$concurrency"
