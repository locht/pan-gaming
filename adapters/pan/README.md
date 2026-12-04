# PAN adapter (pan-work)

> Spec tích hợp BE (tool-execution boundary): xem `BE-INTEGRATION.md` —
> contract file-write guard + save guard + periodic audit + approval badge.

PAN là agent desktop nội bộ — tích hợp pan-gaming theo 3 lớp:

## 1. Skill pack (đã có sẵn qua sync.sh)

`tools/sync.sh` sinh `.pan-gaming/` self-contained:
`AGENTS.md` + `SKILL.md` + `scripts/` + `references/`.

PAN nạp skill qua conversation capabilities (`skills` field sync tới BE).
Khi BE hỗ trợ custom skill pack: đăng ký `.pan-gaming/SKILL.md` làm 1 skill,
scripts đi kèm làm deterministic tools.

## 2. Rules layer

AGENTS.md của project được agent đọc khi làm việc trong repo — guardrail
"lời khuyên" (12 nguyên tắc bất biến) áp dụng ngay khi cài.

## 3. Enforcement layer (mục tiêu Phase 3)

PAN có **thật sự execution boundary** — tool_call đi qua BE admission trước
khi chạy. Điểm tích hợp đề xuất (theo thứ tự ưu tiên):

| Lớp | Vị trí | pan-gaming đóng vai trò |
|-----|--------|-------------------------|
| File-write guard | trước khi ghi file code game | `hook-game-check` logic: game-lint + save-audit trên content sắp ghi → chặn 🔴 (unseeded RNG, hardcode secret, save không atomic) |
| Tool-call admission | BE nơi duyệt `agent.tool_call` | cảnh báo khi agent chạy lệnh build/deploy game không qua checklist |
| Approval UX | `agent.approval_request` event | hiển thị 🔴/🟡 badge từ scanner output cạnh nút Approve |
| Periodic audit | scheduled/background | `repo-scan` định kỳ trên repo game |

Nguyên tắc: scanner deterministic chạy ở BE/main process (không qua LLM),
LLM chỉ nhận verdict + evidence. Khớp rule PAN: "skills/agents là công cụ
gia tốc, không được kìm hãm LLM" — pan-gaming cung cấp *signals*,
policy/quyết định cuối vẫn ở host runtime.
