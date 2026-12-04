#!/usr/bin/env bash
# pan-gaming: game-lint.sh — quét lỗi game kinh điển trong code
# Usage: game-lint.sh <file|thư-mục> [--no-fail]
# Exit: 0 = sạch/chỉ warn; 1 = có 🔴 (trừ khi --no-fail)
set -u

TARGET="${1:-.}"
NO_FAIL=0
[ "${2:-}" = "--no-fail" ] && NO_FAIL=1
[ $# -eq 0 ] && { echo "Usage: $0 <file|dir> [--no-fail]" >&2; exit 2; }

SKIP_EXT='png|jpg|jpeg|gif|ico|webp|mp[34]|wav|ogg|ttf|otf|woff|zip|gz|pck|wasm|data|asset|prefab|unity|mat|anim|controller|shader|cginc|hlsl|glsl|lock|min\.js|map|meta|import|uid|tscn|tres'
SKIP_DIRS='node_modules|\.git/|dist/|build/|Library/|Temp/|obj/|\.godot/|Binaries/|DerivedData|Pods/|\.vs/|Packages/'
# Prune thư mục dependency/build/vendor — vừa nhanh vừa tránh noise
# (.venv/site-packages/node_modules chứa hàng nghìn file không phải code game)
PRUNE_DIRS=(node_modules .git .venv venv site-packages __pycache__ dist build Library Temp obj Binaries DerivedDataCache DerivedData Pods Packages .vs .godot .next out vendor third_party .dart_tool coverage Builds Logs target .idea .gradle .turbo .cache)
PRUNE_ARGS=()
for _d in "${PRUNE_DIRS[@]}"; do PRUNE_ARGS+=(-name "$_d" -o); done
PRUNE_ARGS=("${PRUNE_ARGS[@]:0:${#PRUNE_ARGS[@]}-1}")

is_skipped() {
  echo "$1" | grep -qE "\.($SKIP_EXT)$" && return 0
  echo "$1" | grep -qE "($SKIP_DIRS)" && return 0
  # Unity convention: Assets/**/Editor/ là editor-only assembly, không ship
  echo "$1" | grep -qE '/Editor/' && return 0
  return 1
}

# Chỉ quét file code game
CODE_EXT='cs|gd|js|jsx|ts|tsx|rs|cpp|cc|cxx|h|hpp|java|kt|swift|lua|tscn|gdshader'

CRITICAL=0
WARN=0
INFO=0
# flags cho phần "Gợi ý sửa" cuối report
H_RNG=0 H_SECRET=0 H_ALLOC=0 H_SPAWN=0 H_CLIENT=0 H_INPUT=0 H_DELTA=0 H_STATE=0 H_DEBUG=0

# In các dòng match $2 (ERE) nằm trong hàm update-loop
# (Update/_Process/_PhysicsProcess/LateUpdate/FixedUpdate/Tick/Simulate/_draw/OnGUI)
# $1 = file. Output "NR: <dòng>" — init function (Awake/Start/_Ready) không tính.
loop_hits() {
  # NOTE: macOS awk không hỗ trợ \1 trong sub() replacement → dùng match()+substr
  awk -v pat="$2" '
    /^[ \t]*[A-Za-z_]/ && /\)[ \t]*[{:]/ {
      if (match($0, /[A-Za-z_~][A-Za-z0-9_]*[ \t]*\(/)) {
        fname=substr($0, RSTART, RLENGTH)
        sub(/\($/, "", fname); sub(/[ \t]+$/, "", fname)
        if (fname !~ /^(if|for|while|switch|catch|using|lock|foreach|return|sizeof|new|elif|else|do|try|finally|except|when|and|or|not|func|def|fn|void|public|private|protected|static|virtual|override|internal|extern)$/) next
      }
    }
    $0 ~ pat && tolower(fname) ~ /update|_process|_physics_process|lateupdate|fixedupdate|tick|simulate|_draw|ongui|_integrate_forces/ { print NR": "$0 }
  ' "$1" 2>/dev/null | head -30
}

scan_file() {
  local f="$1"

  # heuristic 2 tầng:
  #  - STRONG (sim/netcode/replay/domain) → UNSEEDED-RNG là 🔴 (desync/replay sai)
  #  - WEAK (game/match/quest...) → 🟡 review (casual game thường không cần deterministic)
  local strong weak
  strong=$(printf '%s' "$f" | grep -icE 'battle|combat|sim|replay|lockstep|rollback|/net|pvp|multiplayer|network|domain|engine|tick|spawn|core|gameplay|/ai/')
  weak=$(printf '%s' "$f" | grep -icE 'game|match|raid|loot|quest|skill|level|stage|wave|turn|card|deck|enemy|player')
  local gp=0
  [ "${strong:-0}" -gt 0 ] || [ "${weak:-0}" -gt 0 ] && gp=1
  [ "${strong:-0}" -gt 0 ] && gp=2
  # override: file UI/render/audio/animation → RNG thường là cosmetic,
  # không cần deterministic dù project path có chứa "Game"/"engine"
  if [ "$gp" -gt 0 ] && printf '%s' "$f" | grep -qE '/ui/|/UI/|HUD|View|Screen|Menu|Widget|Render|Canvas|VFX|/FX/|Particle|Audio|Sound|Music|Localiz|Locale|I18n|Anim|Camera'; then
    gp=0
  fi

  # 🔴 BLOCK: RNG không seed trong gameplay (Math.random / rand / Random())
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    # Bỏ qua dòng có crypto/security context rõ ràng
    case "$line" in
      *crypto*|*Crypto*|*secure*|*Secure*|*token*|*Token*|*password*|*nonce*) continue;;
    esac
    if [ "${gp:-0}" -ge 2 ]; then
      printf '🔴 %s:%s: UNSEEDED-RNG  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
      CRITICAL=$((CRITICAL+1))
    else
      printf '🟡 %s:%s: UNSEEDED-RNG?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
      WARN=$((WARN+1))
    fi
    H_RNG=1
  done < <(grep -nE 'Math\.random\(\)|\brand\(\)|[^a-zA-Z]Random\.(Next|Range)\(|std::rand\(|srand\(' "$f" 2>/dev/null | grep -v 'seed\|Seed\|crypto\|Crypto')

  # 🔴 BLOCK: secret/API key hardcode trong client code
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    printf '🔴 %s:%s: HARDCODED-SECRET  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
    CRITICAL=$((CRITICAL+1)); H_SECRET=1
  done < <(grep -niE '(api[_-]?key|api[_-]?secret|client[_-]?secret|private[_-]?key|bearer )["'"'"']?\s*[:=]\s*["'"'"'][A-Za-z0-9+/_.~!@#$%^&*-]{16,}' "$f" 2>/dev/null)

  # 🟡 WARN: frame-dependent movement (deltaTime trần trong ngữ cảnh gameplay)
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    # chỉ flag nếu có movement/position/damage context
    case "$line" in
      *position*|*Position*|*velocity*|*Velocity*|*move*|*Move*|*damage*|*Damage*|*health*|*Health*|*speed*|*Speed*)
        printf '🟡 %s:%s: DELTA-TIME?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
        WARN=$((WARN+1)); H_DELTA=1;;
    esac
  done < <(grep -nE '(deltaTime|delta|Time\.deltaTime|_process|_physics_process|FixedUpdate|Update\()' "$f" 2>/dev/null | grep -nE 'deltaTime|delta' | head -40)

  # 🟡 WARN: allocation trong update loop — chỉ flag khi dòng nằm trong
  # hàm dạng Update/_Process/_PhysicsProcess/LateUpdate/Tick/Simulate...
  # (GetComponent/new trong Awake/Start/_Ready/init là bình thường — không flag)
  while IFS= read -r hit; do
    local ln; ln=$(printf '%s' "$hit" | cut -d: -f1)
    printf '🟡 %s:%s: POSSIBLE-ALLOC-IN-LOOP  %s\n' "$f" "$ln" "$(printf '%s' "$hit" | cut -d: -f2- | cut -c1-120)"
    WARN=$((WARN+1)); H_ALLOC=1
  done < <(loop_hits "$f" 'GetComponent|FindObjectOfType|FindObjectsOfType|GameObject\.Find|Camera\.main|Resources\.Load|GetNode|get_node|\.Where[(]|\.Select[(]|\.ToList[(]|\.ToArray[(]|new List|new Dictionary|new Array|new [[]]')

  # 🟡 WARN: spawn/instantiate trong update loop — nên object pooling (G06)
  while IFS= read -r hit; do
    local ln; ln=$(printf '%s' "$hit" | cut -d: -f1)
    printf '🟡 %s:%s: SPAWN-IN-LOOP?  %s\n' "$f" "$ln" "$(printf '%s' "$hit" | cut -d: -f2- | cut -c1-120)"
    WARN=$((WARN+1)); H_SPAWN=1
  done < <(loop_hits "$f" 'Instantiate|Object\.Instantiate|[Ss]pawn')

  # 🟡 WARN: client tự tuyên bố kết quả trận trong code networking (G11)
  # — match_over/winner do client gửi = cheat surface; server phải phán
  if printf '%s' "$f" | grep -iqE 'net|online|pvp|multi|socket|ws|lobby|battle|sync' || \
     grep -qiE 'WebSocket|socket|EventBus|sendEvent|emit\(' "$f" 2>/dev/null; then
    while IFS= read -r line; do
      local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
      printf '🟡 %s:%s: CLIENT-AUTH-RESULT?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
      WARN=$((WARN+1)); H_CLIENT=1
    done < <(grep -nE 'type:[[:space:]]*["'"'"'](match_?over|game_?over|battle_?end|match_?result|battle_?result)|send\([^)]*(winner|result|score|loser)|declareWinner|reportScore' "$f" 2>/dev/null | head -10)
  fi

  # 🟡 WARN: debug code sót lại — bỏ qua file test/seed/CLI script
  # (log/console.log là mục đích của chúng, không phải leftover)
  local is_dev_file=0
  basename "$f" | grep -iqE 'test|spec|seed|fixture|sample|demo|mock' && is_dev_file=1
  printf '%s' "$f" | grep -qE '(^|[./_-])tests?([._/-]|$)|(^|[./_-])specs?([._/-]|$)|/(scripts?|tools?)/' && is_dev_file=1
  grep -qE 'process\.argv|commander|yargs|Usage:' "$f" 2>/dev/null && is_dev_file=1
  if [ $is_dev_file -eq 0 ]; then
    while IFS= read -r line; do
      local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
      printf '🟡 %s:%s: DEBUG-LEFTOVER  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
      WARN=$((WARN+1)); H_DEBUG=1
    done < <(grep -nE 'Debug\.Log\(|Debug\.LogFormat\(|console\.(log|debug)\(|(^|[^.A-Za-z0-9_])print[[:space:]]*\(|print_stack\(|GD\.print\(' "$f" 2>/dev/null | grep -vE '^[0-9]+:[[:space:]]*(//|\*|#|<!--)' | grep -v 'DEBUG\|#if\|//.*remove\|assert' | head -20)
  fi

  # 🟡 WARN: boolean state flags chồng chéo (G08 heuristic)
  local boolcount
  boolcount=$(grep -cE '^\s*(public|private|protected|var|let|const)?\s*(bool|Boolean)\s+(is|has|can|should)[A-Z]' "$f" 2>/dev/null)
  if [ "${boolcount:-0}" -ge 5 ]; then
    printf '🟡 %s: %s boolean state flags — cân nhắc state machine (G08)\n' "$f" "$boolcount"
    WARN=$((WARN+1)); H_STATE=1
  fi

  # 🟡 WARN: hardcode platform-specific input
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    printf '🟡 %s:%s: RAW-INPUT?  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
    WARN=$((WARN+1)); H_INPUT=1
  done < <(grep -nE 'Input\.GetKey|Input\.GetAxis|isKeyDown|isKeyPressed|Input\.is_action|get_joy|get_mouse|Event\.key|keyCode|KeyCode\.' "$f" 2>/dev/null | head -15)

  # ℹ️ INFO: TODO/FIXME/HACK
  while IFS= read -r line; do
    local ln; ln=$(printf '%s' "$line" | cut -d: -f1)
    printf 'ℹ️  %s:%s: TODO  %s\n' "$f" "$ln" "$(printf '%s' "$line" | cut -c1-120)"
    INFO=$((INFO+1))
  done < <(grep -nE 'TODO|FIXME|HACK|XXX' "$f" 2>/dev/null | head -10)
}

process() {
  local p="$1"
  if [ -d "$p" ]; then
    while IFS= read -r f; do
      is_skipped "$f" || scan_file "$f"
    done < <(find "$p" \( -type d \( "${PRUNE_ARGS[@]}" \) -prune \) -o -type f \( -name "*.cs" -o -name "*.gd" -o -name "*.js" -o -name "*.ts" -o -name "*.tsx" -o -name "*.jsx" -o -name "*.rs" -o -name "*.cpp" -o -name "*.cc" -o -name "*.h" -o -name "*.hpp" -o -name "*.java" -o -name "*.kt" -o -name "*.swift" -o -name "*.lua" -o -name "*.gdshader" \) -print 2>/dev/null)
  else
    scan_file "$p"
  fi
}

export -f scan_file is_skipped 2>/dev/null
process "$TARGET"

echo ""
echo "=== game-lint summary ==="
echo "🔴 BLOCK: $CRITICAL   🟡 WARN: $WARN   ℹ️  INFO: $INFO"

# === Gợi ý sửa: map từng loại finding → rule + cách sửa ngắn ===
[ $((H_RNG+H_SECRET+H_ALLOC+H_SPAWN+H_CLIENT+H_INPUT+H_DELTA+H_STATE+H_DEBUG)) -gt 0 ] && {
  echo ""
  echo "=== Gợi ý sửa ==="
  [ $H_RNG = 1 ]    && echo "  UNSEEDED-RNG   → seeded RNG (PCG/xoshiro/RandomState) + seed trong save/replay (G03)"
  [ $H_SECRET = 1 ] && echo "  HARDCODED-SECRET → env/remote-config/secret manager; rotate key đã leak (G05)"
  [ $H_ALLOC = 1 ]  && echo "  ALLOC-IN-LOOP  → cache ref, pre-allocate, pool; tránh GetComponent/Where/new trong Update (G06)"
  [ $H_SPAWN = 1 ]  && echo "  SPAWN-IN-LOOP? → object pooling: lấy/thu hồi thay vì Instantiate mỗi lần (G06)"
  [ $H_CLIENT = 1 ] && echo "  CLIENT-AUTH-RESULT? → server quyết định winner/score; client chỉ predict (G11)"
  [ $H_INPUT = 1 ]  && echo "  RAW-INPUT?    → input abstraction/action map để hỗ trợ touch/gamepad/rebind (G07)"
  [ $H_DELTA = 1 ]  && echo "  DELTA-TIME?   → fixed timestep accumulator hoặc clamp dt; sim không phụ thuộc fps (G01)"
  [ $H_STATE = 1 ]  && echo "  bool-flags    → state machine/enum thay vì isX && isY chồng chéo (G08)"
  [ $H_DEBUG = 1 ]  && echo "  DEBUG-LEFTOVER → gỡ log/print sót; dùng logger có level + compile strip (G09)"
}

[ $CRITICAL -gt 0 ] && echo "→ Fix 🔴 trước: RNG seed (G03), secret (G05)"
[ $WARN -gt 0 ] && echo "→ Xem 🟡: perf alloc (G06), input abstraction (G07), state machine (G08)"

if [ $CRITICAL -gt 0 ] && [ $NO_FAIL -eq 0 ]; then exit 1; fi
exit 0
