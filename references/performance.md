# Performance — pan-gaming

Hiệu năng KHÔNG phải tối ưu mù — là **budget**. Vượt budget = gameplay tệ
(giật, nóng máy, pin tụt). Đặt budget trước, đo sau.

## Frame budget theo platform

| Platform | Target | Gameplay logic budget | Ghi chú |
|---|---|---|---|
| Desktop mạnh | 60–144fps | thoải mái | bottleneck thường GPU/fillrate |
| Mobile tầm trung | 60fps (16.6ms) | ≤8–10ms CPU | thermal throttle sau vài phút |
| Mobile low-end / web | 30fps (33ms) | ≤15ms | chấp nhận 30fps còn hơn giật 60 |
| Watch | 30fps | cực nhẹ | hầu như chỉ 2D/glanceable |
| VR | 72–90fps mỗi mắt | ≤4ms CPU submit | frame drop = motion sickness |

**Quy tắc:** profile trên device yếu nhất target, không phải máy dev.
`Debug.Log`/`print` mỗi frame = alloc + IO — strip trong release.

## Allocation trong hot loop — kẻ thù số 1

Cấm trong `Update`/`_process`/tick:

```text
❌ new List/Dictionary mỗi frame
❌ string concat nội suy mỗi frame ("HP: " + hp)
❌ LINQ (Where/Select/ToList) mỗi frame
❌ GetComponent/GetNode mỗi frame (cache lại)
❌ foreach trên List bị modify (alloc enumerator — dùng for index)
❌ closure/lambda alloc trong update
```

```text
✅ object pool cho mọi thứ spawn/despawn tần suất cao
✅ StringBuilder hoặc cache string hiển thị, update khi giá trị đổi
✅ buffer tái sử dụng, struct thay class cho data nóng
✅ cache component/node reference trong Awake/_ready
```

Unity: bật Deep Profiler/Memory Profiler; IL2CPP + stripping cho release.
Godot: monitor "Monitors" tab (OBJECT/ORPHAN count tăng = leak).
Web: Chrome Performance tab, xem GC pauses.

## Object pooling

Bắt buộc cho: bullet, particle, enemy wave, damage number, pickup, NPC
đi lại. Pattern:

```text
spawn → pool.Get() → active → use → pool.Release() (không Destroy/free)
```

- Unity: viết pool đơn giản hoặc dùng UnityEngine.Pool.
- Godot: `ObjectPool` tự viết hoặc scene instance + `visible=false`.
- Web: mảng object tái sử dụng, `active=false`.
- Cẩn thận: pooled object phải reset state đầy đủ khi release
  (velocity=0, health=full) — bug "entity hồi sinh với state cũ".

## Asset budget

| Loại | Mobile | Desktop | Web |
|---|---|---|---|
| Texture | ASTC/ETC2, ≤2048, atlas | BC7/ASTC tùy GPU | KTX2/Basis compressed, ≤1024 mobile |
| Mesh | LOD bắt buộc 3D | LOD + Nanite (UE) | đơn giản hóa nhiều |
| Audio | .ogg/.mp3 compressed, stream nhạc | tùy | WebAudio, sprite nhạc |
| Scene | additive load, unload cũ | — | — |

- Sprite: atlas hóa (Unity SpriteAtlas, Godot AtlasTexture, web texture
  atlas) — giảm draw call + memory.
- Texture: POT khi engine yêu cầu (OpenGL ES cũ, một số nền tảng); mipmap
  cho 3D, tắt cho UI 2D nếu không cần.
- Audio: nén, stream file lớn (nhạc) thay vì load RAM hết; SFX ngắn
  decompress-on-load OK.

## Loading

- Async load scene/asset: Unity `LoadSceneAsync`/Addressables,
  Godot `load_threaded_request`, web dynamic `import()`.
- Preload trước khi cần (level tiếp theo trong background).
- Loading screen có progress thật (không fake bar) + tip nhỏ.
- First frame sau load: tránh spike — warm-up shader (`Shader.Warmup`),
  không instantiate 1000 object cùng frame.

## CPU/GPU bottleneck nhận diện nhanh

- CPU-bound: logic/physics/animation nhiều → giảm fixed update rate,
  LOD AI, culling.
- GPU-bound: draw call/fillrate cao → batching, atlas, giảm overdraw,
  giảm resolution render scale (mobile 0.75–0.85 vẫn đẹp).
- Memory: texture quá lớn, leak pooled object không release, scene cũ
  không unload.

## Khi nào cần profile thật

Code review chỉ bắt được anti-pattern. FPS thật phụ thuộc device, driver,
nhiệt độ — trước release phải đo trên device yếu nhất. pan-gaming cung
cấp checklist + lint; profiler là việc của dev (Unity Profiler, Godot
monitor, Chrome perf, platform tools).
