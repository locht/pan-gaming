# Báo cáo review game code — pan-gaming

> Mẫu báo cáo khi review/sửa code game. Mọi phát hiện phải có file:dòng,
> rule vi phạm, mức độ, cách sửa.

## Thông tin chung

- **Project:** <tên>  **Engine:** <Unity/Godot/Unreal/web...>  **Platform:** <mobile/desktop/web...>
- **Phạm vi review:** <files/modules>
- **Kết quả platform-detect:** <engine + platform detect được>
- **Ngày:** <date>

## Phát hiện

| # | Mức | File:dòng | Rule | Vấn đề | Cách sửa |
|---|-----|-----------|------|--------|----------|
| 1 | 🔴 | `Player.cs:42` | G03 | `Random.Range` không seed trong loot roll — không replay/netcode được | Dùng `UnityEngine.Random.InitState(seed)` hoặc `System.Random(seed)` lưu seed vào save |
| 2 | 🟡 | `EnemySpawner.cs:18` | G06 | `new List<Enemy>()` + LINQ trong `Update()` — alloc GC mỗi frame | Pool + cache list, hoist LINQ ra ngoài loop |
| 3 | 🟡 | `SaveSystem.cs:55` | G04 | `File.WriteAllText(savePath, json)` trực tiếp — crash giữa chừng corrupt save | Write `.tmp` → flush → rename; backup `.old` |
| 4 | ⚪ | `UI/HUD.cs:10` | G10 | hardcode màu HP bar | Chuyển sang design token/theme (pan-uiux) |

## Tổng kết

- 🔴 Block: <n> — phải fix trước khi merge/ship
- 🟡 Warn: <n> — nên cải thiện
- 🟢 Đạt: <n>
- ⚪ Không áp dụng: <n>

## Đã verify

- [ ] `game-lint.sh` chạy lại sạch 🔴
- [ ] `save-audit.sh` score cải thiện
- [ ] Build chạy được trên platform target
- [ ] (Nếu có) `secret-scan.sh` pan-security sạch

## Giới hạn

- Review tĩnh không thay thế playtest thật trên device.
- Hiệu năng phải đo profiler trên device yếu nhất target — code review
  chỉ bắt anti-pattern, không đo được fps thật.
- Anti-cheat/multiplayer cần test với client giả mạo thực tế.
