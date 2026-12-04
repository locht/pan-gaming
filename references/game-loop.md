# Game Loop — pan-gaming

## Cấu trúc chuẩn

Mọi game engine đều có vòng lặp: **input → update (simulation) → render →
present**. Sai lầm kinh điển: trộn simulation vào render, hoặc simulation
phụ thuộc frame rate.

```
while running:
    input()
    fixed_update(dt_fixed)   # physics, gameplay logic — tần suất cố định
    update(dt_frame)         # animation, camera, visual-only
    render()
    present()
```

## Fixed timestep vs variable delta

| Tình huống | Dùng |
|---|---|
| Physics, movement có gia tốc, collision | **Fixed timestep** (60/120Hz) — kết quả giống nhau mọi máy |
| Animation, camera lerp, visual-only | Variable delta (`deltaTime`) |
| Web game | tự viết accumulator: `acc += dt; while acc >= STEP: fixedUpdate(STEP)` |
| Unity | `FixedUpdate` cho physics/gameplay, `Update` cho visual; `Time.fixedDeltaTime` |
| Godot | `_physics_process` (mặc định 60Hz), `_process` variable |
| Unreal | tick groups + `PrimaryActorTick.bTickEvenWhenPaused` |

## Quy tắc bắt buộc

1. **Gameplay KHÔNG dùng deltaTime trần** cho logic quan trọng — hoặc dùng
   fixed timestep, hoặc chia cho reference (vd `dt / (1/60)`) để 30fps và
   144fps cho cùng kết quả gameplay.
2. **`Time.deltaTime`/`delta` chỉ cho visual**: lerp camera, animation
   speed, particle. Dùng nó cho damage/movement = bug "máy mạnh chơi nhanh
   hơn" hoặc "giật khi frame drop".
3. **Pause semantics rõ ràng**: pause phải dừng simulation (Unity
   `timeScale=0` + `Time.timeScale` ảnh hưởng mọi deltaTime; Godot
   `get_tree().paused` + process_mode; web: flag `paused` chặn update).
   Visual có thể tiếp tục (menu animation) nhưng KHÔNG gameplay.
4. **Cap dt**: nếu tab bị throttle (mobile background, browser sleep),
   `dt` có thể = 5 giây → entity "teleport". Luôn `dt = min(dt, MAX_DT)`
   (thường 0.1s) hoặc dùng fixed accumulator tự nhiên cap.
5. **Interpolation**: khi render chạy nhanh hơn fixed update (144Hz render,
   60Hz sim), nội suy vị trí render giữa 2 state sim để mượt — Unity
   interpolation, custom lerp.

## Pattern code mẫu (pseudo)

```text
// web/JS hoặc engine custom
const STEP = 1/60;
let acc = 0, last = now();
function frame(now) {
    let dt = (now - last)/1000; last = now;
    dt = Math.min(dt, 0.1);          // cap
    acc += dt;
    while (acc >= STEP) { update(STEP); acc -= STEP; }  // sim cố định
    render(alpha = acc / STEP);       // nội suy nếu cần
    requestAnimationFrame(frame);
}
```

```csharp
// Unity — gameplay trong FixedUpdate, visual trong Update
void FixedUpdate() { Move(InputAxis * speed * Time.fixedDeltaTime); }
void Update()      { camera.LookAt(player); }  // visual-only
```

```gdscript
# Godot
func _physics_process(delta):  # gameplay — tần suất cố định
    velocity = move_and_slide()
func _process(delta):          # visual
    $Sprite.modulate.a = lerp(...)
```

## Anti-pattern cần flag

- `position += speed * deltaTime` trong hàm gameplay trên engine đã có
  FixedUpdate (Unity) — trộn sai nhịp.
- `while` loop chờ thời gian trong update (blocking main thread).
- Đọc `Time.time` (giây trôi) thay `deltaTime` cho movement.
- Coroutine/`await` dùng cho gameplay timing nhạy cảm — frame-dependent.
