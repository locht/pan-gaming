# PAN BE Integration Spec — pan-gaming enforcement ở Wharf

> Spec cho đội BE Wharf: cách tích hợp pan-gaming scanners vào tool-execution
> boundary khi agent làm việc trong **repo game**. Cùng mô hình với
> `pan-security/adapters/pan/BE-INTEGRATION.md` — file này là contract đề xuất.

## Nguyên tắc

- Scanner **deterministic** (bash/TS port), chạy ở BE/main process — KHÔNG qua LLM.
- LLM chỉ nhận **verdict + evidence** (severity, file:line, rule id) — không
  nhận raw pattern matching. Admit/deny vẫn ở host policy.
- pan-gaming cung cấp *signals*; host runtime giữ authority.
- Khác pan-security: checks ở đây là **game-domain** (RNG, save integrity,
  frame-loop alloc, client-authoritative result) — chỉ nên chạy khi project
  được detect là game (xem `platform-detect.sh` logic port sang TS: check
  `ProjectSettings/ProjectVersion.txt`, `project.godot`, `*.uproject`,
  `package.json` có Phaser/Pixi/Three, `Cargo.toml` có bevy...).

## Điểm chặn đề xuất

### 1. File-write guard — game-lint trên content sắp ghi (ưu tiên cao nhất)

**Vị trí:** trước khi tool `write`/`edit` commit content vào file code game
(`.cs .gd .js .ts .tsx .rs .cpp .h .java .kt .swift .lua`).

**Contract:**
```json
POST /internal/gaming/check-write
Request:  { "path": "Assets/Scripts/Combat.cs",
            "content": "...", "cwd": "/game-project" }
Response: { "verdict": "block|warn|ok",
            "findings": [{ "rule": "UNSEEDED-RNG", "severity": "block",
                           "evidence": "Assets/Scripts/Combat.cs:42" }] }
```

**Implement:** port phần scan của `game-lint.sh` sang TS — phần lớn là regex
trên content + path-heuristic (gp/ps classification). Block khi 🔴:
`UNSEEDED-RNG` (path gameplay), `HARDCODED-SECRET`. Warn khi 🟡:
`POSSIBLE-ALLOC-IN-LOOP`, `CLIENT-AUTH-RESULT?`, `RAW-INPUT?`,
`DEBUG-LEFTOVER`, `SPAWN-IN-LOOP?`.

Lưu ý: logic `is_dev_file` (skip test/seed/CLI) và negative-override
(UI/audio/render path → RNG chỉ 🟡) **phải port nguyên** — chúng là kết quả
của false-positive tuning trên project thật.

### 2. Save-write guard — save-audit trước khi đụng persistence

**Vị trí:** trước khi agent sửa file match save-cluster
(`Save*|*Storage*|*Persistence*`...) hoặc khi diff chạm `File.Write*`,
`PlayerPrefs`, `localStorage`, `persistentDataPath`, `user://`.

**Contract:** chạy save-audit logic trên **cả cluster file** (không chỉ file
đang sửa — version/migrate thường nằm file anh em, xem `cluster_key` trong
`save-audit.sh`). Block khi cluster score ≤1 và không phải weak-only
(localStorage/cookie-only → cap 🟡).

### 3. Periodic audit — repo-scan định kỳ

Scheduled job chạy `repo-scan` trên repo game → surface findings vào UI.
Repo-scan đã gồm platform-detect + game-lint + save-audit + determinism-check
(+ pan-security bonus nếu `.pan-security/` tồn tại).

### 4. Approval UX — badge trên approval_request

Thêm `game_findings[]` (optional) vào `agent.approval_request` — UI hiển thị
🔴/🟡 cạnh Approve, user thấy "file này có Math.random trong BattleSim"
trước khi duyệt.

## Mapping script → BE

| Check | Nguồn logic | Port |
|-------|-------------|------|
| UNSEEDED-RNG + path classify | `game-lint.sh` scan_file | TS regex + path regex — Dễ |
| alloc-in-update (awk fname tracking) | `game-lint.sh` `loop_hits` | TS: track enclosing function name — Trung |
| CLIENT-AUTH-RESULT | `game-lint.sh` net-gate block | TS regex — Dễ |
| save cluster scoring | `save-audit.sh` collect+cluster_key+report | TS: per-file signals + cluster OR — Trung |
| determinism wall-clock/RNG | `determinism-check.sh` | TS regex + ps path classify — Dễ |
| platform-detect | `platform-detect.sh` | TS: check marker files — Dễ |

Alternative nhanh (giống pan-security): BE spawn bash script trực tiếp —
`.pan-gaming/scripts/*.sh` zero-dep, ~50-200ms/file. Chấp nhận được cho
admission check volume thấp; port TS là hướng sạch lâu dài.

## Những gì KHÔNG nên làm

- ❌ Cho LLM tự phán "đoạn code này có phải gameplay không" thay path/content
  classifier — classifier đã tune trên false-positive thật, giữ deterministic.
- ❌ Bỏ qua `is_dev_file`/negative-override khi port — sẽ tái tạo noise
  (test file, seed script, UI cosmetic RNG bị 🔴 oan).
- ❌ Block mọi 🟡 — warn-only findings (cosmetic RNG, localStorage save) cần
  con người/LLM review, không phải hard deny.
- ❌ Chạy game checks lên project không phải game — gate bằng platform-detect
  trước (project không có marker game → skip, tránh noise như pan-language
  non-war phần).
