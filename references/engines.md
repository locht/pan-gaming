# Engine Cheat Sheet — pan-gaming

Bảng tra nhanh "engine này làm X bằng gì". Chi tiết rule ở RULES.md,
ma trận platform ở `platform-matrix.md`.

## Unity (C#)

| Việc | API/pattern chuẩn |
|---|---|
| Loop | `Update` (visual), `FixedUpdate` (physics/gameplay), `Time.deltaTime`/`fixedDeltaTime` |
| Input | **Input System package** (actions) — KHÔNG `Input.GetKey` legacy trong code mới |
| Physics | Rigidbody2D/3D + FixedUpdate; đừng tự viết collision |
| Save | `Application.persistentDataPath` + JSON (JsonUtility/File IO); PlayerPrefs chỉ setting nhỏ |
| RNG gameplay | `UnityEngine.Random.InitState(seed)` hoặc `System.Random(seed)` |
| Object pool | `UnityEngine.Pool` (ObjectPool<T>) hoặc tự viết |
| UI | uGUI Canvas (phổ biến) / UI Toolkit (menu phức tạp) |
| Audio | AudioSource + AudioMixer groups |
| Scene | `SceneManager.LoadSceneAsync`; Addressables cho asset lớn |
| Netcode | Netcode for GameObjects / Mirror / Photon / Fish-Net |
| Data | ScriptableObject cho config/balance |
| Build mobile | IL2CPP + stripping; texture ASTC; URP bắt buộc |

## Godot (GDScript/C#/C++)

| Việc | API/pattern chuẩn |
|---|---|
| Loop | `_process(delta)` visual, `_physics_process(delta)` gameplay (mặc định 60Hz) |
| Input | `InputMap` actions + `Input.is_action_pressed()`; project settings định nghĩa action |
| Physics | `CharacterBody2D/3D` + `move_and_slide()`; Area2D/3D cho trigger |
| Save | `user://` + `FileAccess`/`JSON`; `ConfigFile` cho setting; `ResourceSaver` cho Resource |
| RNG gameplay | `RandomNumberGenerator` với `seed = ` (mặc định random — phải set) |
| Object pool | tự viết (scene instance + `visible=false`/`queue_free` quản lý) |
| UI | Control nodes + container (CenterContainer/MarginContainer) |
| Audio | `AudioStreamPlayer` + bus layout (Master→Music/SFX/UI) |
| Scene | `get_tree().change_scene_to_file()`; `ResourceLoader.load_threaded_request()` async |
| Netcode | `MultiplayerAPI` high-level (ENet/WebRTC/WebSocket) + RPC |
| Data | custom `Resource` (.tres) cho config |
| Export | preset per platform; Compatibility renderer cho low-end |

## Unreal (C++/Blueprint)

