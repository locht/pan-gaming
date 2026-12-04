#!/usr/bin/env bash
# pan-gaming: tests — verify scripts hoạt động đúng trên fixtures
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FIX="$ROOT/tests/fixtures"
PASS=0; FAIL=0

check() { # check <mô-tả> <expected-substring> <actual-output>
  local desc="$1" expect="$2" actual="$3"
  if printf '%s' "$actual" | grep -q "$expect"; then
    echo "  ✅ $desc"
    PASS=$((PASS+1))
  else
    echo "  ❌ $desc — mong đợi '$expect'"
    FAIL=$((FAIL+1))
  fi
}
check_not() { # check_not <mô-tả> <unexpected-substring> <actual-output>
  local desc="$1" unexpect="$2" actual="$3"
  if printf '%s' "$actual" | grep -q "$unexpect"; then
    echo "  ❌ $desc — KHÔNG mong đợi '$unexpect'"
    FAIL=$((FAIL+1))
  else
    echo "  ✅ $desc"
    PASS=$((PASS+1))
  fi
}

echo "=== pan-gaming tests ==="
echo ""

echo "1. platform-detect trên Godot fixture"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/godot-demo" 2>&1)
check "detect Godot" "GODOT" "$OUT"
check "gợi ý _physics_process" "_physics_process" "$OUT"

echo ""
echo "2. platform-detect trên Unity fixture"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/unity-demo" 2>&1)
check "detect Unity" "UNITY" "$OUT"
check "gợi ý FixedUpdate" "FixedUpdate" "$OUT"

echo ""
echo "3. platform-detect trên web fixture"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/web-demo" 2>&1)
check "detect phaser" "phaser" "$OUT"

echo "3b. platform-detect trên Unreal fixture"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/unreal-demo" 2>&1)
check "detect Unreal" "UNREAL" "$OUT"

echo ""
echo "3c. platform-detect trên Rust/Bevy fixture"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/rust-demo" 2>&1)
check "detect bevy" "bevy" "$OUT"

echo ""
echo "3d. platform-detect engines mở rộng"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/defold-demo" 2>&1)
check "detect Defold" "Defold" "$OUT"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/gamemaker-demo" 2>&1)
check "detect GameMaker" "GameMaker" "$OUT"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/love-demo" 2>&1)
check "detect LÖVE" "LÖVE" "$OUT"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/pygame-demo" 2>&1)
check "detect pygame" "pygame" "$OUT"
OUT=$(bash "$ROOT/scripts/platform-detect.sh" "$FIX/maui-demo" 2>&1)
check "detect MAUI" "MAUI" "$OUT"

echo ""
echo "4. platform-detect trên project lạ → exit 2"
bash "$ROOT/scripts/platform-detect.sh" "$FIX/unknown-demo" >/dev/null 2>&1
RC=$?
if [ $RC -eq 2 ]; then echo "  ✅ exit code 2"; PASS=$((PASS+1)); else echo "  ❌ exit=$RC, mong 2"; FAIL=$((FAIL+1)); fi

echo ""
echo "5. game-lint trên code xấu"
# copy ra temp dir — fixture nằm trong tests/ nên path heuristic
# (bỏ qua file test/) sẽ skip DEBUG-LEFTOVER; mô phỏng project thật
TMPFIX5=$(mktemp -d -t pangame.XXXXXX)
cp -r "$FIX/bad-code" "$TMPFIX5/src" 2>/dev/null || cp "$FIX/bad-code/Game.js" "$TMPFIX5/"
OUT=$(bash "$ROOT/scripts/game-lint.sh" "$TMPFIX5" --no-fail 2>&1)
rm -rf "$TMPFIX5"
check "flag Math.random" "UNSEEDED-RNG" "$OUT"
check "flag hardcode key" "HARDCODED-SECRET" "$OUT"
check "flag debug leftover" "DEBUG-LEFTOVER" "$OUT"

echo ""
echo "6. game-lint trên code sạch"
OUT=$(bash "$ROOT/scripts/game-lint.sh" "$FIX/good-code" --no-fail 2>&1)
if printf '%s' "$OUT" | grep -qE '🔴 [^ ].*:[0-9]+:'; then
  echo "  ❌ code sạch vẫn bị flag 🔴"
  FAIL=$((FAIL+1))
else
  echo "  ✅ code sạch không có 🔴"
  PASS=$((PASS+1))
fi

echo ""
echo "7. save-audit trên save xấu"
OUT=$(bash "$ROOT/scripts/save-audit.sh" "$FIX/bad-save" --no-fail 2>&1)
check "flag save yếu" "SAVE-INTEGRITY" "$OUT"

echo "7b. save-audit trên file không liên quan → không flag"
OUT=$(bash "$ROOT/scripts/save-audit.sh" "$FIX/good-code/Game.ts" --no-fail 2>&1)
check_not "file không save → 0 findings" "SAVE-INTEGRITY" "$OUT"

echo ""
echo "8b. hook-game-check trên file xấu → exit 2"
bash "$ROOT/tools/hook-game-check.sh" "$FIX/bad-code/Game.js" >/dev/null 2>&1
RC=$?
if [ $RC -eq 2 ]; then echo "  ✅ hook block file xấu"; PASS=$((PASS+1)); else echo "  ❌ hook exit=$RC, mong 2"; FAIL=$((FAIL+1)); fi

echo ""
echo "8c. hook-game-check trên file sạch → exit 0"
bash "$ROOT/tools/hook-game-check.sh" "$FIX/good-code/Game.ts" >/dev/null 2>&1
RC=$?
if [ $RC -eq 0 ]; then echo "  ✅ hook pass file sạch"; PASS=$((PASS+1)); else echo "  ❌ hook exit=$RC, mong 0"; FAIL=$((FAIL+1)); fi

echo ""
echo "9. save-audit trên save tốt"
OUT=$(bash "$ROOT/scripts/save-audit.sh" "$FIX/good-save" --no-fail 2>&1)
if printf '%s' "$OUT" | grep -qE '🔴.*(yếu|BLOCK: [1-9])'; then
  echo "  ❌ save tốt vẫn bị flag 🔴"
  FAIL=$((FAIL+1))
else
  echo "  ✅ save tốt không có 🔴"
  PASS=$((PASS+1))
fi

echo ""
echo "10. determinism-check trên sim xấu"
OUT=$(bash "$ROOT/scripts/determinism-check.sh" "$FIX/bad-sim" --no-fail 2>&1)
check "flag wall-clock" "WALL-CLOCK-IN-SIM" "$OUT"
check "flag unseeded RNG" "UNSEEDED-RNG-IN-SIM" "$OUT"

echo ""
echo "11. determinism-check trên sim sạch"
OUT=$(bash "$ROOT/scripts/determinism-check.sh" "$FIX/good-sim" --no-fail 2>&1)
check_not "sim sạch không có 🔴 file-level" "🔴 [^ ].*:[0-9]+:" "$OUT"

echo ""
echo "=== Kết quả: $PASS pass, $FAIL fail ==="
[ $FAIL -eq 0 ]
