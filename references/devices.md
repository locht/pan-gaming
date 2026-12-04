# Devices & Form Factors — pan-gaming

Game trên device đặc biệt (watch, TV, VR, handheld, tablet lớn) có ràng buộc
khác hẳn phone/desktop. File này cover phần **game-specific**; phần UI app
chung xem pan-uiux (`ios.md`, `watch.md`, `visionos.md`, `tv.md`, `tablet.md`).

## Watch (watchOS / Wear OS / Galaxy Watch)

Game trên watch là **glanceable, session ngắn** (30s–2 phút), một tay, nút
crown/digital crown.

- Gameplay phải đơn giản hóa triệt để: puzzle nhanh, fitness, reaction,
  pet virtual — KHÔNG port game phone nguyên xi.
- Input: crown xoay = scroll/rotate, side button, tap; không joystick ảo.
- Session: phải save tiến trình liên tục (app bị kill bất cứ lúc nào).
- Always-on display: giảm motion, dim mode; pin budget cực thấp.
- Complication: cho điểm cao/nhịp tim/streak — lý do mở game hằng ngày.
- Anti-pattern: màn hình nhiều tầng menu, text nhỏ, cần hai tay.

## TV (Android TV / tvOS / gaming TV)

"10-foot UI" — người chơi ngồi xa 3m, chỉ có D-pad/remote.

- Focus navigation bắt buộc: mọi element focusable, focus ring rõ, không
  hover-dependent.
- Text/icon to; safe area 5% mỗi méi (overscan TV cũ).
- Gameplay: game vốn console-style (port) — UI theo convention console
  (pan-uiux `tv.md`); game phone port lên TV cần rethink input hoàn toàn.
- Không bắt gõ text dài trên TV — dùng phone companion app.

## VR / AR / visionOS / XR

- **Comfort là gameplay**: locomotion (smooth vs teleport), vignette khi
  quay, frame rate ổn định 72–90Hz — drop frame = motion sickness.
- Interaction: ray + pinch (visionOS), motion controller (VR), hand
  tracking fallback; không giả định precision cao.
- UI: world-space canvas ở tầm tay (~1–2m), không gắn screen-space như
  game thường; depth/ornament theo platform.
- Passthrough/AR: xử lý ánh sáng môi trường thật, occlusion, plane
  detection — độ phức tạp cao hơn nhiều, chỉ làm khi thật cần.
- Performance: render stereo = gấp đôi chi phí; budget chặt hơn mobile.

## Handheld (Steam Deck / ROG Ally / Nintendo Switch)

- Hybrid: tay cầm + dock (TV output) — UI phải scale giữa màn nhỏ và TV.
- Input: gamepad primary + touchscreen secondary; controls overlay
  (Steam Input style) khi game không native hỗ trợ.
- Verify trên Linux (Deck) nếu ship PC — Proton quirks.
- Battery/thermal: handheld chạy pin — budget giống mobile hơn desktop.

## Tablet lớn / iPad

- Split-view/Stage Manager: app có thể chiếm 1/3–2/3 màn hình — layout
  phải thích ứng, không giả định full-screen.
- Pointer + touch + keyboard đồng thời (iPadOS pointer): hover states
  cần thiết khi có pointer, ẩn khi touch-only.
- Apple Pencil: game vẽ/notes/stylus gameplay nếu phù hợp genre.
- Performance iPad Pro mạnh nhưng iPad thường yếu hơn laptop cùng tầm —
  budget theo device thấp nhất support.

## Laptop / desktop yếu

- Nhiều laptop văn phòng (iGPU, 4GB RAM) chạy game nhẹ/web game — detect
  tier và degrade gracefully (render scale, tắt hiệu ứng).
- Nhiệt độ: laptop mỏng throttle nhanh — sustained perf < burst perf.
- Battery saver mode: game nên offer "chế độ tiết kiệm pin" hoặc tự
  giảm setting khi unplugged + low battery.

## Nguyên tắc chung cho device đặc biệt

1. Detect capability runtime, không hardcode "máy này mạnh/yếu".
2. Quality tiers: Low/Medium/High/Ultra — settings đồ họa cho player
   (và auto-detect gợi ý).
3. Mọi device phải có **input fallback đầy đủ**: thiếu 1 loại input
   ≠ không chơi được.
4. Save/settings đồng bộ đa device (cloud save) — người chơi đổi
   phone ↔ tablet ↔ PC liên tục.
