#!/usr/bin/env bash
# pan-gaming: repo-scan.sh — tổng hợp game-lint + save-audit (+ secret nếu pan-security có)
# Usage: repo-scan.sh <thư-mục> [--no-fail]
set -u

TARGET="${1:-.}"
NO_FAIL=0
[ "${2:-}" = "--no-fail" ] && NO_FAIL=1
[ $# -eq 0 ] && { echo "Usage: $0 <dir> [--no-fail]" >&2; exit 2; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=========================================="
echo "  PAN-GAMING repo-scan: $TARGET"
echo "=========================================="
echo ""

EXIT=0

echo "### 1/3 platform-detect ###"
bash "$SCRIPT_DIR/platform-detect.sh" "$TARGET" || true
echo ""

echo "### 2/3 game-lint ###"
bash "$SCRIPT_DIR/game-lint.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail)
[ $? -ne 0 ] && EXIT=1
echo ""

echo "### 3/4 save-audit ###"
bash "$SCRIPT_DIR/save-audit.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail)
[ $? -ne 0 ] && EXIT=1
echo ""

echo "### 4/4 determinism-check ###"
bash "$SCRIPT_DIR/determinism-check.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail)
[ $? -ne 0 ] && EXIT=1
echo ""

# Nếu pan-security cùng hệ thống → chạy các scanner bảo mật liên quan
# (client code hay leak key, web game có XSS/SQLi, CI có script injection)
PSEC_DIR=""
for cand in "$SCRIPT_DIR/../pan-security/scripts" \
            "$TARGET/.pan-security/scripts" \
            "$TARGET/../pan-security/scripts"; do
  [ -d "$cand" ] && PSEC_DIR="$cand" && break
done

if [ -n "$PSEC_DIR" ]; then
  for sc in secret-scan owasp-scan; do
    [ -f "$PSEC_DIR/$sc.sh" ] || continue
    echo "### bonus: $sc (pan-security) ###"
    bash "$PSEC_DIR/$sc.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail) || EXIT=1
    echo ""
  done
  # ci-audit chỉ có nghĩa khi có .github/workflows
  if [ -f "$PSEC_DIR/ci-audit.sh" ] && [ -d "$TARGET/.github/workflows" ]; then
    echo "### bonus: ci-audit (pan-security) ###"
    bash "$PSEC_DIR/ci-audit.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail) || EXIT=1
    echo ""
  fi
  # git-secret-scan: secret trong history (chỉ khi là git repo)
  if [ -f "$PSEC_DIR/git-secret-scan.sh" ] && git -C "$TARGET" rev-parse --git-dir >/dev/null 2>&1; then
    echo "### bonus: git-secret-scan (pan-security) ###"
    bash "$PSEC_DIR/git-secret-scan.sh" "$TARGET" $([ $NO_FAIL -eq 1 ] && echo --no-fail) || EXIT=1
    echo ""
  fi
else
  echo "(pan-security không tìm thấy — bỏ qua bonus security scan)"
  echo "   Nếu repo có pan-security: bash <pan-security>/scripts/secret-scan.sh $TARGET"
fi

echo "=========================================="
if [ $EXIT -eq 0 ]; then
  echo "✅ repo-scan: không có 🔴 block"
else
  echo "❌ repo-scan: có 🔴 block — fix trước khi commit/ship"
fi
echo "=========================================="
exit $EXIT
