#!/bin/bash
# Uses only utilities supplied with macOS. See README.md before installation.
set -euo pipefail
umask 077
export LC_ALL=C

ROOT="$(cd "$(/usr/bin/dirname "$0")/.." && pwd -P)"
MODE="${1:-check}"
if [[ $# -gt 0 ]]; then shift; fi
APP='/Applications/Antigravity.app'
STATE_DIR="$HOME/Library/Application Support/Antigravity Chinese"
OPEN_APP=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --app) APP="${2:?缺少应用路径}"; shift 2 ;;
    --state-dir) STATE_DIR="${2:?缺少备份目录}"; shift 2 ;;
    --no-open) OPEN_APP=0; shift ;;
    *) printf '未知参数：%s\n' "$1" >&2; exit 2 ;;
  esac
done

fail() { printf '\n未执行：%s\n' "$*" >&2; exit 1; }
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1"; }
hash_file() { /usr/bin/shasum -a 256 "$1" | /usr/bin/awk '{print $1}'; }
expect_hash() { [[ "$(hash_file "$1")" == "$2" ]] || fail "文件校验失败：$1"; }
verify_signature() { /usr/bin/codesign --verify --deep --strict "$1"; }
verify_google() {
  verify_signature "$1"
  /usr/bin/codesign -dv "$1" 2>&1 | /usr/bin/grep -x 'TeamIdentifier=EQHXZ8M8AV' >/dev/null \
    || fail '原版应用不是预期的 Google 签名。'
}
is_running() {
  /bin/ps -axo command= | /usr/bin/awk -v prefix="$APP/Contents/" \
    'index($0, prefix) == 1 { found=1 } END { exit(found ? 0 : 1) }'
}

STAGE=''
SWAPPING=0
DONE=0
cleanup() {
  local result=$?
  trap - EXIT
  if [[ "$SWAPPING" == 1 && "$DONE" == 0 && -d "$STAGE/Previous.app" ]]; then
    printf '\n替换未完成，正在放回替换前的应用。\n' >&2
    if [[ -e "$APP" ]]; then
      /bin/mv "$APP" "$STAGE/Incomplete.app" || { printf '请保留此目录以便恢复：%s\n' "$STAGE" >&2; exit 1; }
    fi
    /bin/mv "$STAGE/Previous.app" "$APP" || { printf '请从此处手动恢复：%s\n' "$STAGE/Previous.app" >&2; exit 1; }
  fi
  if [[ -n "$STAGE" && -d "$STAGE" ]]; then /bin/rm -rf "$STAGE"; fi
  exit "$result"
}
trap cleanup EXIT

case "$MODE" in install|restore|check) ;; *) fail '用法：antigravity-zh.sh check|install|restore' ;; esac
[[ "$(/usr/bin/uname -s)" == Darwin ]] || fail '此包仅适用于 macOS。'
[[ "$(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null || true)" == 1 ]] \
  || fail '此包仅适用于 Apple Silicon（M 系列）Mac。'
[[ -d "$APP" && ! -L "$APP" ]] || fail "未找到应用，或应用路径是符号链接：$APP"
APP_PARENT="$(cd "$(/usr/bin/dirname "$APP")" && pwd -P)"
APP="$APP_PARENT/$(/usr/bin/basename "$APP")"
INFO="$APP/Contents/Info.plist"
ASAR="$APP/Contents/Resources/app.asar"
MANIFEST="$ROOT/payload/manifest.plist"
VERSION="$(plist "$MANIFEST" appVersion)"
ORIGINAL_HASH="$(plist "$MANIFEST" originalAsarSha256)"
PATCHED_HASH="$(plist "$MANIFEST" candidateAsarSha256)"
HEADER_HASH="$(plist "$MANIFEST" candidateHeaderSha256)"
ORIGINAL_EXEC_HASH="$(plist "$MANIFEST" originalExecutableSha256)"
ACTUAL_VERSION="$(plist "$INFO" CFBundleShortVersionString)"
ACTUAL_BUILD="$(plist "$INFO" CFBundleVersion)"
printf '反重力中文补丁 | 应用版本 %s | Apple Silicon\n应用：%s\n' "$VERSION" "$APP"
[[ "$ACTUAL_VERSION" == "$VERSION" && "$ACTUAL_BUILD" == "$VERSION" ]] \
  || fail "此包支持 $VERSION；当前为 $ACTUAL_VERSION（构建 $ACTUAL_BUILD）。请使用与当前版本匹配的补丁。"
