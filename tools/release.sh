#!/usr/bin/env bash
# pan-gaming: release.sh — auto bump version + commit + tag + push GitHub
# Usage:
#   tools/release.sh              auto: patch bump (0.2.0 → 0.2.1)
#   tools/release.sh minor        0.2.0 → 0.3.0
#   tools/release.sh major        0.2.0 → 1.0.0
#   tools/release.sh v1.2.3       set version cụ thể
#   tools/release.sh --dry-run    chỉ xem sẽ làm gì, không commit/push
#
# Flow: đọc VERSION → bump → sync.sh (regenerate plugin.json) →
#       git add -A → commit "release vX.Y.Z" → tag vX.Y.Z → push master + tag.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 2

BUMP="patch"; DRY=0; EXPLICIT=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    patch|minor|major) BUMP="$a" ;;
    v[0-9]*|[0-9]*) EXPLICIT="${a#v}" ;;
    *) echo "❌ Tham số lạ: $a" >&2; exit 2 ;;
  esac
done

[ -f VERSION ] || { echo "❌ Thiếu VERSION" >&2; exit 2; }
CUR=$(tr -d '[:space:]' < VERSION)
IFS='.' read -r MAJ MIN PAT <<< "$CUR"
case "$BUMP" in
  major) NEW="$((MAJ+1)).0.0" ;;
  minor) NEW="$MAJ.$((MIN+1)).0" ;;
  *)     NEW="$MAJ.$MIN.$((PAT+1))" ;;
esac
[ -n "$EXPLICIT" ] && NEW="$EXPLICIT"

echo "=== pan-gaming release ==="
echo "Version: $CUR → $NEW  (mode: ${EXPLICIT:-$BUMP})"

if [ "$DRY" -eq 1 ]; then
  echo "[dry-run] sẽ: ghi VERSION=$NEW → sync → commit → tag v$NEW → push"
  git status --short | head -10
  exit 0
fi

# 1. version mới
echo "$NEW" > VERSION

# 2. regenerate bản copy (plugin.json nhận VERSION mới)
bash tools/sync.sh . >/dev/null && echo "✅ sync xong"

# 3. commit + tag + push
git add -A
if git diff --cached --quiet; then
  echo "ℹ️  Không có thay đổi nào để commit."
else
  git commit -qm "release v$NEW" && echo "✅ commit release v$NEW"
fi

git tag -f "v$NEW" && echo "✅ tag v$NEW"
git push origin master --tags 2>&1 | tail -3

echo ""
echo "🎉 Đã release v$NEW → GitHub Release tự tạo qua workflow"
echo "   https://github.com/locht/pan-gaming/releases"
