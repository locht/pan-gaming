# Input — pan-gaming

## Input abstraction — bắt buộc

Gameplay code **không bao giờ** đọc input thô rải rác
(`Input.GetKey`, `Input.isKeyDown`, `Event.key`, touch callback,
`Input.get_joy_button`...). Mọi input đi qua **action layer**:

```text
"jump"    ← Space / Tap / Gamepad A / Motion?
"move_x"  ← WASD / Left stick / Touch joystick / Tilt
"attack"  ← Mouse click / Tap / Gamepad X
```

Lý do: rebinding, đổi device (keyboard→touch→controller), accessibility,
và testability — logic gameplay nhận "intent" (`jumpPressed`), không biết
phím nào.

## Action map chuẩn

| Game type | Actions tối thiểu |
|---|---|
| Platformer | move_x, jump, attack, interact, pause |
| Top-down | move_x, move_y, attack, aim, interact, pause |
| Shooter | move, aim (stick/mouse), fire, reload, crouch, pause |
| Puzzle/card | confirm, cancel, navigate_ui |
| Racing | accelerate, brake, steer, handbrake, pause |

## Per-platform input

| Platform | Ghi chú |
|---|---|
| Desktop | keyboard+mouse primary; gamepad optional; rebinding UI |
| Mobile | touch primary: virtual joystick (analog!), buttons ≥48dp, swipe; gamepad khi cắm; **không** giả định hover |
| Console | gamepad duy nhất — phải có full remap + deadzone UI |
| iPad/tablet | touch + keyboard/pointer hybrid; split-view an toàn |
| Watch | crown/digital crown, single button, gesture tối giản — game phải chơi được 1 tay, glanceable |
| Web | keyboard/mouse + gamepad API; touch trên mobile browser; `pointer events` thống nhất |
| VR | motion controllers + hand tracking fallback |

## Touch — điểm hay sai

- **Virtual joystick analog** (không phải 4 nút rời) cho movement —
  người chơi mobile kỳ vọng analog.
- Touch target ≥ 48dp; nút action đặt trong vùng ngón cái (bottom-right
  phổ biến), không để góc trên xa.
- Phân biệt tap vs drag vs pinch — đừng để UI button nuốt gameplay touch.
- Multi-touch: 2 ngón = move + camera/look đồng thời.
- Haptic feedback (nếu engine hỗ trợ) cho hit/confirm — tăng game feel.

## Gamepad

- Deadzone 0.1–0.25 cho stick; trigger analog cho accelerate/brake.
- Prompt icon theo device đang dùng (tự detect keyboard vs pad).
- Remap đầy đủ + reset default; lưu binding vào save/settings.

## UI navigation input

- Menu phải điều hướng được bằng **mọi** device: D-pad/keyboard arrows
  focus nav, Esc/B = back/cancel, Enter/A = confirm.
- Không bắt buộc hover cho chức năng chính (touch không có hover).
- Focus visible + focus trap trong modal (a11y cơ bản).

## Anti-pattern

```text
❌ if (Input.GetKey(KeyCode.Space)) jump()   // hardcode, không rebind được
❌ touch handler gọi thẳng player.Shoot()     // UI và gameplay trộn nhau
❌ giả định luôn có keyboard               // mobile/web mobile không có
❌ gamepad chỉ hỗ trợ 1 layout cố định     // Xbox vs PlayStation khác nhau
```

```text
✅ inputActionMap.Read("jump") → intent → player.Jump()
✅ touch layer → action map → cùng đường với keyboard
```
