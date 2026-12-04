# Networking / Multiplayer — pan-gaming

## Chọn mô hình trước khi code

| Mô hình | Khi nào | Ví dụ |
|---|---|---|
| **Server authoritative** (khuyến nghị mặc định) | mọi thứ có giá trị: PvP, economy, ranking | client predict + server validate |
| **Host-authoritative / P2P** | co-op nhỏ, ít người, chấp nhận trust host | Jackbox-style, vài bạn bè |
| **Relay/LAN** | local multiplayer, không cần internet | cùng wifi |
| **Deterministic lockstep** | RTS cổ điển, ít unit | Age of Empires style — rất khó, chỉ khi thật cần |

**Mặc định: server authoritative.** Client chỉ là "màn hình + input +
prediction". Mọi quyết định có giá trị do server duyệt.

## Vòng lặp chuẩn (client)

```text
input() → gửi input lên server (theo tick)
       → predict local (movement ngay lập tức, mượt)
       → server snapshot/state về → reconcile (sửa nếu predict sai)
       → render (nội suy entity khác giữa 2 snapshot)
```

- **Client prediction**: di chuyển local ngay, đừng chờ server — nếu
  không game "nặng tay".
- **Server reconciliation**: server là truth; khi snapshot về, rewind
  local state về điểm đã gửi input, replay input, apply lại — chuẩn
  Source/Valve model. Đơn giản hơn: lerp về server state (chấp nhận snap
  nhẹ với game casual).
- **Entity khác**: nội suy giữa snapshot cũ/mới (interpolation buffer
  ~100ms), không render raw snapshot (giật).

## Tick rate & latency

- Server tick 20–64Hz tùy game; client render độc lập.
- Input gửi theo tick đáng tin (client tick hoặc timestamp).
- Hit registration: lag compensation — server rewind vị trí mục tiêu về
  thời điểm shooter thấy (PvP shooter); giới hạn rewind window (~200ms).
- Đừng gửi update mỗi render frame — gom theo tick.

## Dùng netcode stack của engine trước

- Unity: Netcode for GameObjects, Mirror, Fish-Net, Photon, NGO...
- Godot: `MultiplayerAPI` high-level (ENet/WebRTC/WebSocket), scene
  replication RPC.
- Unreal: replication + RPC + GameMode authority — chuẩn mực.
- Web: WebSocket/WebTransport (geckos.io cho UDP-over-web), Colyseus...
- Tự viết protocol chỉ khi stack không đáp ứng — và phải có lý do rõ.

## Những thứ cấm

- Game logic quan trọng (damage, loot, currency) chạy chỉ trên client.
- Tin client-reported hit/position mà không sanity check (speed hack,
  teleport hack).
- Broadcast toàn bộ state mỗi tick cho mọi người — chỉ gửi phần cần
  (interest management / relevancy).
- Không rate limit message từ client → flood/DoS chính server mình.
- Desync trong deterministic game: float khác nhau giữa máy → phải
  fixed-point hoặc quy ước float chặt (xem game-loop.md).

## Anti-cheat — thực tế

- Server-side validation là anti-cheat chính: impossible speed, damage
  > max, fire rate vượt physics → reject + flag.
- Client-side: obfuscation + integrity check làm chậm, không chặn.
- Statistical detection (server phân tích hành vi) hiệu quả hơn client
  scan cho game economy.
- Không hứa "anti-cheat hoàn hảo" — không tồn tại. Raise the bar.

## Checklist trước khi ship multiplayer

- [ ] Authority model ghi rõ trong docs/code
- [ ] Mọi giá trị validate server-side
- [ ] Lag compensation cho hit reg (nếu cần)
- [ ] Interest management (không broadcast thừa)
- [ ] Rate limit + message size limit 2 chiều
- [ ] Reconnect/resume flow (rớt mạng không mất progress)
- [ ] Server chịu được client giả mạo (fuzz test message)
