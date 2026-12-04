#!/usr/bin/env bash
# pan-gaming: hook-game-check.sh — PreToolUse hook cho Claude Code (và tool tương tự)
# Chạy game-lint + save-audit trên file sắp được Edit/Write.
# Input: JSON tool input trên stdin (Claude Code) hoặc đường dẫn file ở $1.
# Exit: 0 = OK/warn; 2 = BLOCK (có 🔴 critical trong file code game).
#
# Claude Code settings.json:
#   { "hooks": { "PreToolUse": [ { "matcher": "Edit|Write|MultiEdit",
#     "hooks": [ { "type": "command",
#       "command": "bash /path/to/pan-gaming/tools/hook-game-check.sh" } ] } ] } }
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
# scripts có thể nằm ở tools/../scripts hoặc .pan-gaming/scripts
if [ -d "$SCRIPT_DIR/scripts" ]; then
  LINT="$SCRIPT_DIR/scripts/game-lint.sh"
  SAVE="$SCRIPT_DIR/scripts/save-audit.sh"
elif [ -d "$SCRIPT_DIR/.pan-gaming/scripts" ]; then
  LINT="$SCRIPT_DIR/.pan-gaming/scripts/game-lint.sh"
  SAVE="$SCRIPT_DIR/.pan-gaming/scripts/save-audit.sh"
else
  exit 0  # không tìm thấy scripts → không chặn
fi

# Lấy file path: ưu tiên $1, fallback parse JSON stdin (file_path / notebook_path)
TARGET="${1:-}"
if [ -z "$TARGET" ] && [ ! -t 0 ]; then
  JSON=$(cat 2>/dev/null || true)
  TARGET=$(printf '%s' "$JSON" | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')
fi

[ -z "$TARGET" ] && exit 0
[ -f "$TARGET" ] || exit 0

# Chỉ check file code game — bỏ qua docs/asset/config
case "$TARGET" in
  *.md|*.txt|*.json|*.yaml|*.yml|*.toml|*.cfg|*.ini|*.png|*.jpg|*.jpeg|*.gif|*.webp|*.mp3|*.wav|*.ogg|*.ttf|*.otf|*.zip|*.pck|*.wasm|*.import|*.uid|*.meta|*.png|*.psd|*.blend|*.fbx|*.obj|*.gltf|*.glb) exit 0;;
esac

OUT=$(bash "$LINT" "$TARGET" --no-fail 2>&1)
RC=$?
# In warn để agent/user thấy, nhưng chỉ block khi có 🔴 file-level
printf '%s\n' "$OUT" | grep -E '🔴|🟡' | head -20
if printf '%s' "$OUT" | grep -qE '🔴 [^ ].*:[0-9]+:'; then
  echo "⛔ pan-gaming: file có 🔴 BLOCK — sửa trước khi tiếp tục (G03 RNG / G05 secret)."
  exit 2
fi

# save-audit chỉ chạy trên file có vẻ liên quan save (nhanh)
OUT2=$(bash "$SAVE" "$TARGET" --no-fail 2>&1)
printf '%s\n' "$OUT2" | grep -E '🔴|🟡' | head -10
if printf '%s' "$OUT2" | grep -qE '🔴 [^ ].*SAVE-INTEGRITY'; then
  echo "⛔ pan-gaming: save code thiếu integrity — xem references/save-storage.md"
  exit 2
fi

exit 0
