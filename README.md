# PAN-GAMING

> Bộ rule/checklist game development cho AI coding agent (PAN, Claude Code,
> Codex) — giúp LLM **tự biết phải làm gì** khi code
> game trên mọi engine và platform: Unity, Godot, Unreal, web, mobile
> iOS/Android, desktop, iPad/tablet, laptop, watch, visionOS... Chọn đúng
> kiến trúc, đúng convention, đúng hiệu năng cho từng loại.

## Triết lý

Không hỏi "làm sao game hay hơn?" — hỏi **"engine + platform này game chạy thế
nào?"**. Một game Godot mobile và một game Unity desktop có game loop, save
system, input, hiệu năng budget hoàn toàn khác nhau. pan-gaming buộc agent
detect engine/platform → chọn đúng pattern → enforce bằng rules + script.

## Cấu trúc

```
├── PLAN.md              ← kế hoạch tổng thể + bản đồ engine/platform
├── AGENTS.md            ← "hiến pháp" — 12 nguyên tắc bất biến cho mọi agent
├── SKILL.md             ← skill definition (frontmatter + quy trình)
├── rules/RULES.md       ← 12 rule game dev (G01–G12)
├── scripts/             ← scanner deterministic (không qua LLM)
│   ├── platform-detect.sh  detect engine + platform + đề xuất stack
│   ├── game-lint.sh        quét lỗi game kinh điển
│   ├── save-audit.sh       quét save/load thiếu version/atomic/validate
│   ├── determinism-check.sh quét non-determinism (replay/netcode)
│   └── repo-scan.sh        tổng hợp toàn bộ
├── references/          ← checklist theo chủ đề
│   ├── platform-matrix.md   engine × platform → architecture/style
│   ├── game-loop.md         fixed timestep, update/render, pause
│   ├── architecture.md      ECS, state machine, data-driven
│   ├── save-storage.md      versioning, atomic write, migration
│   ├── game-security.md     client trust boundary, RNG, anti-tamper
│   ├── performance.md       frame budget, pooling, allocation
│   ├── input.md             input abstraction, rebinding
│   ├── networking.md        server authoritative, prediction
│   ├── ui-game.md           HUD/menu in-game theo platform
│   ├── devices.md           watch/TV/VR/handheld/tablet/laptop yếu
│   ├── profiling.md         frame-time profiler checklist per engine
│   ├── determinism.md       replay/lockstep/desync guide
│   ├── anti-patterns.md     catalog AP-01→AP-17 code game xấu
│   └── audio.md             mixing, music/SFX, spatial audio
├── agents/               ← gameplay-reviewer.md (subagent spec review)
├── adapters/            ← hook enforce cho từng AI tool
│   ├── claude-code/        PreToolUse hook chặn file code có 🔴
│   ├── codex/              ghi chú adapter Codex CLI
│   └── pan/                tích hợp pan-work (skill pack + BE boundary)
├── examples/            ← mẫu báo cáo review game code
├── tests/fixtures/      ← test data (code xấu, project giả các engine)
├── install.sh           ← bootstrap cài không cần clone (curl|bash)
├── pan-gaming.sh        ← dispatcher: detect/lint/save/scan/det/hook/test
├── tools/
│   ├── sync.sh          ← sinh bản copy cho PAN/Claude Code/Codex + .pan-gaming/
│   ├── install.sh       ← cài vào project đích (--minimal, --hook)
│   ├── release.sh       ← auto bump VERSION + commit + tag + push
    ├── hook-game-check.sh ← PreToolUse hook check file đang sửa
    └── git-hooks/       ← pre-commit hook mẫu (game-lint + save-audit)
```

## Cài đặt nhanh

```bash
# Cài đầy đủ vào project đích (sync cho PAN/Claude Code/Codex)
bash tools/install.sh /path/to/your/game-project

# Entry point duy nhất — dispatcher tới mọi scanner
./pan-gaming.sh detect .     # engine + platform là gì?
./pan-gaming.sh lint src/    # quét lỗi game kinh điển
./pan-gaming.sh save src/    # quét save/load integrity
./pan-gaming.sh scan .       # tổng hợp
./pan-gaming.sh test         # chạy test suite

# Hoặc tối giản: chỉ AGENTS.md + .pan-gaming/ skill pack
bash tools/install.sh /path/to/your/game-project --minimal

# Kèm git pre-commit hook (chặn 🔴 trước commit)
bash tools/install.sh /path/to/your/game-project --hook

# Sync lại sau khi sửa AGENTS.md/rules/
bash tools/sync.sh /path/to/your/game-project

# Release version mới — auto bump VERSION + commit + tag + push GitHub
bash tools/release.sh          # patch: 0.2.0 → 0.2.1
bash tools/release.sh minor    # → 0.3.0
bash tools/release.sh --dry-run  # xem trước, không làm gì
```

