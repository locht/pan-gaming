# Adapters — tích hợp & hook enforce cho từng tool

Mô hình file+script là "lời khuyên" cho agent. Để **chặn cứng** code game
vi phạm rule cần hook/policy ở execution boundary của từng tool.

## claude-code/settings-hooks.json
PreToolUse hook chạy `hook-game-check.sh` trước mỗi Edit/Write/MultiEdit
trên file code. Exit code 2 = chặn tool call khi file có 🔴
(UNSEEDED-RNG, HARDCODED-SECRET, SAVE-INTEGRITY yếu). Copy vào
`.claude/settings.json` của project, chỉnh path.

## codex/
Codex đọc `AGENTS.md` native — không cần file riêng. Enforcement cứng nằm ở:
- sandbox flags (`--sandbox`, approval policy) khi chạy codex CLI
- AGENTS.md rules (đã sync) cho phần "lời khuyên"
- review thủ công `game-lint.sh`/`save-audit.sh` trước commit

## pan/ (pan-work)
PAN là agent desktop tự xây — integration sâu hơn file-sync:
- **Skills**: nạp `.pan-gaming/` như skill pack (self-contained:
  AGENTS.md + SKILL.md + scripts/ + references/).
- **Rules**: AGENTS.md project context (agent đọc khi làm việc trong repo).
- **Enforcement thật**: hard guardrail nằm ở BE tool-execution boundary —
  `hook-game-check.sh` logic (hoặc port sang TS/Python) chạy deterministic
  trước khi admit file-write vào file code game.

## Lưu ý
Hook/policy coverage khác nhau giữa các tool — kiểm tra docs từng tool
trước khi dựa vào hook làm lớp chặn chính. File-only plugin không cưỡng chế
được hành động; guardrail trong AGENTS.md là lớp "lời khuyên", hook/policy
mới là lớp chặn.