[[ "$(plist "$INFO" CFBundleIdentifier)" == com.google.antigravity ]] || fail '应用标识不匹配。'
expect_hash "$ROOT/payload/app.bsdiff" "$(plist "$MANIFEST" deltaSha256)"
CURRENT_HASH="$(hash_file "$ASAR")"
case "$CURRENT_HASH" in
  "$ORIGINAL_HASH") CURRENT='original' ;;
  "$PATCHED_HASH") CURRENT='chinese' ;;
  *) fail '此应用与补丁基线不匹配，可能已更新或被其他补丁改动。' ;;
esac
if [[ "$MODE" == check ]]; then
  verify_signature "$APP"
  if [[ "$CURRENT" == original ]]; then
    expect_hash "$APP/Contents/MacOS/Antigravity" "$ORIGINAL_EXEC_HASH"
    verify_google "$APP"
    printf '\n检查通过：官方原版与此补丁匹配，可以安装。\n'
  else
    printf '\n检查通过：已经是此版本的中文补丁。\n'
  fi
  exit 0
fi
if [[ "$MODE" == install && "$CURRENT" == chinese ]]; then
  verify_signature "$APP"
  printf '\n当前已安装同一中文补丁，无需重复安装。\n'
  exit 0
fi
is_running && fail '请先保存工作，并用 Command+Q 完全退出目标 Antigravity，再运行此文件。'
[[ -w "$APP_PARENT" ]] || fail "当前用户无法写入 $APP_PARENT，请由管理员处理该应用的安装权限。"

if [[ "$MODE" == install ]]; then
  expect_hash "$APP/Contents/MacOS/Antigravity" "$ORIGINAL_EXEC_HASH"
  verify_google "$APP"
  printf '\n安装将修改 app.asar 和其完整性记录，并以本地签名替代 Google 签名。\n'
  printf '为运行本地签名版，仅主程序和四个 Antigravity 辅助进程会增加动态库签名校验例外。\n'
  printf '会保留 Hardened Runtime、原有 JIT 等权限，并先备份完整官方应用。\n'
  printf '输入「安装」并按回车继续；输入其他内容退出：'
  read -r answer || exit 0
  [[ "$answer" == 安装 ]] || exit 0
  /bin/mkdir -p "$STATE_DIR/Backups/$VERSION"
  BACKUP_DIR="$(/usr/bin/mktemp -d "$STATE_DIR/Backups/$VERSION/backup.XXXXXX")"
  BACKUP="$BACKUP_DIR/Antigravity.app"
  printf '\n正在备份官方应用……\n'
  /usr/bin/ditto "$APP" "$BACKUP"
  verify_google "$BACKUP"
  expect_hash "$BACKUP/Contents/Resources/app.asar" "$ORIGINAL_HASH"
  STAGE="$(/usr/bin/mktemp -d "$APP_PARENT/.antigravity-zh.XXXXXX")"
  CANDIDATE="$STAGE/Prepared.app"
  /usr/bin/ditto "$BACKUP" "$CANDIDATE"
  printf '正在生成中文界面……\n'
  /usr/bin/bspatch "$BACKUP/Contents/Resources/app.asar" "$STAGE/app.zh-CN.asar" "$ROOT/payload/app.bsdiff"
  expect_hash "$STAGE/app.zh-CN.asar" "$PATCHED_HASH"
  /bin/mv "$STAGE/app.zh-CN.asar" "$CANDIDATE/Contents/Resources/app.asar"
  /usr/libexec/PlistBuddy -c "Set :ElectronAsarIntegrity:Resources/app.asar:hash $HEADER_HASH" "$CANDIDATE/Contents/Info.plist"
  /bin/mkdir "$STAGE/entitlements"
  BUNDLES=(
    'Contents/Frameworks/Antigravity Helper (GPU).app'
    'Contents/Frameworks/Antigravity Helper (Renderer).app'
    'Contents/Frameworks/Antigravity Helper (Plugin).app'
    'Contents/Frameworks/Antigravity Helper.app'
    '.'
  )
  for i in "${!BUNDLES[@]}"; do
    /usr/bin/codesign -d --entitlements :- "$CANDIDATE/${BUNDLES[$i]}" > "$STAGE/entitlements/$i.plist" 2>/dev/null
    /usr/bin/plutil -lint "$STAGE/entitlements/$i.plist" >/dev/null
    [[ "$(plist "$STAGE/entitlements/$i.plist" com.apple.security.cs.allow-jit)" == true ]] || fail '原版 JIT 权限缺失。'
    if /usr/libexec/PlistBuddy -c 'Print :com.apple.security.cs.disable-library-validation' "$STAGE/entitlements/$i.plist" >/dev/null 2>&1; then
      /usr/libexec/PlistBuddy -c 'Set :com.apple.security.cs.disable-library-validation true' "$STAGE/entitlements/$i.plist"
    else
      /usr/libexec/PlistBuddy -c 'Add :com.apple.security.cs.disable-library-validation bool true' "$STAGE/entitlements/$i.plist"
    fi
  done
  printf '正在保留原有运行权限并完成本地签名……\n'
  /usr/bin/codesign --force --deep --sign - --timestamp=none \
    --preserve-metadata=identifier,entitlements,flags,runtime "$CANDIDATE"
  for i in "${!BUNDLES[@]}"; do
    /usr/bin/codesign --force --sign - --timestamp=none --preserve-metadata=identifier,flags,runtime \
      --entitlements "$STAGE/entitlements/$i.plist" "$CANDIDATE/${BUNDLES[$i]}"
  done
  verify_signature "$CANDIDATE"
  expect_hash "$CANDIDATE/Contents/Resources/app.asar" "$PATCHED_HASH"
  STATE_TEMP="$STAGE/state.plist"
  /usr/libexec/PlistBuddy -c "Add :appPath string $APP" "$STATE_TEMP" >/dev/null
  /usr/libexec/PlistBuddy -c "Add :backupPath string $BACKUP" "$STATE_TEMP"
  /usr/libexec/PlistBuddy -c "Add :appVersion string $VERSION" "$STATE_TEMP"
  /usr/libexec/PlistBuddy -c "Add :originalAsarSha256 string $ORIGINAL_HASH" "$STATE_TEMP"
