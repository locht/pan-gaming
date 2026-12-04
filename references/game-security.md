# Game Security — pan-gaming

## Client trust boundary — nguyên tắc số 1

**Mọi thứ chạy trên client đều do attacker kiểm soát.** Save file, memory,
network packet, binary — modder đọc/sửa được. Do đó:

| Có giá trị | Xử lý đúng |
|---|---|
| Currency, item, unlock, skin | Server authoritative — client chỉ request, server validate + ghi |
| Score/leaderboard | Server tính hoặc verify; client submit chỉ là claim |
| Damage trong PvP | Server hit-reg (lag compensation), client chỉ predict hiển thị |
| Anti-cheat | Raise the bar (obfuscation, integrity check) — KHÔNG BAO GIỜ claim "unhackable" |
| Save single-player | Checksum + version + validate; chấp nhận modder giỏi vẫn cheat được |

## RNG — cấm RNG không kiểm soát trong gameplay

- `Math.random()`, `rand()`, `Random()` mặc định = **không seed được,
  không replay được, không sync netcode được**.
- Gameplay RNG (loot drop, crit, spawn, AI) → **seeded RNG**:
  - Unity: `UnityEngine.Random.InitState(seed)` hoặc `System.Random(seed)`
  - Godot: `RandomNumberGenerator` với `seed = `
  - JS: mulberry32 / seeded PRNG tự viết hoặc lib nhỏ
- Lưu seed trong save → replay/replay-verify được, debug deterministic.
- RNG **bảo mật** (token, khóa) → CSPRNG (`crypto.getRandomValues`,
  `System.Security.Cryptography`) — TUYỆT ĐỐI không dùng gameplay RNG.
  (pan-security rule 8 cũng cấm `Math.random()` làm RNG bảo mật.)

## Secret trong client — cấm

- API key, secret, endpoint nội bộ nhạy cảm → KHÔNG nhúng trong client
  build/asset/data file. Client cần gọi service → qua backend proxy.
- Firebase/Supabase key public-by-design thì OK (đã restrict bằng rules);
  private key/service account → tuyệt đối không.
- Obfuscation (IL2CPP, code strip, string encrypt) = làm chậm attacker,
  không phải bảo mật. Đừng đầu tư quá mức vào obfuscation thay vì server
  validation đúng chỗ.

## Network security

- Luôn TLS; pin cert nếu game competitive nhạy cảm.
- Validate mọi message từ server: size limit, schema, rate limit —
  server cũng có thể bị giả mạo trong test, đừng tin mù.
- Không gửi dữ liệu thừa (device fingerprint đầy đủ, IP...) — privacy.
- Anti-DDoS ở tầng infra, không phải code game.

## Save tampering (single-player)

- Checksum đơn giản (FNV/xxhash) chống casual edit; signature HMAC với
  key obfuscate chống hơn một chút — cả hai đều phá được bởi người kiên
  trì. Chấp nhận: single-player cheat là vấn đề của player, không phải
  của bạn — đừng phá trải nghiệm legit bằng anti-cheat quá gắt.

## Telemetry/analytics — cẩn thận

- Không gửi PII, không gửi nội dung chat/text người chơi tạo ra.
- Opt-out được, tuân thủ COPPA/GDPR khi có trẻ em.
- Endpoint telemetry cũng là attack surface — validate phía server.

## Asset/download security

- Asset bundle/mod tải về: verify hash/chữ ký trước khi load.
- Không `eval`/deserialize arbitrary từ network (Unity
  `BinaryFormatter` nguy hiểm — tránh; Godot `var_to_bytes` an toàn hơn
  nhưng vẫn validate).
- URL trong config/data → validate scheme https, không javascript:.

## Checklist nhanh trước release

- [ ] Không secret nào trong build (chạy pan-security `secret-scan.sh` trên repo)
- [ ] Mọi giá trị kinh tế qua server
- [ ] RNG gameplay seeded + lưu seed
- [ ] Save có version + checksum + backup
- [ ] Network message validate 2 chiều
- [ ] TLS + không PII trong telemetry
