# PAN-GAMING Rules Index

Mỗi rule là một lớp chuẩn game development cụ thể. Format: mô tả + pattern +
mức độ + cách sửa. Script trong `scripts/` là implementation deterministic;
file này là "rule" mà LLM đọc khi cần phán đoán ngữ cảnh.

## G01 — PLATFORM-DETECT (block)
Không viết code game khi chưa biết engine + platform đích. Chạy
`platform-detect.sh` hoặc suy từ project files (project.godot, ProjectSettings,
.uproject, package.json + phaser/pixi/three...). Nếu ambiguous → hỏi user,
không mặc định "kiểu Unity mobile".
Script: `platform-detect.sh`. Fix: đọc `references/platform-matrix.md`.

## G02 — ENGINE-IDIOM (block sai engine / warn cross-engine)
Dùng pattern chuẩn của engine đích:
- Unity → GameObject/Component, Update/FixedUpdate, ScriptableObject,
  Addressables/Resources, URP/HDRP.
- Godot → Node/Scene tree, _process/_physics_process, signals, Resources,
  autoload singleton.
- Unreal → Actor/Component, UPROPERTY/UFUNCTION, GameMode/GameState,
  Blueprints vs C++ ranh giới.
- Web → game loop rAF + fixed timestep tự viết, entity đơn giản, không
  giả lập ECS nặng trên mobile browser.
Cấm bê kiến trúc engine này sang engine khác (ECS Unity DOTS ≠ Godot node).
Ref: `references/platform-matrix.md`, `architecture.md`.

## G03 — DETERMINISM-SIM (block với gameplay quyết định / warn còn lại)
Simulation phải deterministic khi cần replay/netcode: RNG gameplay dùng
seeded RNG (không `Math.random()`/`rand()` global); không phụ thuộc thứ tự
 duyệt entity không ổn định; float accumulation theo thứ tự cố định.
Physics/logic quyết định kết quả phải chạy cùng tần suất (FixedUpdate/
_physics_process) hoặc delta-time chuẩn hóa.
Script: `game-lint.sh` flag `Math.random|rand()` trong file gameplay;
`determinism-check.sh` flag wall-clock + unordered-iter + RNG trong file
sim/netcode. Fix: `references/game-loop.md`, `game-security.md`,
`references/determinism.md`.

## G04 — SAVE-INTEGRITY (block thiếu version/validate / warn thiếu atomic)
Mọi save/load phải: (1) có version field + migration path, (2) ghi atomic
(write tmp → rename/fsync), (3) validate schema khi load + fallback an toàn,
(4) không corrupt khi crash giữa chừng, (5) backup trước ghi đè bản quan
trọng. Không serialize object trực tiếp engine-private.
Script: `save-audit.sh`. Fix: `references/save-storage.md`.

## G05 — CLIENT-TRUST (block)
Client chỉ là "màn hình + input". Mọi thứ có giá trị (currency, item,
unlock, score, damage) phải được server authoritative validate khi có
netcode. Không nhúng API key/secret vào client build/asset; không tin dữ
liệu từ server response mà không validate; không "che" anti-cheat bằng
obfuscation thay cho server check.
Ref: `references/game-security.md`, `networking.md` + pan-security rules.

## G06 — PERF-BUDGET (block vượt budget rõ rệt / warn sát ngưỡng)
Frame budget theo platform: mobile tầm trung 60fps (~16ms, gameplay ≤11ms),
low-end/web mobile 30fps chấp nhận được; desktop 60–144fps. Cấm alloc GC
trong hot loop (Update/_process): `new`/List.Add không kiểm soát,
string concat mỗi frame, LINQ trong Update, GetComponent lặp.
Object pooling bắt buộc cho spawn/despawn tần suất cao (bullet, particle,
enemy wave). Texture/audio/mesh theo budget platform.
Script: `game-lint.sh`. Fix: `references/performance.md`.

## G07 — INPUT-ABSTRACTION (warn thiếu / block hardcode platform-specific)
Gameplay code nhận input qua action/intent layer (Unity Input System actions,
Godot InputMap, custom action map web). Cấm rải `Input.GetKey`/`isKeyDown`/
touch event/gamepad button trong gameplay class — phải qua abstraction để
rebind + đổi device không viết lại logic. Phải có: keyboard/mouse, touch
(on-screen nếu mobile), gamepad (deadzone + remap UI).
Fix: `references/input.md`.

## G08 — STATE-MACHINE-CLEAR (warn)
Game/entity state qua state machine hoặc enum tường minh
(Idle/Move/Attack/Hit/Dead...). Cấm boolean chồng chéo điều khiển state
(`isJumping && isAttacking && isDead` cùng true); pause phải pause thật
simulation (timeScale/_process mode) chứ không chỉ ẩn UI; scene transition
phải có loading state.
Fix: `references/architecture.md`.

## G09 — ASSET-PIPELINE (warn)
Asset đi qua đúng pipeline engine: import settings đúng platform
(compression, max size, POT khi cần), atlas hóa sprite/UI lặp, LOD mesh cho
3D, audio format/bitrate theo platform (mobile: compressed, không WAV lớn).
Không commit binary khổng lồ không nén; không load asset sync trong
frame đầu; addressable/bundle cho nội dung lớn.
Fix: `references/performance.md`, `platform-matrix.md`.

## G10 — UI-IN-GAME (warn)
HUD/menu in-game theo engine convention (UGUI/UI Toolkit, Godot Control,
Unreal UMG/Slate, DOM canvas web) + safe area platform (notch, home
indicator, status bar). Mọi state phải có UI: loading, empty, error,
offline, permission-denied (microphone/camera trên mobile). Text UI phải
i18n-ready (không hardcode chuỗi). Pause/settings/rebinding accessible.
Ref: `references/ui-game.md` + pan-uiux cho menu phức tạp.

## G11 — AUDIO-DISCIPLINE (warn)
Audio qua mixer/bus (Unity AudioMixer, Godot bus layout, Web Audio
GainNode): SFX vs music vs UI tách bus, volume theo setting player, spatial
(audio 3D) chỉ khi gameplay cần định vị; mobile → compressed format +
streaming nhạc, không decode WAV lớn trong RAM; respect silent switch/
Do Not Disturb khi platform có.
Fix: `references/audio.md`.

## G12 — NETCODE-AUTHORITY (block sai mô hình / warn thiếu)
Multiplayer: server/client authoritative rõ ràng — client predict movement,
server reconcile; input gửi theo tick đáng tin; không game logic quan trọng
trong render frame; lag compensation cho hit registration; snapshot/interpolation
đúng chuẩn engine. Không tự chế giao thức không cần thiết — dùng netcode
stack của engine (Netcode for GameObjects, Godot high-level multiplayer,
Unreal replication) trước.
Script: `game-lint.sh` flag `CLIENT-AUTH-RESULT?` khi client tự gửi
match_over/winner/result; `determinism-check.sh` flag wall-clock +
unseeded RNG trong file netcode/sim.
Fix: `references/networking.md`.
