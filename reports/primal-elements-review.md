# pan-gaming Review — PrimalElements (Unity 6.3, URP, WebGL/CrazyGames)

> Report mẫu theo `examples/game-review-report.md`. Session role-play: agent
> chạy workflow pan-gaming end-to-end (detect → scan → đọc code → đối chiếu
> RULES → kết luận) trên project thật.

## 1. Detect

`platform-detect.sh` → **UNITY** (ProjectVersion.txt, Packages/manifest.json,
URP, TextMeshPro, CrazyGames SDK adapter). Platform: WebGL + mobile-ish
(CrazyGames). References áp dụng: `engines.md` (Unity), `performance.md`,
`save-storage.md`, `game-security.md`.

## 2. Kết quả scanner (sau khi fix false-positive)

| Scanner | Kết quả |
|---|---|
| game-lint | 1 🟡 `FloatingTextManager.cs:64` UNSEEDED-RNG? (cosmetic jitter) |
| save-audit | Save cluster 🟢 5/6 — version✓ validate✓ backup✓ migrate✓; thiếu atomic write (PlayerPrefs platform API — chấp nhận được) |
| determinism-check | không có sim/netcode → không áp dụng |

## 3. Đánh giá từng finding (vai LLM)

### 🟡 FloatingTextManager.cs:64 — UNSEEDED-RNG?
- Code: `Random.Range(-0.18f, 0.18f)` jitter vị trí floating damage text.
- Đối chiếu G03: RNG gameplay-critical cần seed; **cosmetic jitter không cần
  deterministic** — mỗi client thấy text lệch vài pixel không ảnh hưởng
  gameplay, không có replay/netcode.
- **Kết luận: chấp nhận, không sửa.** Ghi nhận là false-positive hợp lệ của
  heuristic path-based — scanner đã hạ 🟡 đúng mức.

### Save cluster — 🟢
- `SaveManager` đã có: `schemaVersion`, `SaveMigration.ParseAndMigrate`,
  `HasSaveShape` validate, backup key `_bak` + restore-on-corrupt,
  `Sanitize`, 64KB cap, platform abstraction (CrazyGames Data Module ↔
  PlayerPrefs fallback).
- Gap duy nhất: không có atomic write theo nghĩa file tmp→rename — nhưng
  persistence qua `PlayerPrefs`/`IPlatformAdapter.SetData` là platform API,
  không phải raw file IO → **không áp dụng G04 atomic-write**. Đúng thiết kế.

## 4. False-positive scanner tìm được trong session này (đã fix)

1. `save-audit` flag `GameManager.cs` (orchestrator chỉ gọi `SaveManager`,
   không tự IO) — nguyên nhân: pattern `saveData` trong io_strong trùng tên
   type `SaveData`. → bỏ `saveData|save_game|...` khỏi io_strong.
2. `save-audit` flag `Assets/Tests/EditMode/PrimalElementsTests.cs` — test
   file cố tình ghi PlayerPrefs key tạm. → skip test files (basename
   `*Tests.cs`, `*.test.*`, `/Assets/Tests/`, `__tests__/`).
3. `game-lint` POSSIBLE-ALLOC-IN-LOOP **chưa bao giờ chạy đúng** trên macOS:
   awk BWK không hỗ trợ `\1` trong `sub()` replacement → `fname` luôn literal
   `\1`. → viết lại bằng `match()`+`substr()`; đồng thời sửa `\(` illegal
   trong ERE (dùng `[(]`).
4. `game-lint` UNSEEDED-RNG quá rộng: mọi path chứa "game" → 🔴 kể cả
   `src/games/types.ts` (shuffle câu hỏi quiz — cosmetic). → tách STRONG
   (battle/sim/net/replay/domain → 🔴) vs WEAK (game/match/quest → 🟡).
5. `game-lint` thiếu check SPAWN-IN-LOOP (Instantiate/spawn trong Update →
   pooling G06) + section "Gợi ý sửa" map finding → rule.

## 5. Kết luận

- Project ở trạng thái tốt: save system chuẩn G04, không có sim nên
  determinism N/A, RNG chỉ cosmetic.
- pan-gaming sau cải tiến: **0 🔴, 0 🟡 sai** trên project này — mọi finding
  còn lại đều là review-candidate đúng nghĩa.
- Bài học quy trình: scanner là tầng sàng; quyết định cuối (cosmetic hay
  critical) thuộc LLM đọc context — đúng phân chia thiết kế.
