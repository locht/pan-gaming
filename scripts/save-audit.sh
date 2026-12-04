#!/usr/bin/env bash
# pan-gaming: save-audit.sh — quét save/load code thiếu chuẩn integrity
# Usage: save-audit.sh <file|thư-mục> [--no-fail]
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
CODE_EXT='cs|gd|js|jsx|ts|tsx|rs|cpp|cc|cxx|h|hpp|java|kt|swift|lua'

CRITICAL=0
WARN=0

RESULTS=()  # mỗi phần tử: "file|v|a|val|c|b|m|weakonly"

audit_collect() {
  local f="$1"
  # Bỏ qua file test/spec — test save thường cố tình ghi key tạm, không phải
  # persistence thật của game. CHỈ skip theo tên file / thư mục test rõ ràng —
  # KHÔNG skip path chứa "tests" nói chung (fixture của chính repo này nằm
  # trong tests/fixtures/ và phải được audit bình thường).
  printf '%s' "$f" | grep -qiE '(^|/)__tests__(/|$)|\.(test|spec)\.|_(test|spec)\.|/Assets?/Tests?/' && return
  basename "$f" | grep -qiE 'Tests?\.(cs|gd|ts|js|tsx|jsx|py|cpp|cc|h|hpp|java|kt|swift|lua)$' && return
  # Chỉ audit file có persistence API thật — tránh flag file chỉ chứa
  # chữ "save" trong UI text/comment ("reset_saves", "RequestSave()"...)
  # hoặc file chỉ GỌI SaveManager mà không tự IO.
  local io named io_strong io_weak weakonly=0
  # NOTE: không dùng saveData/save_game... — trùng tên type SaveData/SaveGame
  # trong C#/Unity → mọi orchestrator gọi save cũng bị flag oan.
  io_strong=$(grep -icE 'PlayerPrefs|persistentDataPath|indexedDB|ConfigFile|user://|WriteAllText|WriteAllBytes|ReadAllText|ReadAllBytes|File\.Write|File\.Read|\.sav\b|\bLoadGame\b|\bSaveProgress\b|checkpoint|highscore' "$f" 2>/dev/null)
  io_weak=$(grep -icE 'localStorage|sessionStorage|document\.cookie' "$f" 2>/dev/null)
  io=$(( ${io_strong:-0} + ${io_weak:-0} ))
  # chỉ localStorage/cookie (pref, highscore...) → cap ở 🟡, không 🔴
  [ "${io_strong:-0}" -eq 0 ] && [ "${io_weak:-0}" -gt 0 ] && weakonly=1
  named=$(grep -icE 'SaveManager|SaveSystem|SaveData|SaveSlot|SaveGame|SaveMigration|SaveHandler|SaveService|SaveRepository|ISave|SaveLoad' "$f" 2>/dev/null)
  if [ "${io:-0}" -eq 0 ]; then
    if [ "${named:-0}" -gt 0 ]; then
      # file nhắc tới save-class: chỉ audit nếu tự serialize/IO
      # (loại [SerializeField] — attribute inspector của Unity, không phải save)
      grep -iE 'serialize|deserialize|JsonUtility|JsonConvert|Serializable|File\.|FileStream|StreamWriter|StreamReader|MemoryStream|BinaryWriter|BinaryReader|PlayerPrefs' "$f" 2>/dev/null | grep -v 'SerializeField' | grep -q . || return
    else
      # weak signal: serialize dữ liệu + có chữ save → vẫn audit
      { { grep -iE 'serialize|deserialize|JsonUtility|JsonConvert|Serializable' "$f" 2>/dev/null | grep -v 'SerializeField' | grep -q .; } && grep -qiE 'save' "$f" 2>/dev/null; } || return
    fi
  fi
  # Unity convention: Assets/**/Editor/ là editor-only, không ship
  case "$f" in */Editor/*) return;; esac

  local has_version=0 has_atomic=0 has_validate=0 has_checksum=0 has_backup=0 has_migrate=0

  grep -qiE 'saveVersion|schemaVersion|SAVE_VERSION|dataVersion|save_version|version["'"'"']?[[:space:]]*[:=]' "$f" && has_version=1
  grep -qiE '\.tmp|GetTempFileName|File\.Move|File\.Replace|MoveFile|fs\.rename|renameSync|atomic|flush\(\)|FileStream.*Flush' "$f" && has_atomic=1
  grep -qiE 'Validate|Verify|TryParse|IsValid|schema|Sanitize|JsonException|catch.*[Pp]arse|typeof.*!==|isinstance' "$f" && has_validate=1
  grep -qiE 'checksum|hash|crc|md5|sha|signature|hmac' "$f" && has_checksum=1
  grep -qiE 'backup|\.bak|\.old|File\.Copy.*[Ss]ave|[Ss]ave.*backup' "$f" && has_backup=1
  grep -qiE 'migrat|upgrade|version.*[<>!=]=|convert|fromV[0-9]|toV[0-9]' "$f" && has_migrate=1

  RESULTS+=("$f|$has_version|$has_atomic|$has_validate|$has_checksum|$has_backup|$has_migrate|$weakonly")
}

# Cluster key: cùng thư mục + cùng camel-prefix của basename có stem
# save-ish (SaveData+SaveManager+SaveMigration → cụm "Save").
# File không save-ish-stem → key riêng (không merge).
cluster_key() {
  local f="$1" d b stem tok
  d=$(dirname "$f"); b=$(basename "$f"); stem="${b%.*}"
  printf '%s' "$stem" | grep -iqE 'save|persist|storage|profile|progress|checkpoint|sav|data|state|record' || { printf 'solo|%s' "$f"; return; }
  tok=$(printf '%s' "$stem" | grep -oE '^[A-Z][a-z]+|^[a-z]+|^[A-Z]+$' | head -1)
  [ -z "$tok" ] && tok="$stem"
  printf '%s|%s' "$d" "$tok"
}

report() {
  local line f v a val c b m w key f2 v2 a2 val2 c2 b2 m2 w2
  local cv ca cval cc cb cm own extra
  for line in "${RESULTS[@]}"; do
    IFS='|' read -r f v a val c b m w <<< "$line"
    key=$(cluster_key "$f")
    # OR tín hiệu trên toàn cluster — save system thường trải nhiều file
    # (SaveData giữ schemaVersion, SaveManager giữ IO, SaveMigration giữ migrate)
    cv=0; ca=0; cval=0; cc=0; cb=0; cm=0
    for line in "${RESULTS[@]}"; do
      IFS='|' read -r f2 v2 a2 val2 c2 b2 m2 w2 <<< "$line"
      [ "$(cluster_key "$f2")" = "$key" ] || continue
      cv=$((cv | v2)); ca=$((ca | a2)); cval=$((cval | val2))
      cc=$((cc | c2));  cb=$((cb | b2));  cm=$((cm | m2))
    done
    own=$((v + a + val + c + b + m))
    local score=$((cv + ca + cval + cc + cb + cm))
    extra=""
    [ $score -gt $own ] && extra=" (+tín hiệu gộp từ file cùng cụm save)"

    if [ $score -le 1 ] && [ $w -eq 0 ]; then
      printf '🔴 %s: SAVE-INTEGRITY yếu (score=%s/6, cluster)%s\n' "$f" "$score" "$extra"
      CRITICAL=$((CRITICAL+1))
      [ $cv -eq 0 ] && echo "     → thiếu VERSION field + migration path (G04)"
      [ $ca -eq 0 ] && echo "     → ghi file trực tiếp, không atomic write (tmp→rename)"
      [ $cval -eq 0 ] && echo "     → không validate schema khi load"
      [ $cb -eq 0 ] && echo "     → không backup trước ghi đè"
      [ $cc -eq 0 ] && echo "     → không checksum/signature (game có economy?)"
      [ $cm -eq 0 ] && echo "     → không migration path cho version cũ"
    elif [ $score -le 4 ]; then
      printf '🟡 %s: SAVE-INTEGRITY trung bình (score=%s/6, cluster)%s\n' "$f" "$score" "$extra"
      WARN=$((WARN+1))
      [ $cv -eq 0 ] && echo "     → thiếu version/migration"
      [ $ca -eq 0 ] && echo "     → thiếu atomic write"
      [ $cval -eq 0 ] && echo "     → thiếu validate khi load"
      [ $cb -eq 0 ] && echo "     → thiếu backup"
    else
      printf '🟢 %s: SAVE-INTEGRITY khá (score=%s/6, cluster)%s\n' "$f" "$score" "$extra"
    fi
  done
}

process() {
  local p="$1"
  if [ -d "$p" ]; then
    while IFS= read -r f; do
      echo "$f" | grep -qE "($SKIP_DIRS)" || audit_collect "$f"
    done < <(find "$p" \( -type d \( "${PRUNE_ARGS[@]}" \) -prune \) -o -type f \( -name "*.cs" -o -name "*.gd" -o -name "*.js" -o -name "*.ts" -o -name "*.tsx" -o -name "*.jsx" -o -name "*.rs" -o -name "*.cpp" -o -name "*.h" -o -name "*.hpp" -o -name "*.java" -o -name "*.kt" -o -name "*.swift" -o -name "*.lua" \) -print 2>/dev/null)
  else
    audit_collect "$p"
  fi
}

process "$TARGET"
[ "${#RESULTS[@]}" -eq 0 ] && { echo "(không có file save/persistence nào được audit)"; exit 0; }
report

echo ""
echo "=== save-audit summary ==="
echo "🔴 BLOCK: $CRITICAL   🟡 WARN: $WARN"
echo "Chuẩn: version + atomic write + validate + backup + migrate + checksum"
echo "Ref: references/save-storage.md"

if [ $CRITICAL -gt 0 ] && [ $NO_FAIL -eq 0 ]; then exit 1; fi
exit 0
