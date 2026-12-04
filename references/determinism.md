# Determinism & Replay — pan-gaming

Determinism = cùng input + cùng seed + cùng version → **cùng kết quả**
trên mọi máy. Cần thiết cho: replay/killcam, lockstep netcode,
desync debugging, deterministic physics, anti-cheat replay verify.

## Khi nào cần deterministic

| Tình huống | Mức độ cần |
|---|---|
| Single-player casual | ❌ không cần — dùng float thoải mái |
| Replay/killcam highlight | ✅ sim segment cần deterministic |
| Lockstep/rollback netcode | ✅✅ bắt buộc |
| Server-auth + client predict | ⚠️ chỉ cần reconcile đúng, không cần full deterministic |
| Board/card/puzzle game | ✅ dễ đạt — turn-based vốn deterministic |

## Checklist deterministic (G03/G12)

1. **Seeded RNG duy nhất** cho gameplay — lưu seed trong save/replay
   header; không `Math.random()`/`rand()`/`Random()` global.
2. **Wall-clock cấm trong sim** — không `Date.now`/`Time.time`/timestamp
   cho logic; dùng game tick/accumulator. (UI được phép.)
3. **Iteration order ổn định** — duyệt entity theo thứ tự cố định
   (sorted id / insertion order), không hash-dict order tùy ngôn ngữ.
4. **Fixed timestep** — sim chạy nhịp cố định; render nội suy.
5. **Float discipline** — cùng thứ tự phép toán mọi máy; nếu cross-platform
   (x86 vs ARM, wasm) cần bit-exact → fixed-point hoặc quy ước FPU
   (Unity `deterministic` physics mode không đảm bảo cross-platform).
6. **Physics engine deterministic mode** nếu dùng — Unity Physics
   "Deterministic" compile flag (có chi phí), custom physics tự kiểm soát.
7. **Không dependency vào render/asset load timing** trong sim —
   "đợi asset load xong" là non-deterministic.
8. **Version pin** — replay gắn engine/game version; đổi physics version
   = replay cũ không chạy được → ghi version vào replay header.

## Kiến trúc replay

```text
replay file = { version, seed, initialState, inputLog[] }
Playback: load initialState → apply inputs theo tick → sim deterministic
→ render lại cảnh (có thể camera khác, speed khác)
```

- Input log: chỉ cần input thô (không cần state) nếu sim deterministic.
- Highlight clip: chạy sim tới tick bắt đầu → record → phát.
- Verify: chạy lại replay → hash state mỗi N tick → so sánh (desync
  detection: tick đầu tiên hash lệch = chỗ bug).

## Lockstep vs rollback vs server-auth — chọn đúng

| Mô hình | Determinism cần | Ưu | Nhược |
|---|---|---|---|
| Deterministic lockstep | ✅ full | bandwidth thấp, không cần server sim | lag nhạy, cheat khó detect, input delay |
| Rollback (GGPO-style) | ✅ full | feel tốt cho fighting game | phức tạp, CPU gấp đôi |
| Server-auth + predict | ⚠️ không | cheat-resistant, đơn giản hơn | cần server, cảm giác net phụ thuộc |
| State sync | ❌ | dễ | bandwidth lớn, vẫn cần validate |

Đừng chọn lockstep/rollback nếu không thật cần — server-auth đơn giản và
an toàn hơn nhiều cho phần lớn game.

## Công cụ

- `scripts/determinism-check.sh` — quét rủi ro non-determinism trong
  file sim/netcode: wall-clock, unseeded RNG, unordered iteration,
  visual code lẫn sim, float literal độ chính xác cao.
- Desync debugging: hash game state mỗi tick, log khi hash lệch giữa
  2 client/server — khoanh vùng tick → diff state → tìm divergence.

## Anti-pattern

```text
❌ Mathf.PerlinNoise với seed khác nhau mỗi máy
❌ duyệt List sau khi Remove trong cùng vòng lặp (thứ tự đổi)
❌ dùng frameCount/Time.frameCount cho gameplay timing
❌ đọc asset/texture size trong sim (load order khác nhau)
❌ Debug.Log trong sim path (vừa chậm vừa có thể ảnh hưởng thứ tự)
```
