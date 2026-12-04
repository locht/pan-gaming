# Codex adapter

Codex (OpenAI) đọc `AGENTS.md` ở root repo **native** — không cần file config
riêng. `tools/sync.sh` đã xử lý:

- Repo chưa có `AGENTS.md` → sync tạo mới từ pan-gaming AGENTS.md.
- Repo đã có `AGENTS.md` → KHÔNG ghi đè; merge thủ công từ
  `.pan-gaming/AGENTS.md` (bản copy luôn được sync sẵn).

## Enforcement cứng (ngoài file rules)

Phần "lời khuyên" do AGENTS.md đảm nhiệm. Chặn cứng khi chạy codex CLI:

```bash
codex --sandbox workspace-write        # giới hạn FS writes trong workspace
codex --ask-for-approval on-request   # hoặc stricter: untrusted/on-failure
```

Kết hợp chạy tay `game-lint.sh`/`save-audit.sh` trên file trước khi approve,
hoặc port `hook-game-check.sh` vào approval flow nếu Codex hỗ trợ trên phiên
bản đang dùng.
