# Save & Storage — pan-gaming

Save file là **tài sản của player**. Mất save = mất lòng tin. Đây là phần
không được "sáng tạo" — phải theo chuẩn dưới đây.

## Schema tối thiểu bắt buộc

```json
{
  "version": 3,
  "savedAt": "2026-12-04T10:30:00Z",
  "checksum": "...",
  "data": { "player": {...}, "inventory": [...], "progress": {...} }
}
```

1. **`version` field** — bắt buộc. Khi schema đổi, viết migration
   `v2→v3→v4`; load version cũ → migrate → save lại. Không bao giờ đọc
   schema mới bằng code cũ.
2. **`savedAt`** — timestamp để debug + conflict resolution cloud sync.
3. **`checksum`/`signature`** (nếu game có economy quan trọng) — chống
   tamper cơ bản; lưu ý client-side checksum chỉ "raise the bar", không
   chống được modder quyết tâm (xem `game-security.md`).

## Atomic write — không bao giờ corrupt

```text
SAI:   write trực tiếp vào save.json        → crash giữa chừng = file nát
ĐÚNG:  write save.json.tmp → fsync → rename → save.json.old backup
```

- Mọi engine đều có cách: file temp + rename (atomic trên POSIX/Windows
  hiện đại), `FileStream.Flush(true)` trước rename.
- **Backup**: giữ `save.backup` bản trước mỗi lần ghi đè thành công —
  recovery khi file chính corrupt.
- Nhiều save slot: validate từng slot độc lập, slot hỏng không kéo chết
  toàn bộ.

## Validate khi load

- Parse fail → thử backup → nếu vẫn fail → **không crash game**, về menu
  với thông báo + option "reset save" rõ ràng.
- Validate kiểu dữ liệu: `hp` phải là số ≥0, `inventory` phải là array...
  clamp/repair giá trị vô lý (hp=999999) thay vì tin mù.
- Field thiếu (update thêm field mới) → điền default, không coi là corrupt.

## Nền tảng lưu trữ

| Platform | API chuẩn |
|---|---|
| Unity | `Application.persistentDataPath` + JSON; `PlayerPrefs` chỉ cho setting nhỏ |
| Godot | `user://` + `FileAccess`/`JSON`; `ConfigFile` cho setting |
| Web | `localStorage` (nhỏ, đồng bộ) / `IndexedDB` (lớn, async); cân nhắc save cloud qua backend |
| Mobile native | `NSDocumentDirectory`/`filesDir`; platform cloud save (iCloud, Play Games) |
| Desktop | `%APPDATA%/game-name/` hoặc `~/Library/Application Support/` macOS |

## Cloud save / sync

- Conflict resolution: `savedAt` mới nhất thắng, hoặc merge theo field
  (progress max, settings prefer local).
- Không sync file nhị phân đang ghi — sync sau khi save hoàn tất.
- Offline-first: chơi offline, sync khi có mạng; queue + retry, không
  block gameplay chờ network.
- Platform cloud (iCloud/Play Games/iCloud Drive): dùng API chính thức,
  handle conflict callback, không tự sync thư mục.

## Những thứ KHÔNG lưu trong save

- Cache/tạm thời (recompute được).
- Secret/token dài hạn nhạy cảm — dùng secure storage (Keychain/Keystore).
- Asset reference engine-private — lưu ID/path logic, resolve lại khi load.

## Anti-pattern

- `JSON.stringify(gameObject)` toàn bộ — serialize cả transient state.
- Lưu mỗi frame — IO spam; save theo sự kiện (level complete, quit,
  interval định kỳ khi dirty).
- Đọc file sync trong frame đầu tiên màn hình loading — block; preload
  async hoặc chấp nhận 1 frame.
