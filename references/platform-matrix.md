# Platform × Engine Matrix — pan-gaming

Bảng chọn architecture + convention khi agent đã detect engine/platform.
Đây là "bản đồ" — chi tiết từng engine nằm rải trong các file reference khác.

## Detect nhanh

| Dấu hiệu trong project | Engine/Platform |
|---|---|
| `project.godot`, `*.gd`, `*.tscn`, `export_presets.cfg` | Godot (check `run/main_scene`, preset platforms) |
| `ProjectSettings/ProjectVersion.txt`, `Assets/`, `Packages/manifest.json` | Unity (check active build target / scripting backend) |
| `*.uproject`, `*.uplugin`, `Source/*.Build.cs` | Unreal Engine |
| `package.json` có `phaser`/`pixi`/`three`/`kaboom`/`matter-js` | Web game JS/TS |
| `pubspec.yaml` + `flame`/`godot`/`unity` lib | Flutter/mobile framework |
| `*.xcodeproj`/`Package.swift` + SpriteKit/SceneKit/Metal | iOS native game |
| `build.gradle` + libGDX/AndEngine/custom GL | Android native game |
| `Cargo.toml` + `bevy`/`macroquad`/`ggez` | Rust game (cross-platform) |
| `*.csproj` + `MonoGame`/`Stride` | .NET game engine |

## Khuyến nghị theo engine × platform

### Unity

| Platform | Kiến trúc | Lưu ý hiệu năng | Input |
|---|---|---|---|
| Android/iOS mobile | ECS-lite hoặc MonoBehaviour + DOTS khi cần; Addressables; URP bắt buộc (HDRP quá nặng mobile) | 30–60fps mid-range; texture ASTC/ETC2; audio compressed; không GC alloc trong Update | Input System package, touch + gamepad |
| Desktop (Win/mac/Linux) | MonoBehaviour hoặc DOTS tùy scale; HDRP/URP tùy visual | 60fps+; đây là platform mạnh nhất | New Input System, rebinding |
| WebGL | URP, code stripping cao, không threading; single-threaded wasm | 30fps thực tế; texture nhỏ; không dùng .NET threading | WebGL input mapping, không gamepad raw |
| Console (Switch/PS/Xbox) | platform SDK riêng, performance mode bắt buộc | 30fps mode cho game nặng | platform input API |
| VR/AR (XR) | XR Interaction Toolkit, single-pass instancing | frame budget kép mắt, 72–90Hz | motion controllers |

### Godot

| Platform | Kiến trúc | Lưu ý | Input |
|---|---|---|---|
| Mobile (Android/iOS) | Node/scene tree; GDScript hoặc C#; OpenGL ES renderer | Compatibility renderer cho low-end; export preset per platform | InputMap actions, touchscreen emulation |
| Desktop | Forward+/Mobile renderer tùy | mạnh | InputMap đầy đủ |
| Web (HTML5) | thread support hạn chế; pck export | SharedArrayBuffer cần header COOP/COEP | InputMap |
| Console | qua port house (W4 Games...) | — | — |

### Unreal

| Platform | Lưu ý | Ghi chú |
|---|---|---|
| PC/console | chuẩn mực AAA | scalability settings bắt buộc |
| Mobile | UE mobile renderer, không Nanite/Lumen trên low-end | scalability cẩn thận |
| Web | Pixel Streaming là thực tế duy nhất | không phải build wasm game |

### Web game (JS/TS)

| Loại | Stack gợi ý | Lưu ý |
|---|---|---|
| 2D casual | Phaser / PixiJS / Kaplay | WebAudio, canvas/WebGL auto |
| 3D nhẹ | Three.js / Babylon.js | LOD + compressed texture (KTX2/Basis) |
| Cross-platform | Godot/Unity export WebGL | xem lưu ý WebGL ở trên |
| Performance | fixed timestep tự viết; rAF loop; không framework nặng trên mobile browser | battery + thermal throttle |

### Rust/Bevy, MonoGame, custom engine

- Bevy: ECS native, chạy desktop/wasm/mobile qua feature flags.
- MonoGame: 2D cross-platform (console-friendly sau publish).
- Custom engine: chỉ khi user yêu cầu rõ — phải có lý do (porting, học thuật).

## Chọn "phong cách" nào cho loại nào

Câu hỏi user hay gặp: "kiểu web thì chọn kiểu nào, mobile kiểu nào..." →
trả lời theo bảng:

- **Game 2D casual nhẹ, viral**: web (Phaser) hoặc Godot export đa nền tảng.
- **Game mobile nghiêm túc**: Unity (ecosystem ads/IAP lớn nhất) hoặc Godot
  (nhẹ, license MIT).
- **Game AAA/3D console-PC**: Unreal.
- **Game indie cross-platform một codebase**: Godot hoặc Unity.
- **Game học tập/prototype nhanh**: web JS hoặc Godot.
- **Game cần modding/community**: cân nhắc engine có tooling mod (Unity +
  BepInEx, Godot addons, Minecraft-class không áp dụng).
