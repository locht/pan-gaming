# UI trong game — pan-gaming

UI game chia 2 lớp: **in-game HUD** (overlay lên gameplay) và **menu/meta
UI** (màn hình chính, pause, settings, store...). Meta UI phức tạp có thể
dùng pan-uiux; file này tập trung convention riêng của game.

## HUD — nguyên tắc

- **Glanceable**: thông tin quan trọng (HP, ammo, objective) đọc được
  trong 1 cái liếc — không cần đọc kỹ, font đủ to, contrast cao.
- **Không che gameplay**: HUD ở mép màn hình, safe area; center chỉ cho
  crosshair/feedback tức thời.
- **Feedback tức thì**: hit marker, damage number, screen shake nhẹ,
  flash damage — game feel nằm ở đây nhiều hơn đồ họa.
- **Ít là hơn**: chỉ hiện thứ đang dùng; ẩn HUD khi không cần (cutscene,
  photo mode).

## Safe area & platform chrome

| Platform | Chú ý |
|---|---|
| Mobile | notch, Dynamic Island, home indicator, status bar — `Screen.safeArea`/`safe-area-inset`; joystick/nút trong vùng ngón cái |
| iPad/tablet | split-view/slide-over — UI phải co giãn, không giả định full-screen |
| Desktop | resize window, min size; UI scale theo DPI |
| Watch | complication edge, always-on dim; UI cực tối giản, 1 màn hình/lúc |
| visionOS | window ornament, depth; không đặt UI ngoài vùng nhìn thoải mái |
| Web | `viewport-fit=cover` + safe-area cho PWA/fullscreen mobile |

## State coverage — mọi màn hình phải có

Loading (progress thật + tip), empty (lần đầu chơi), error (mất mạng,
load fail → retry), offline (banner + cho chơi phần offline nếu có),
permission-denied (micro/camera trên mobile → giải thích + hướng dẫn
settings), pause (resume/restart/settings/quit rõ ràng).

## Text & i18n

- Không hardcode chuỗi trong HUD — string table/Resource/localization
  (Unity Localization, Godot translations, web i18n lib).
- Text phải chịu +30% length (DE/FR), số/điểm số format theo locale,
  font fallback cho CJK/RTL.
- Icon-only button phải có label/tooltip (a11y).

## Menu/meta UI theo platform

- Mobile: full-screen menu, nút to, bottom action; back gesture Android
  phải hoạt động (predictive back).
- Desktop: menu bar/ESC pause, shortcut hiển thị, resizable.
- Console: navigate bằng D-pad, focus ring rõ, prompt icon theo pad.
- Web: chuột + keyboard; hover states; focus visible.

## Accessibility trong game

- Colorblind mode: đừng truyền đạt thông tin CHỈ bằng màu (HP bar + icon,
  enemy type + shape).
- Text scale option; contrast option.
- Remappable input + one-handed mode (mobile) + giảm rung (haptics off).
- Photosensitivity: tránh flash strobe nhanh; toggle "reduce flashes".
- Đây là game — một số thứ (game feel shake) có thể khó chịu → option.

## Engine UI toolkit

| Engine | Toolkit chuẩn |
|---|---|
| Unity | uGUI (Canvas) phổ biến; UI Toolkit cho menu phức tạp/editor-style |
| Godot | Control nodes (CenterContainer, MarginContainer...) — layout container, không absolute tùy tiện |
| Unreal | UMG (Widget Blueprint) + CommonUI cho console-style nav |
| Web | DOM/CSS cho menu; canvas cho HUD in-game nếu cần perf |

Dùng layout container (flex/box/container) thay vì absolute position —
responsive + đa resolution miễn phí.
