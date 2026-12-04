#!/usr/bin/env bash
# pan-gaming: determinism-check.sh — quét rủi ro non-determinism trong
# simulation/netcode (phục vụ replay, lockstep, desync debugging)
# Usage: determinism-check.sh <file|thư-mục> [--no-fail]
# Exit: 0 = sạch/chỉ warn; 1 = có 🔴 (trừ khi --no-fail)
set -u

TARGET="${1:-.}"
NO_FAIL=0
[ "${2:-}" = "--no-fail" ] && NO_FAIL=1
[ $# -eq 0 ] && { echo "Usage: $0 <file|dir> [--no-fail]" >&2; exit 2; }

SKIP_DIRS='node_modules|\.git/|dist/|build/|Library/|Temp/|obj/|\.godot/|Binaries/|DerivedData|Pods/|\.vs/|Packages/'
PRUNE_DIRS=(node_modules .git .venv venv site-packages __pycache__ dist build Library Temp obj Binaries DerivedDataCache DerivedData Pods Packages .vs .godot .next out vendor third_party .dart_tool coverage Builds Logs target .idea .gradle .turbo .cache)
PRUNE_ARGS=()
for _d in "${PRUNE_DIRS[@]}"; do PRUNE_ARGS+=(-name "$_d" -o); done
PRUNE_ARGS=("${PRUNE_ARGS[@]:0:${#PRUNE_ARGS[@]}-1}")

CRITICAL=0
WARN=0

scan_file() {
  local f="$1"

  # path heuristic: file nằm trong vùng sim/netcode/battle → 🔴;
  # file khác chỉ có từ khóa sim trong content → 🟡 (vd backend timestamp)
  local ps
  # 'sim' phải là từ/path segment — tránh "Simple"/"rule-engine" (backend
  # DDD hay để rule/logic trong tên, không phải game sim)
  ps=$(printf '%s' "$f" | grep -icE 'simulat|Simulation|[a-z]sim([^a-z]|$)|\bsim\b|_sim([^a-z]|$)|/sim([^a-z]|$)|\.sim([^a-z]|$)|replay|lockstep|rollback|tick|battle|combat|multiplayer|network|domain|\bnet\b')

  # 🔴 BLOCK: wall-clock time trong file có vẻ là simulation/netcode
  # (Date.now/Time.time/unix timestamp — không deterministic giữa các máy/replay)
  if grep -qiE 'sim|netcode|\bnet\b|replay|lockstep|rollback|fixed|tick|desync|multiplayer|network|determin' "$f" 2>/dev/null; then
    while IFS= read -r line; do
      local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
      if [ "${ps:-0}" -gt 0 ]; then
        printf '🔴 %s:%s: WALL-CLOCK-IN-SIM  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        CRITICAL=$((CRITICAL+1))
      else
        printf '🟡 %s:%s: WALL-CLOCK?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        WARN=$((WARN+1))
      fi
    done < <(grep -niE 'Date\.now\(\)|Date\.UTC\(\)|new Date\(\)|DateTime\.Now|Time\.time\b|time\.time\(\)|datetime\.now|Instant::now|std::chrono::system_clock|gettimeofday|clock_gettime' "$f" 2>/dev/null | grep -v 'display\|Display\|HUD\|hud\|ui_time\|UITime' | head -15)
  fi

  # 🔴 BLOCK: unseeded RNG trong file sim/netcode (đã có trong game-lint,
  # nhưng nhấn mạnh cho determinism context)
  if grep -qiE 'sim|netcode|\bnet\b|replay|lockstep|rollback|fixed|tick|desync|multiplayer|network|determin' "$f" 2>/dev/null; then
    while IFS= read -r line; do
      local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
      if [ "${ps:-0}" -gt 0 ]; then
        printf '🔴 %s:%s: UNSEEDED-RNG-IN-SIM  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        CRITICAL=$((CRITICAL+1))
      else
        printf '🟡 %s:%s: UNSEEDED-RNG?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        WARN=$((WARN+1))
      fi
    done < <(grep -nE 'Math\.random\(\)|\brand\(\)|[^a-zA-Z]Random\.(Next|Range)\(|std::rand\(|FMath::RandRange\(|randi\(\)|randf\(\)' "$f" 2>/dev/null | grep -vE 'InitState|SetSeed|\.seed|seed[[:space:]]*=|srand|Seed\(|crypto|Crypto' | head -15)
  fi

  # 🟡 WARN: duyệt unordered container / dict trong sim (thứ tự không đảm bảo
  # giữa các ngôn ngữ/engine → desync tiềm ẩn)
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    printf '🟡 %s:%s: UNORDERED-ITER?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
    WARN=$((WARN+1))
  done < <(grep -niE 'for.*in.*dict|for.*of.*Map|foreach.*HashMap|iteritems|\.keys\(\)|Object\.keys|for k, v in|entities\.values\(\)|foreach.*Dictionary' "$f" 2>/dev/null | head -10)

  # 🟡 WARN: physics/render-time trong file sim (visual code lẫn vào sim)
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    case "$line" in
      *render*|*Render*|*draw*|*Draw*|*sprite*|*Sprite*|*camera*|*Camera*|*particle*|*Particle*)
        printf '🟡 %s:%s: VISUAL-IN-SIM?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        WARN=$((WARN+1));;
    esac
  done < <(grep -nE 'Update\(|_process\(|render\(|draw\(' "$f" 2>/dev/null | head -10)

  # 🟡 WARN: float literals chính xác cao / phép toán nhạy cảm trong sim
  # (gợi ý cân nhắc fixed-point nếu cần replay cross-platform)
  if grep -qiE 'sim|netcode|\bnet\b|replay|lockstep|rollback|tick|determin' "$f" 2>/dev/null; then
    local fcount
    fcount=$(grep -cE '[0-9]+\.[0-9]{6,}' "$f" 2>/dev/null)
    if [ "${fcount:-0}" -ge 5 ]; then
      printf '🟡 %s: %s float literal độ chính xác cao — cân nhắc fixed-point cho cross-platform replay\n' "$f" "$fcount"
      WARN=$((WARN+1))
    fi
  fi
}

process() {
  local p="$1"
  if [ -d "$p" ]; then
    while IFS= read -r f; do
      echo "$f" | grep -qE "($SKIP_DIRS)" || scan_file "$f"
    done < <(find "$p" \( -type d \( "${PRUNE_ARGS[@]}" \) -prune \) -o -type f \( -name "*.cs" -o -name "*.gd" -o -name "*.js" -o -name "*.ts" -o -name "*.tsx" -o -name "*.jsx" -o -name "*.rs" -o -name "*.cpp" -o -name "*.cc" -o -name "*.h" -o -name "*.hpp" -o -name "*.java" -o -name "*.kt" -o -name "*.swift" -o -name "*.lua" -o -name "*.py" \) -print 2>/dev/null)
  else
    scan_file "$p"
  fi
}

export -f scan_file 2>/dev/null
process "$TARGET"

echo ""
echo "=== determinism-check summary ==="
echo "🔴 BLOCK: $CRITICAL   🟡 WARN: $WARN"
echo "Dùng khi: game có replay/lockstep/netcode cần deterministic (G03/G12)"
echo "Ref: references/determinism.md"

if [ $CRITICAL -gt 0 ] && [ $NO_FAIL -eq 0 ]; then exit 1; fi
exit 0
