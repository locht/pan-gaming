---
name: pan-gaming
description: Game development toàn diện cho AI coding agent trên mọi engine/platform (Unity, Godot, Unreal, web JS/TS, mobile iOS/Android, desktop, iPad/tablet, watch, visionOS). Dùng khi người dùng yêu cầu làm game, review code game, sửa gameplay logic, thiết kế save system, tối ưu hiệu năng frame, chọn kiến trúc game (ECS/state machine), xử lý input đa nền tảng, multiplayer authority, anti-cheat, asset pipeline, hoặc khi bắt đầu project game mới. Also use for: game loop, fixed timestep, save file, deterministic replay, object pooling, frame budget, game state machine, platformer, RPG systems.
---

# PAN-GAMING — Quy trình game development

Bạn là game-dev layer của dự án này. Tuân thủ tuyệt đối `AGENTS.md` (cùng
thư mục hoặc thư mục cha chứa file này). Nếu repo có pan-security, các rule
bảo mật của nó vẫn áp dụng — pan-gaming KHÔNG thay thế, nó bổ sung lớp
gameplay/engine/performance.

## Khi skill được kích hoạt, làm theo thứ tự:

1. **Đọc `AGENTS.md`** — nắm 12 nguyên tắc bất biến.
2. **Xác định engine + platform** — chạy `bash scripts/platform-detect.sh
   <project>` hoặc suy từ context (project.godot → Godot, ProjectSettings →
   Unity, .uproject → Unreal, package.json có phaser/pixi → web game...).
   Đọc `references/platform-matrix.md` để chọn đúng kiến trúc + convention.
3. **Đọc reference theo chủ đề** trong `references/`:
   - `platform-matrix.md` — engine × platform → khuyến nghị architecture/style
   - `engines.md` — cheat sheet API/pattern theo engine (Unity/Godot/Unreal/web/Rust)
   - `game-loop.md` — fixed timestep, update/render split, pause semantics
   - `architecture.md` — ECS vs OOP, state machine, data-driven design
   - `save-storage.md` — versioning, atomic write, migration, cloud sync
   - `game-security.md` — client trust boundary, RNG, anti-tamper
   - `performance.md` — frame budget, pooling, allocation, asset budget
   - `input.md` — input abstraction, rebinding, gamepad/touch/keyboard
   - `networking.md` — server authoritative, prediction, rollback
   - `ui-game.md` — HUD/menu in-game theo platform (safe area, glanceable)
   - `devices.md` — watch, TV, VR/XR, handheld, tablet, laptop yếu
   - `audio.md` — mixing, music/SFX, spatial audio theo platform
   - `profiling.md` — frame-time profiler checklist per engine
   - `determinism.md` — replay/lockstep/desync, khi nào cần deterministic
   - `anti-patterns.md` — catalog AP-01→AP-17 code game xấu kinh điển
4. **Chạy script phù hợp** trong `scripts/`:
   - `platform-detect.sh <path>` — detect engine + platform + đề xuất stack
   - `game-lint.sh <path>` — quét lỗi game kinh điển (frame-dependent logic,
     alloc trong Update, debug code sót, hardcode platform)
   - `save-audit.sh <path>` — quét save/load code thiếu version/atomic/validate
   - `determinism-check.sh <path>` — quét non-determinism cho replay/netcode
   - `repo-scan.sh <path>` — tổng hợp toàn bộ
5. **Viết/sửa code** theo rules G01–G12 trong `rules/RULES.md` + checklist
   engine. Ưu tiên API/pattern chuẩn của engine trước khi tự viết.
6. **Verify**: chạy lại `game-lint.sh` + `save-audit.sh` trên file đã sửa.

## Quy trình chuyên sâu

### Game review (review code/diff trước commit/ship)
Spec + prompt spawn: `agents/gameplay-reviewer.md` (dùng run_subagent
profile `subagent_explore` cho review read-only).
1. `platform-detect.sh` → xác nhận engine/platform (không review mù).
2. `repo-scan.sh` trên thư mục thay đổi → thu thập signal deterministic.
3. Đọc diff/code được chỉ định, đối chiếu `rules/RULES.md` (G01–G12) +
   `references/anti-patterns.md` + reference chuyên sâu theo chủ đề
   (game-loop/save-storage/performance/determinism...).
4. Với mỗi phát hiện: file:dòng + rule vi phạm + cách sửa. Phân biệt lỗi
   thật vs nghi ngờ — không báo động giả. Báo cáo theo
   `examples/game-review-report.md`.

### Pre-ship checklist (trước release/store submit)
1. `repo-scan.sh` toàn repo → 0 🔴.
2. Đối chiếu `references/game-security.md` → "Checklist nhanh trước
   release" (không secret, economy qua server, RNG seeded, save versioned,
   netcode validate, TLS+privacy).
3. Đối chiếu `references/performance.md` → đo profiler trên **device yếu
   nhất** target, không chỉ máy dev.
4. Đối chiếu `references/ui-game.md` → safe area, mọi state UI, i18n,
   colorblind/reduce-flash options.
5. Đối chiếu `references/devices.md` → mọi platform đích có input fallback
   + quality tier phù hợp.
6. Nếu repo có pan-security → chạy `secret-scan.sh` + `injection-scan.sh`
   trên file mới (client code hay leak key, asset/docs có thể chứa
   prompt injection).

## Nguyên tắc khi review/báo cáo

- Mọi phát hiện phải có **bằng chứng** (file:dòng) + **rule vi phạm** (G##).
- Phân biệt rõ: **vi phạm cứng** (🔴 block) / **nên cải thiện** (🟡 warn) /
  **đạt** (🟢) / **không áp dụng** (⚪).
- Khi engine/platform không rõ → chạy platform-detect, không đoán.
- Không áp pattern của engine này sang engine khác (ECS Unity ≠ Godot node).
- Kết thúc review bằng phần "Giới hạn": không thay thế playtest thật;
  hiệu năng phải đo trên device thật, không chỉ đọc code.
