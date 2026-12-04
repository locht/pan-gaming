# Game Anti-Patterns Catalog — pan-gaming

Tổng hợp "code game xấu kinh điển" để agent nhận diện nhanh. Mỗi mục:
dấu hiệu → vì sao xấu → cách sửa. Rule tương ứng trong RULES.md.

## Kiến trúc & state

**AP-01 God Object / Mega Manager**
Dấu hiệu: `GameManager`/`Game` class 2000+ dòng làm hết (player, enemy,
UI, save, audio, scene...).
Xấu: coupling toàn cục, không test được, merge conflict kinh hoàng.
Sửa: tách theo hệ thống (combat/inventory/quest/audio...), service nhỏ.
Rule: G02/G08. Ref: architecture.md.

**AP-02 Boolean spaghetti**
Dấu hiệu: `isJumping && isAttacking && !isDead && canMove` rải rác.
Xấu: state space tổ hợp không lường, bug "vừa chết vừa nhảy".
Sửa: state machine/enum tường minh.
Rule: G08.

**AP-03 Singleton lạm dụng**
Dấu hiệu: `Instance.Instance.Instance`, mọi class gọi `GameManager.I`.
Xấu: hidden dependency, không test, init order bug.
Sửa: DI đơn giản/service registry/autoload có kiểm soát (Godot autoload
là convention — dùng đúng chỗ).
Rule: G02.

## Game loop & timing

**AP-04 Frame-rate dependent gameplay**
Dấu hiệu: `position += speed * deltaTime` trong gameplay logic của engine
có FixedUpdate; hoặc không cap dt.
Xấu: game chơi nhanh trên 144Hz, entity teleport khi tab throttle.
Sửa: fixed timestep cho sim, cap dt, interpolation cho render.
Rule: G03. Ref: game-loop.md.

**AP-05 Update() làm hết**
Dấu hiệu: Update 500 dòng: input + physics + AI + UI + save + network.
Xấu: khó đọc, khó profile, frame spike.
Sửa: tách system, mỗi system 1 trách nhiệm; UI update riêng render pass.
Rule: G06/G08.

## Performance

**AP-06 Alloc trong hot loop**
Dấu hiệu: `new`, LINQ, string concat, GetComponent trong Update/_process.
Xấu: GC spike → frame drop định kỳ.
Sửa: pool + cache + struct + StringBuilder. Mục tiêu 0 alloc/frame.
Rule: G06. Script: game-lint.sh. Ref: performance.md.

**AP-07 Instantiate/Destroy spam**
Dấu hiệu: `Instantiate`/`new GameObject`/`queue_free` cho bullet/enemy
mỗi lần bắn/spawn.
Xấu: GC + scene tree churn → spike đúng lúc combat.
Sửa: object pool bắt buộc.
Rule: G06.

**AP-08 Texture/asset không budget**
Dấu hiệu: texture 4K cho icon 64px, WAV 10 phút trong RAM, không atlas.
Xấu: build phình, VRAM/RAM tràn mobile, load chậm.
Sửa: resize đúng, compress theo platform, atlas, stream audio dài.
Rule: G09. Ref: performance.md.

## Save & data

**AP-09 Save không version**
Dấu hiệu: JSON save không có `version`, update game = save cũ không đọc được.
Xấu: mất save người chơi cũ khi update.
Sửa: version + migration chain + default-fill field thiếu.
Rule: G04. Script: save-audit.sh. Ref: save-storage.md.

**AP-10 Serialize cả object graph**
Dấu hiệu: `JsonUtility.ToJson(this)` trên MonoBehaviour chứa reference
engine-private, coroutine, texture...
Xấu: save phình, corrupt, không load lại được.
Sửa: DTO riêng chỉ chứa data cần lưu.
Rule: G04.

## Security & netcode

**AP-11 Tin client tuyệt đối**
Dấu hiệu: damage/currency/item tính trên client rồi gửi kết quả.
Xấu: cheat economy/damage trivially.
Sửa: server authoritative — client predict + server validate.
Rule: G05/G12. Ref: game-security.md, networking.md.

**AP-12 Math.random() trong gameplay**
Dấu hiệu: loot/crit/spawn dùng RNG không seed.
Xấu: không replay, không netcode sync, không debug desync được.
Sửa: seeded RNG + lưu seed. (RNG bảo mật → CSPRNG, việc khác.)
Rule: G03. Scripts: game-lint.sh, determinism-check.sh.

**AP-13 Secret trong client**
Dấu hiệu: API key/service account/endpoint nội bộ hardcode trong build.
Xấu: ai decompile cũng lấy được.
Sửa: backend proxy; public-by-design key (Firebase...) phải restrict rules.
Rule: G05 + pan-security. Script: secret-scan (repo-scan gọi).

## Input & UI

**AP-14 Input hardcode platform**
Dấu hiệu: `Input.GetKey(KeyCode.Space)` rải trong gameplay; touch handler
gọi thẳng `player.Shoot()`.
Xấu: không rebind, mobile không chơi được, gamepad không hỗ trợ.
Sửa: action/intent layer thống nhất.
Rule: G07. Ref: input.md.

**AP-15 UI chỉ có happy path**
Dấu hiệu: không loading/error/offline/permission screen.
Xấu: crash/màn trắng khi mất mạng, store reject.
Sửa: state coverage đầy đủ + safe area.
Rule: G10. Ref: ui-game.md.

## Nội dung & data

**AP-16 Balance hardcode trong code**
Dấu hiệu: `if (enemyType == 3) damage = 47;` rải khắp code.
Xấu: designer không chỉnh được, balance pass = sửa code.
Sửa: data-driven (ScriptableObject/Resource/JSON config).
Rule: G02. Ref: architecture.md.

**AP-17 Text hardcode**
Dấu hiệu: chuỗi UI/thoại viết thẳng trong code.
Xấu: không dịch được, chuỗi dài vỡ layout.
Sửa: string table/localization.
Rule: G10 + pan-uiux U08.

## Cách dùng catalog này

- Agent review: đối chiếu code với danh sách dấu hiệu → map sang rule + fix.
- `game-lint.sh` đã automate một phần (AP-06, AP-07 gợi ý, AP-12, AP-13,
  AP-14, AP-02 heuristic); phần còn lại cần đọc code — đó là việc của
  `agents/gameplay-reviewer.md`.