| Việc | Pattern chuẩn |
|---|---|
| Loop | `Tick(float DeltaTime)`; `PrimaryActorTick.bTickEvenWhenPaused` cho pause-aware; `SetTickableWhenPaused` |
| Input | **Enhanced Input** (Input Actions + Mapping Contexts + Modifiers) — KHÔNG legacy `InputComponent::BindKey` trong code mới |
| Physics | Chaos physics; `UCharacterMovementComponent`; `OnHit`/`OnComponentHit` cho combat |
| Save | `USaveGame` + `UGameplayStatics::SaveGameToSlot/LoadGameFromSlot` (slot = file trên disk, đã atomic-ish); GameInstance giữ session state |
| RNG gameplay | `FRandomStream` với `Initialize(Seed)` — KHÔNG `FMath::Rand()` global cho gameplay |
| Object pool | `UObject` pooling thủ công (Activate/Deactivate) hoặc plugin (Juno, Unreal's built-in niagara pool) |
| UI | UMG Widget + CommonUI (console-style nav); HUD tách Widget riêng |
| Audio | Sound Classes + Sound Mix + MetaSounds; `USoundBase` concurrency settings |
| Level | Level streaming (`LoadStreamLevel`/`UNetConnection`); World Partition cho open world |
| Netcode | **server authoritative mặc định**: `AActor::Role/RemoteRole`, RPC `_Server/_Client/_Multicast`, GameMode chỉ chạy trên server |
| Data | DataTable/DataAsset (PrimaryDataAsset) cho balance; GameFeatures cho modular content |
| GAS | Gameplay Ability System cho skill/cooldown/buff — cân nhắc cho RPG/action |
| Build mobile | Android: Gradle + SDK/NDK packaging; iOS: Xcode + signing; Vulkan/ASTC textures |

## Web game (JS/TS)

| Việc | Pattern chuẩn |
|---|---|
| Loop | `requestAnimationFrame` + fixed timestep accumulator tự viết |
| Engine nhẹ | Phaser/PixiJS/Kaplay (2D), Three.js/Babylon (3D) |
| Input | pointer/keyboard events → action map tự viết; Gamepad API |
| Save | `localStorage` (nhỏ) / `IndexedDB` (lớn, async — idb-keyval...) |
| RNG gameplay | mulberry32/sfc32 seeded tự viết (5 dòng) |
| Object pool | mảng object tái sử dụng |
| UI | DOM/CSS cho menu; canvas cho HUD nếu cần |
| Audio | WebAudio API + GainNode buses; `resume()` sau gesture |
| Netcode | WebSocket/WebTransport; Colyseus cho state sync |

## Rust (Bevy...) / MonoGame / khác

- **Bevy**: ECS native — `Query`, `Component`, `System`, `Res`/`ResMut`;
  fixed timestep qua `Time<Fixed>` + `FixedUpdate` schedule; save qua
  serde + file ( Atomic write: `tempfile` + `persist`); RNG gameplay dùng
  `rand`/`rand_chacha` với `SeedableRng` — KHÔNG `rand::random()` trong sim;
  assets qua `AssetServer` + states (`OnEnter/Update/OnExit`).
- **MonoGame**: `Game.Update/Draw` loop tự viết (fixed timestep tự implement);
  content pipeline (Content Manager); cross-platform console-friendly;
  save qua `TitleContainer`/file IO tự viết — phải tự lo version+atomic.
- **Custom/khác**: agent PHẢI hỏi user convention trước — không giả định.

## Mobile native & engine nhỏ

| Engine | Loop | Save | RNG gameplay | Ghi chú |
|---|---|---|---|---|
| **.NET MAUI / Xamarin** | `GameLoop`/`Draw` callback hoặc `DispatcherTimer` | `Preferences` (nhỏ) / file trong `FileSystem.AppDataDirectory` | `System.Random(seed)` — khởi tạo 1 lần, truyền xuống | shared C# codebase iOS+Android |
| **Flutter (Flame)** | Flame `Game` + `UpdateCallback`/`FixedResolutionGame` | `shared_preferences` (nhỏ) / `path_provider`+file | `math.Random(seed)` inject vào game class | widget tree cho menu, Flame cho gameplay |
| **Defold** | `_process(delta)`/`_physics_process(delta)` giống Godot | `sys.save`/`sys.load` (có version trong save table) | `math.randomseed(n)` + `math.random()` | nhẹ, hot-reload, mobile-first |
| **GameMaker** | Step event (Begin Step/Step/End Step) | `ini_open`/`buffer_save`/`json_stringify` | `randomize()` 1 lần + `random(n)`; seed qua `random_set_seed` | GML visual, marketplace assets |
| **LÖVE (Lua)** | `love.update(dt)`/`love.draw` | `love.filesystem` + `serde`/`binser` | `math.randomseed(os.time())` + `math.random` — cần wrapper seedable cho replay | prototyping nhanh |
| **Cocos2d-x / Creator** | `update(float dt)` + scheduler | `FileUtils::getInstance()->writeStringToFile` | `std::mt19937` seeded | Creator = visual editor + JS/TS; 2d-x = native C++ |
| **pygame** | `pygame.time.Clock` + `dt` | `json`/`pickle` + file | `random.Random(seed)` instance — KHÔNG `random.random()` global trong sim | prototype/edu |
| **iOS native (Swift)** | `CADisplayLink`/`MTKView` delegate | `UserDefaults` (nhỏ) / file trong Documents + `NSKeyedArchiver` | `SystemRandomNumberGenerator` (secure) vs `SeededGenerator` cho gameplay | Metal/SpriteKit |
| **Android native (Kotlin)** | `Choreographer`/`SurfaceView` loop | `SharedPreferences` (nhỏ) / file trong `filesDir` | `java.util.Random(seed)` / `SecureRandom` cho security | OpenGL/Vulkan hoặc engine nhúng |

## Anti-pattern chung mọi engine

- Tự viết lại thứ engine đã có (physics, save, UI framework, netcode).
- `Update`/`_process` chứa gameplay timing-sensitive → dùng fixed step.
- Serialize toàn bộ object graph → chỉ serialize DTO/data cần lưu.
