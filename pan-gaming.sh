#!/usr/bin/env bash
# pan-gaming: entry point duy nhất — dispatcher tới các scanner
# Usage:
#   ./pan-gaming.sh detect <path>   detect engine + platform
#   ./pan-gaming.sh lint <path>     game-lint (RNG/secret/alloc/input...)
#   ./pan-gaming.sh save <path>     save-audit (version/atomic/validate...)
#   ./pan-gaming.sh scan <path>     repo-scan tổng hợp
#   ./pan-gaming.sh det <path>      determinism-check (replay/netcode)
#   ./pan-gaming.sh hook <file>     hook-game-check trên 1 file
#   ./pan-gaming.sh test            chạy test suite
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
S="$ROOT/scripts"

cmd="${1:-help}"; shift 2>/dev/null || true

case "$cmd" in
  detect)  exec bash "$ROOT/scripts/platform-detect.sh" "$@" ;;
  lint)    exec bash "$S/game-lint.sh" "$@" ;;
  save)    exec bash "$S/save-audit.sh" "$@" ;;
  scan)    exec bash "$S/repo-scan.sh" "$@" ;;
  det)     exec bash "$S/determinism-check.sh" "$@" ;;
  detcheck) exec bash "$S/determinism-check.sh" "$@" ;;
  hook)    exec bash "$ROOT/tools/hook-game-check.sh" "$@" ;;
  test)    exec bash "$ROOT/tests/run-tests.sh" ;;
  *)       sed -n '2,15p' "$0"; exit 0 ;;
esac