else
  STATE_FILE="$STATE_DIR/state.plist"
  [[ -f "$STATE_FILE" ]] || fail "没有找到本安装器的备份记录：$STATE_FILE。请使用你原有的官方备份恢复。"
  [[ "$(plist "$STATE_FILE" appPath)" == "$APP" && "$(plist "$STATE_FILE" appVersion)" == "$VERSION" ]] \
    || fail '备份记录与目标应用不匹配。'
  BACKUP="$(plist "$STATE_FILE" backupPath)"
  [[ -d "$BACKUP" && ! -L "$BACKUP" ]] || fail '完整官方备份已丢失。'
  verify_google "$BACKUP"
  expect_hash "$BACKUP/Contents/Resources/app.asar" "$ORIGINAL_HASH"
  expect_hash "$BACKUP/Contents/MacOS/Antigravity" "$ORIGINAL_EXEC_HASH"
  if [[ "$CURRENT" == original ]]; then
    verify_google "$APP"
    printf '\n当前已经是对应的官方英文原版。\n'
    exit 0
  fi
  printf '\n将恢复完整的官方应用、Google 签名和原始运行权限。\n'
  printf '输入「恢复」并按回车继续；输入其他内容退出：'
  read -r answer || exit 0
  [[ "$answer" == 恢复 ]] || exit 0
  STAGE="$(/usr/bin/mktemp -d "$APP_PARENT/.antigravity-zh.XXXXXX")"
  CANDIDATE="$STAGE/Prepared.app"
  /usr/bin/ditto "$BACKUP" "$CANDIDATE"
  verify_google "$CANDIDATE"
fi

# Detect changes made while the staging copy was prepared.
is_running && fail '目标应用在准备期间被打开，请退出后重试。'
expect_hash "$ASAR" "$CURRENT_HASH"
[[ "$(plist "$INFO" CFBundleShortVersionString)" == "$VERSION" ]] || fail '准备期间应用版本发生变化。'
printf '正在替换应用……\n'
/bin/mv "$APP" "$STAGE/Previous.app"
SWAPPING=1
/bin/mv "$CANDIDATE" "$APP"
verify_signature "$APP"
if [[ "$MODE" == install ]]; then
  expect_hash "$ASAR" "$PATCHED_HASH"
  /bin/cp "$STATE_TEMP" "$STATE_DIR/state.plist.new"
  /bin/mv "$STATE_DIR/state.plist.new" "$STATE_DIR/state.plist"
  printf '\n中文补丁安装完成。\n完整官方备份：%s\n' "$BACKUP"
else
  expect_hash "$ASAR" "$ORIGINAL_HASH"
  verify_google "$APP"
  printf '\n已恢复官方英文原版。备份仍保留在：%s\n' "$BACKUP"
fi
DONE=1
if [[ "$OPEN_APP" == 1 ]]; then
  /usr/bin/open "$APP" || printf '请在 Finder 中打开 Antigravity。\n'
fi