## Dùng thử

```bash
bash scripts/platform-detect.sh .        # project này là engine/platform gì?
bash scripts/game-lint.sh src/           # quét lỗi game kinh điển
bash scripts/save-audit.sh src/          # quét vấn đề save/load
bash scripts/repo-scan.sh .              # quét tổng hợp
```

### Cho AI agent: chỉ cần 1 prompt

Cài từ GitHub rồi sync vào project — agent tự làm hết. Clone repo rồi chạy installer:

```
git clone https://github.com/locht/pan-gaming.git /tmp/pan-gaming
bash /tmp/pan-gaming/tools/install.sh <đường-dẫn-project-này>
Sau đó đọc .pan-gaming/AGENTS.md và tuân thủ nó trong suốt session.
```

Chạy lại lệnh install bất cứ lúc nào để cập nhật bản mới nhất — hoặc từ
project đã cài: `bash .pan-gaming/update.sh` (re-sync từ repo nguồn).

> ⚠️ Có `install.sh` one-liner (`curl | bash`) cho ai muốn nhanh — chỉ dùng
> với repo bạn tin, vì script chạy với quyền user:
> `curl -fsSL https://raw.githubusercontent.com/locht/pan-gaming/master/install.sh | bash -s <project>`

Agent sẽ tự: cài → project có `.pan-gaming/`
(AGENTS.md + SKILL.md + RULES + scripts/ + references/) + `CLAUDE.md`
+ `plugins/pan-gaming/` + `AGENTS.md` (nếu chưa có, cho Codex).
Mọi scanner chạy deterministic — agent chỉ cần gọi:

```bash
bash .pan-gaming/scripts/repo-scan.sh .        # quét tổng hợp định kỳ
bash .pan-gaming/scripts/game-lint.sh src/     # trước khi commit gameplay
bash .pan-gaming/scripts/save-audit.sh src/    # khi đụng save/load
bash .pan-gaming/scripts/platform-detect.sh .  # khi chưa rõ engine/platform
```

Sau khi cài, agent **không cần đọc cả repo pan-gaming** — chỉ cần
`.pan-gaming/AGENTS.md` (12 nguyên tắc) + `.pan-gaming/rules/RULES.md`
(G01–G12) + reference tương ứng engine/platform đang làm.

## Phòng thủ nhiều lớp

```
Detection (platform-detect)  →  Rules (G01–G12 trong AGENTS.md)  →  Hậu quả
   script đoán engine/platform      agent tuân thủ pattern đúng           user confirm cuối
```

Detection không bao giờ hoàn hảo — rules mới là lớp quyết định.

## Quan hệ với pan-security / pan-uiux

- **pan-gaming**: gameplay, engine, game loop, save, performance game,
  input, networking game, anti-cheat.
- **pan-security**: secret, injection, dependency, crypto — vẫn bắt buộc
  (đặc biệt client-side key leak, telemetry endpoint).
- **pan-uiux**: menu/store/settings phức tạp ngoài game — vẫn áp dụng.

## Trạng thái

- ✅ v0.1.0: khung đầy đủ — AGENTS.md/SKILL.md, 5 script +
  `pan-gaming.sh` dispatcher, 15 references, agents/gameplay-reviewer,
  adapters (Claude Code hook/Codex/PAN), sync/install + git hook,
  LICENSE MIT, tests 25 assertions
- 📋 Phase 2: `gameplay-reviewer` agent chuyên review, frame-time profiler
  hook, asset-budget checker
- 📋 Phase 3: hooks enforce (PreToolUse chặn alloc trong Update, chặn
  Math.random trong gameplay code), CI scan định kỳ
- 📋 Phase 4: playtest automation, deterministic replay checker

## 6. About PAN AI

PAN AI Skills is developed by the **PAN AI** team — people passionate about
building practical AI products for the community.

If you find the product useful, please support it and recommend it to friends.
Your interest is the motivation for the team to keep improving and releasing
more quality products like this.

🌐 **PAN AI homepage:** https://pan.ai.vn

*© 2026 PAN AI — pan.ai.vn*
