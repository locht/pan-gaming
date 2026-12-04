# PAN-GAMING — Kế hoạch tổng thể

> **Mục tiêu:** Xây dựng bộ rule/skill game development cài vào các công cụ
> AI lập trình (PAN, Claude Code, Codex) để
> **LLM tự biết phải làm gì** khi code game trên mọi engine + platform:
> web, mobile iOS/Android, desktop app, iPad/tablet, laptop, watch,
> visionOS... — tự chọn đúng logic xử lý, lưu trữ, cấu trúc, bảo mật,
> hình ảnh, giao diện theo platform.
>
> **Phương pháp:** giống pan-security/pan-uiux — "hiến pháp" AGENTS.md +
> rules + references + script deterministic. Phần check được bằng pattern
> thì để script làm, không nhờ LLM.

---

## Phần 1 — Tư duy ngược: "kẻ phá game" và "kẻ làm game dở"

### 1.1 Các mặt trận game dev điển hình

| # | Mặt trận | Vấn đề kinh điển | Hậu quả |
|---|---------|------------------|---------|
| 1 | **Sai engine/platform** | Agent viết Unity-style vào Godot, hoặc mobile UI vào desktop | Code không chạy/không idiomatic |
| 2 | **Game loop sai** | Simulation phụ thuộc frame rate, pause không pause, dt không cap | Game "chơi nhanh trên máy mạnh", giật khi tab throttle |
| 3 | **Save corrupt/mất** | Ghi file trực tiếp, không version, không backup, không validate | Mất save = mất lòng tin người chơi |
| 4 | **RNG không kiểm soát** | `Math.random()`/`rand()` trong gameplay | Không replay, không netcode sync, không debug được |
| 5 | **Client trust sai** | Tin client hoàn toàn / hoặc ngược lại validate sai chỗ | Cheat economy, hack damage |
| 6 | **Performance mù** | Alloc trong Update, không pooling, texture quá nặng mobile | Giật, nóng máy, pin tụt, store reject |
| 7 | **Input hardcode** | `Input.GetKey`/touch rải rác | Không rebind, không đổi device, mobile không chơi được |
| 8 | **State spaghetti** | Boolean chồng chéo thay state machine | Bug "vừa nhảy vừa chết", khó debug |
| 9 | **UI thiếu state** | Chỉ có happy path, không loading/error/offline | UX tệ, crash khi mất mạng |
| 10 | **Asset pipeline lộn xộn** | Texture không nén, audio WAV lớn, không atlas | Build phình, RAM tràn, load chậm |
| 11 | **Netcode tự chế sai** | Không authority model rõ, broadcast thừa | Desync, hack, server quá tải |
| 12 | **Audio cẩu thả** | Không bus, không volume setting, ignore silent switch | Store review fail, UX tệ |

### 1.2 Nguyên tắc thiết kế

- Mọi check pattern-based → **script** (grep/find), LLM chỉ diễn giải.
- Rules viết cho **phán đoán ngữ cảnh** — LLM đọc RULES.md khi cần.
- Detect engine/platform **không hoàn hảo** → rules mới là lớp quyết định;
  ambiguous → hỏi user, không đoán.
- pan-gaming **bổ sung** pan-security (secret/injection/dep) và pan-uiux
  (menu/store phức tạp) — không thay thế.

---

## Phần 2 — Kiến trúc repo (mirror pan-security)

```
pan-gaming/
├── AGENTS.md            ← "hiến pháp" 12 nguyên tắc
├── SKILL.md             ← skill definition cho AI agent
├── PLAN.md              ← file này
├── README.md            ← giới thiệu + cài đặt
├── rules/RULES.md       ← G01–G12 chi tiết
├── references/          ← 15 file chuyên sâu
├── scripts/             ← 5 script deterministic (thêm determinism-check)
├── adapters/            ← hook enforce: claude-code PreToolUse,
│                          codex notes, pan-work BE boundary
├── agents/              ← gameplay-reviewer.md (subagent spec)
├── examples/            ← mẫu báo cáo review
├── tests/fixtures/      ← code xấu/đúng để test script
├── tools/
│   ├── sync.sh          ← sinh bản copy + .pan-gaming/ cho mọi AI tool
│   ├── install.sh       ← cài vào project đích (--minimal, --hook)
│   ├── hook-game-check.sh ← PreToolUse hook (chặn 🔴 trên file đang sửa)
│   └── git-hooks/       ← pre-commit hook mẫu
└── .github/workflows/   ← CI tự scan repo
```

## Phần 3 — Lộ trình

- **v0.1.0 (hiện tại):** khung đầy đủ — AGENTS/SKILL/12 rules/15 references
  (platform-matrix, engines, game-loop, architecture, save-storage,
  game-security, performance, input, networking, ui-game, devices, audio,
  profiling, determinism, anti-patterns)/5 scripts + dispatcher/adapters
  (Claude Code hook, Codex, PAN)/agents/gameplay-reviewer spec/
  sync+install+git hook+hook-game-check/tests.
- **Phase 2 ✅:** gameplay-reviewer spec (`agents/`), profiling checklist
  (`references/profiling.md`), engine detect mở rộng (MAUI, Cocos2d-x,
  Defold, GameMaker, LÖVE, pygame — tổng 11 engine).
- **Phase 3 (một phần):** hook-game-check chặn 🔴 trên Edit/Write;
  repo-scan gồm determinism-check + CI schedule hàng tuần; còn: port
  hook-game-check sang TS/Python cho PAN BE admission.
- **Phase 4 (một phần):** `determinism-check.sh` = replay/desync checker
  heuristic; còn: deterministic replay runner thật (sim playback + state
  hash diff), save-migration test harness, playtest automation.

## Phần 4 — Câu hỏi mở

- Console platform (Switch/PS/Xbox) cần NDA SDK — pan-gaming chỉ cover
  phần generic, platform-specific docs phải user cung cấp.
- VR/AR quá rộng — tách `references/xr.md` riêng khi có nhu cầu thật.
- Anti-cheat nâng cao (kernel-level, server ML detection) ngoài phạm vi —
  chỉ cover nguyên tắc + raise-the-bar.
