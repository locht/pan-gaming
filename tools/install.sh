#!/usr/bin/env bash
# pan-gaming: install.sh — cài pan-gaming vào project game đích
# Usage: install.sh <đường-dẫn-project> [--minimal] [--hook]
#   --minimal: chỉ copy AGENTS.md + scripts (không tạo plugin structure)
#   --hook:    cài thêm git pre-commit hook chạy repo-scan
set -u

SRC="$(cd "$(dirname "$0")/.." && pwd)"
DST="${1:-}"
MINIMAL=0; HOOK=0
for a in "$@"; do
  [ "$a" = "--minimal" ] && MINIMAL=1
  [ "$a" = "--hook" ] && HOOK=1
done

[ -z "$DST" ] && { echo "Usage: $0 <project-dir> [--minimal]" >&2; exit 2; }
[ -d "$DST" ] || { echo "❌ Không phải thư mục: $DST" >&2; exit 2; }

if [ "$MINIMAL" -eq 1 ]; then
  mkdir -p "$DST/.pan-gaming/scripts" "$DST/.pan-gaming/references"
  cp "$SRC/AGENTS.md" "$DST/AGENTS.md"
  cp "$SRC/AGENTS.md" "$DST/.pan-gaming/AGENTS.md"
  cp "$SRC/SKILL.md" "$DST/.pan-gaming/SKILL.md"
  cp "$SRC"/scripts/*.sh "$DST/.pan-gaming/scripts/"
  cp "$SRC"/references/*.md "$DST/.pan-gaming/references/"
  cp "$SRC/rules/RULES.md" "$DST/.pan-gaming/RULES.md" 2>/dev/null || true
  mkdir -p "$DST/.pan-gaming/agents"
  cp "$SRC"/agents/*.md "$DST/.pan-gaming/agents/" 2>/dev/null || true
  chmod +x "$DST/.pan-gaming/scripts/"*.sh
  echo "✅ Minimal install → $DST (AGENTS.md + .pan-gaming/ skill pack)"
else
  # Full: sync toàn bộ tool files (.pan-gaming/ skill pack đã gồm scripts)
  bash "$SRC/tools/sync.sh" "$DST"
  echo ""
  echo "📌 Bước tiếp:"
  echo "   1. Review AGENTS.md đã sync vào project"
  echo "   2. Chạy thử: bash .pan-gaming/scripts/platform-detect.sh $DST"
fi

# Cài git pre-commit hook nếu --hook
if [ "$HOOK" -eq 1 ]; then
  HOOKDIR="$DST/.git/hooks"
  if [ -d "$HOOKDIR" ]; then
    cp "$SRC/tools/git-hooks/pre-commit" "$HOOKDIR/pre-commit"
    chmod +x "$HOOKDIR/pre-commit"
    echo "✅ Đã cài git pre-commit hook → game-lint + save-audit tự chạy mỗi commit"
  else
    echo "⚠️  Không thấy .git/ — bỏ qua hook (repo chưa init git?)"
  fi
fi

echo ""
echo "Khuyến nghị thêm: nếu project có pan-security, chạy"
echo "  bash <pan-security>/tools/install.sh $DST --minimal"
echo "để có secret-scan + injection-scan cho client code."
