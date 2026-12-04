# Profiling — pan-gaming

Code review chỉ bắt anti-pattern; **profiler mới đo được fps thật**.
Checklist này hướng dẫn đo đúng chỗ, đọc đúng số.

## Nguyên tắc đo

1. **Đo trên device yếu nhất target** — laptop dev mạnh che hết vấn đề
   thermal/budget của mobile.
2. **Đo sustained, không burst** — chơi 10–15 phút; thermal throttle sau
   vài phút mới lộ "fps bắt đầu cao rồi tụt".
3. **Đo cả CPU lẫn GPU** — biết bottleneck trước khi tối ưu sai chỗ.
4. **Frame budget trước, tối ưu sau** — mobile mid 16.6ms (gameplay ≤10ms),
   low-end/web 33ms, VR ≤4ms CPU submit mỗi mắt.

## Công cụ theo engine

| Engine | CPU profiler | GPU/render | Ghi chú |
|---|---|---|---|
| Unity | Profiler window (CPU/GPU/Memory), Deep Profile khi cần; Frame Debugger | Frame Debugger, RenderDoc | Development Build + Autoconnect profiler trên device |
| Godot | Debugger → Monitors (FPS, OBJECT/ORPHAN count, VIDEO RAM); Profiler tab | Remote profiler | ORPHAN tăng = leak node/object |
| Unreal | Unreal Insights (stat unit, stat game, stat dumpave) | GPU Visualizer, RenderDoc | `stat fps`, `stat unit` realtime |
| Web | Chrome DevTools → Performance tab; `performance.measure` | Chrome GPU tab, Spector.js | Long task >50ms = jank |
| Rust/Bevy | `bevy_ecs` diagnostics, tracing + `tracy`/`chrome tracing` | RenderDoc/wgpu | Bevy có built-in diagnostics |
| iOS native | Instruments (Time Profiler, Core Animation) | Metal System Trace | Xcode Organizer hitches |
| Android native | Android Studio Profiler (CPU/Memory/Network) | GPU Rendering profile | systrace/perfetto |
| MonoGame/khác | platform tools của OS | — | — |

## Đọc kết quả — bottleneck thường gặp

| Triệu chứng | Thủ phạm hay gặp | Fix nhanh |
|---|---|---|
| FPS cao lúc đầu, tụt dần | thermal throttle / memory leak (orphan object) | giảm setting, fix leak, texture streaming |
| Spike định kỳ mỗi giây | GC alloc trong Update, coroutine spam | pooling, giảm alloc (xem performance.md) |
| CPU cao, GPU nhàn | logic/physics/AI quá nặng | giảm fixed rate, LOD AI, culling xa |
| GPU cao, CPU nhàn | overdraw, fillrate, shader nặng | giảm resolution scale, atlas, đơn giản shader |
| Loading lâu | asset không nén, load sync | async load, compression, bundle |
| Jank khi spawn wave | instantiate hàng trăm object cùng frame | pool + stagger spawn |
| Âm thanh crackle | buffer underrun | tăng buffer, compress SFX |

## Cách đọc số profiler

- **Self time vs total time**: hàm total cao vì gọi hàm con — đào vào
  self time cao nhất, đừng tối ưu hàm wrapper.
- **GC alloc/frame**: mục tiêu 0 trong gameplay loop; menu được phép ít.
- **Draw calls / SetPass**: mobile nên <100–200 draw call; batch/atlas
  nếu vượt.
- **Texture memory**: kiểm tra tổng VRAM/RAM texture — mobile 1–2GB
  là đã nhiều.
- **Frame time distribution**: p95/p99 quan trọng hơn average — một
  spike 100ms cảm nhận rõ hơn 1000 frame 16.5ms.

## Quy trình profile chuẩn

```text
1. Build Development (KHÔNG phải release — số sẽ khác)
2. Chạy trên device yếu nhất, chơi scenario nặng nhất (combat + nhiều entity)
3. Ghi 60–120s sustained
4. Đọc top self-time CPU + GPU pass nặng nhất + alloc/frame + draw calls
5. Fix ĐÚNG 1 bottleneck lớn nhất → đo lại → lặp
6. Không tối ưu khi chưa có số — "chắc là do X" thường sai
```

## Ngưỡng tham khảo (mobile mid-range)

- Draw calls: <150
- Triangles on screen: <200k–500k tùy game
- Texture memory: <512MB–1GB
- GC alloc gameplay: 0 B/frame mục tiêu
- Audio voices đồng thời: <24–32
