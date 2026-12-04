# Architecture — pan-gaming

## Chọn mô hình nào?

| Quy mô game | Gợi ý |
|---|---|
| Prototype/nhỏ (< vài chục entity) | OOP đơn giản + state machine — đừng over-engineer |
| Vừa (hàng trăm entity, nhiều hệ thống) | Component-based (Unity MonoBehaviour, Godot node) + service locator/autoload |
| Lớn (hàng nghìn entity, sim nặng) | ECS/DOTS (Unity), Bevy ECS, hoặc data-oriented tự viết |
| MMO | server-authoritative + client prediction, xem `networking.md` |

**Quy tắc vàng:** dùng kiến trúc **chuẩn của engine** trước. Tự viết ECS
khi engine đã có component system = tự tạo bug. Chỉ custom khi có lý do
rõ (sim deterministic cho replay, học thuật, porting).

## State machine cho entity

Entity có state phải đi qua machine tường minh, không boolean chồng chéo:

```text
Enemy: Idle → Patrol → Chase → Attack → (Hit) → Dead
Player: Idle → Move → Jump/Fall → Attack → (Hit) → Dead → Respawn
```

- Unity: enum + switch, hoặc package state machine ( nhưng cân nhắc dep).
- Godot: `AnimationTree` state machine cho animation + code enum cho logic.
- Web: class nhỏ `setState()` + map handler.

Cấm: `isJumping && isAttacking && isDead` — nếu thấy 3 boolean cùng điều
khiển 1 entity → refactor thành state machine (rule G08).

## Data-driven design

Nội dung game (level, enemy stats, item, quest) nên tách khỏi code:

- **Bảng dữ liệu** (JSON/YAML/CSV/ScriptableObject/Godot Resource) thay vì
  hardcode `if enemyType == 3` rải rác.
- **ScriptableObject/Resource** = "data asset" chuẩn Unity/Godot — tận
  dụng inspector, version control text (JSON/Resource text).
- Balance number (damage, speed, spawn rate) → config file, KHÔNG hardcode
  trong code logic — designer/agent chỉnh được mà không sửa code.

## Singleton/autoload — dùng tiết chế

- Unity: tránh `FindObjectOfType` mỗi frame; cache reference hoặc dùng
  service registry; singleton pattern chỉ cho manager thật sự global
  (GameManager, AudioManager) — lạm dụng = coupling khó test.
- Godot: `autoload` cho service global (đúng convention); node tìm node
  qua group/signal thay vì giữ reference chéo lung tung.
- Web: module ES + dependency injection đơn giản; không `window.game =`
  khắp nơi.

## Scene/level management

- Load scene/level **async** khi có thể — không block frame (loading
  screen + progress). Unity `SceneManager.LoadSceneAsync`, Godot
  `ResourceLoader.load_threaded_request`, web dynamic import.
- Scene transition phải có state rõ: `Loading → Ready → Playing`.
- Unload scene cũ giải phóng memory đúng cách (Godot `queue_free`, Unity
  `Resources.UnloadUnusedAssets` khi cần — cẩn thận cost).

## Cấu trúc thư mục gợi ý

```text
/assets        — art, audio, data (theo pipeline engine)
/scripts|src   — code gameplay
  /core        — game loop, state, event bus
  /entities    — player, enemy, npc
  /systems     — combat, inventory, quest
  /ui          — HUD, menu
  /net         — networking (nếu có)
  /save        — save/load
/data          — config JSON/YAML/ScriptableObject
```

Điều chỉnh theo convention engine — Godot ưu tiên `scenes/` + `scripts/`
theo node; Unity theo `Scripts/` + `ScriptableObjects/` + `Prefabs/`.
