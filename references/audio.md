# Audio — pan-gaming

## Phân lớp audio

Mọi game cần tách bus/nhóm: **Music / SFX / UI / Ambient / Voice**. Mỗi
bus có volume riêng trong settings player.

- Unity: `AudioMixer` groups.
- Godot: bus layout (`Master → Music/SFX/UI`) + `AudioStreamPlayer`.
- Web: `GainNode` per bus → `AudioContext.destination`.
- Unreal: Sound Classes + Mix.

## Nhạc vs SFX

| Loại | Xử lý |
|---|---|
| Music | stream (không load hết RAM), loop liền mạch, crossfade giữa track, ducking khi SFX thoại quan trọng |
| SFX ngắn | decompress-on-load OK; pool AudioSource/player — không tạo mới mỗi phát |
| SFX lặp (engine, ambient) | 1 instance loop, không spawn nhiều |
| UI sound | rất ngắn, volume thấp hơn SFX gameplay |

## Spatial audio

- 3D positional chỉ khi gameplay cần định vị (nghe hướng địch, khoảng
  cách). Top-down 2D nhìn từ trên → stereo pan đủ, đừng over-engineer.
- Unity: AudioSource spatialBlend; Godot: `AudioStreamPlayer2D/3D`;
  Web: `PannerNode` (HRTF nếu muốn).
- Khoảng cách cắt (max distance) + rolloff tự nhiên — âm thanh không
  nên "tắt đột ngột" ở xa.

## Settings player phải có

- Master / Music / SFX volume riêng.
- Mute nhanh (platform convention: mobile hardware button, desktop
  phím, console options).
- Respect OS: iOS silent switch, Android Do Not Disturb/interruption
  mode — không phát nhạc khi user đang gọi.

## Performance & format

- Nén: `.ogg` (license-free) / `.mp3` phổ biến; `.wav` chỉ cho SFX rất
  ngắn cần latency thấp — WAV lớn trong RAM là lỗi.
- Mobile: stream nhạc từ file, không decode WAV 5 phút vào RAM.
- Preload SFX sắp dùng (loadout screen) để không hitch khi combat.
- Web: AudioContext phải `resume()` sau user gesture (autoplay policy) —
  handle "click to enable audio" lần đầu.

## Game feel

- Hit confirm có tiếng riêng (nhỏ, sắc) — feedback âm thanh quan trọng
  ngang visual.
- Footstep/ambience theo bề mặt nếu làm — polish lớn.
- Ducking: nhạc tự nhỏ khi dialogue/VO phát.
- Tránh audio clipping: limiter trên master bus.

## Anti-pattern

```text
❌ new AudioSource() mỗi phát SFX         // alloc + GC spike
❌ load file nhạc .wav 10 phút vào RAM     // memory mobile chết
❌ âm thanh chỉ stereo cho game 3D FPS     // mất định vị
❌ không có volume setting                // bắt buộc có
❌ ignore OS silent/DND                   // UX tệ + store reject risk
```
