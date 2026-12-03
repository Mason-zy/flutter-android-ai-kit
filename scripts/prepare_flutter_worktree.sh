#!/usr/bin/env bash
# prepare_flutter_worktree.sh — 为 Flutter / Android git worktree 补齐未入库构建与签名依赖
#
# 用途：隔离 git worktree 只含受控跟踪文件，本脚本从主检出只读补齐未入库的
#       pubspec_overrides.yaml、pubspec.lock、conanoutput_android、jniLibs 与签名配置。
#
# 用法：
#   bash scripts/prepare_flutter_worktree.sh [worktree_dir]
set -euo pipefail

WT_DIR="${1:-$(pwd -P)}"
WT_DIR="$(cd "$WT_DIR" && pwd -P)"

GIT_COMMON="$(git -C "$WT_DIR" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
if [ -z "$GIT_COMMON" ]; then
  echo "[prepare-wt] 未检测到 git 仓库：$WT_DIR" >&2
  exit 1
fi

MAIN_ROOT="${GIT_COMMON%/.git}"
if [ "$WT_DIR" = "$MAIN_ROOT" ]; then
  echo "[prepare-wt] 当前已在主检出目录，无需补齐：$WT_DIR" >&2
  exit 0
fi

echo "[prepare-wt] 主检出：$MAIN_ROOT → worktree：$WT_DIR" >&2

for rel in pubspec_overrides.yaml pubspec.lock android/key.properties; do
  if [ ! -e "$WT_DIR/$rel" ] && [ -f "$MAIN_ROOT/$rel" ]; then
    mkdir -p "$(dirname "$WT_DIR/$rel")"
    cp -f "$MAIN_ROOT/$rel" "$WT_DIR/$rel"
    echo "[prepare-wt] 已复制 $rel" >&2
  fi
done

if [ ! -e "$WT_DIR/conanoutput_android" ] && [ -d "$MAIN_ROOT/conanoutput_android" ]; then
  ln -s "$MAIN_ROOT/conanoutput_android" "$WT_DIR/conanoutput_android"
  echo "[prepare-wt] 已软链 conanoutput_android" >&2
fi

SRC_JNI="$MAIN_ROOT/android/app/src/main/jniLibs"
DST_JNI="$WT_DIR/android/app/src/main/jniLibs"
if [ -d "$SRC_JNI" ]; then
  while IFS= read -r -d '' f; do
    rel_jni="${f#$SRC_JNI/}"
    if [ ! -e "$DST_JNI/$rel_jni" ]; then
      mkdir -p "$(dirname "$DST_JNI/$rel_jni")"
      cp -f "$f" "$DST_JNI/$rel_jni"
    fi
  done < <(find "$SRC_JNI" -type f -name '*.so' -print0)
  echo "[prepare-wt] jniLibs 已补齐" >&2
fi

if [ -d "$MAIN_ROOT/android/app" ]; then
  for ks in "$MAIN_ROOT"/android/app/*.jks "$MAIN_ROOT"/android/app/*.keystore; do
    [ -e "$ks" ] || continue
    b="$(basename "$ks")"
    if [ ! -e "$WT_DIR/android/app/$b" ]; then
      cp -f "$ks" "$WT_DIR/android/app/$b"
      echo "[prepare-wt] 已复制签名库 android/app/$b" >&2
    fi
  done
fi

echo "[prepare-wt] ✅ worktree 依赖准备完成" >&2
