#!/usr/bin/env bash
# pan-gaming: install.sh — bootstrap cài đặt không cần clone thủ công
#
# Cách dùng:
#   curl -fsSL https://raw.githubusercontent.com/locht/pan-gaming/master/install.sh | bash -s /path/to/project
#   ./install.sh /path/to/project [--minimal] [--hook]     (chạy từ repo gốc)
#
# Script tự clone depth-1 vào thư mục tạm rồi gọi tools/install.sh —
# người dùng/agent KHÔNG cần tự git clone.
set -euo pipefail

REPO="https://github.com/locht/pan-gaming"
HERE="$(cd "$(dirname "$0")" && pwd)"

# Chạy như file local từ trong repo pan-gaming → dùng trực tiếp, không clone.
# NOTE: khi chạy qua `curl | bash` thì $0 = "bash"/"-bash" và dirname=$PWD —
# nếu cwd tình cờ là repo pan-* khác (pan-security...) sẽ cài nhầm bộ đó.
# Phải check $0 là path thật + marker pan-gaming.sh (pan-security có
# pan-security.sh, không có pan-gaming.sh).
case "$(basename "$0" 2>/dev/null)" in
  bash|sh|zsh|-bash|-sh) IS_SCRIPT=0 ;;
  *) IS_SCRIPT=1 ;;
esac
if [ "$IS_SCRIPT" = 1 ] && [ -f "$HERE/pan-gaming.sh" ] && [ -f "$HERE/tools/install.sh" ]; then
  exec bash "$HERE/tools/install.sh" "$@"
fi

TARGET="${1:-}"
[ -z "$TARGET" ] && { echo "Usage: install.sh <project-dir> [--minimal] [--hook]" >&2; exit 2; }
[ -d "$TARGET" ] || { echo "❌ Không phải thư mục: $TARGET" >&2; exit 2; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "Đang tải pan-gaming..."
git clone --depth 1 --quiet "$REPO" "$TMP/pan-gaming"

bash "$TMP/pan-gaming/tools/install.sh" "$TARGET" "${@:2}"
