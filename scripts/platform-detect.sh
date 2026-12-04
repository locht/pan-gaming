#!/usr/bin/env bash
# pan-gaming: platform-detect.sh — detect engine + platform của project game
# Usage: platform-detect.sh <thư-mục-project>
# Exit: 0 = detect được; 2 = không nhận diện (in hướng dẫn thủ công)
set -u

TARGET="${1:-.}"
[ $# -eq 0 ] && { echo "Usage: $0 <project-dir>" >&2; exit 2; }
[ -d "$TARGET" ] || { echo "❌ Không phải thư mục: $TARGET" >&2; exit 2; }

cd "$TARGET" || exit 2

echo "=== PAN-GAMING platform-detect ==="
echo "Project: $(pwd)"
echo ""

FOUND=0
note() { echo "  → $1"; }

# ---------- Engine detection ----------
if [ -f project.godot ] || ls *.godot >/dev/null 2>&1 || { [ -d scenes ] && ls scenes/*.tscn >/dev/null 2>&1; }; then
  echo "🎮 Engine: GODOT"
  FOUND=1
  if [ -f project.godot ]; then
    MAIN=$(grep -E 'run/main_scene|config/features' project.godot 2>/dev/null | head -3)
    [ -n "$MAIN" ] && echo "$MAIN" | sed 's/^/     /'
  fi
  # export presets → platforms
  if [ -f export_presets.cfg ]; then
    PLATS=$(grep -oE 'name="[^"]+"' export_presets.cfg | head -10 | tr '\n' ' ')
    echo "  Platforms (export presets): $PLATS"
  fi
  # renderer hint
  if grep -q 'renderer/rendering_method.*gl_compatibility' project.godot 2>/dev/null; then
    note "Renderer: Compatibility (low-end/mobile friendly)"
  elif grep -q 'renderer/rendering_method.*mobile' project.godot 2>/dev/null; then
    note "Renderer: Mobile"
  else
    note "Renderer: Forward+ (default desktop)"
  fi
  note "Script: GDScript (.gd) / C# (.cs) — check *.csproj hoặc .godot/mono"
  note "Save path: user:// → %APPDATA%/Godot/app_userdata/<name> (Win), ~/Library/Application Support/Godot/app_userdata (macOS)"
  note "Reference: platform-matrix.md → Godot; game-loop.md → _physics_process/_process"
fi

if [ -f ProjectSettings/ProjectVersion.txt ] || [ -f Assets ] || { [ -f Packages/manifest.json ] && grep -q 'com.unity' Packages/manifest.json 2>/dev/null; }; then
  [ $FOUND -eq 0 ] && echo "🎮 Engine: UNITY" || echo ""
  FOUND=1
  VER=$(cat ProjectSettings/ProjectVersion.txt 2>/dev/null | head -1)
  [ -n "$VER" ] && echo "  $VER"
  # build target hints
  if ls Build* build* >/dev/null 2>&1; then
    note "Có thư mục Build → kiểm tra target trong Build Settings"
  fi
  # packages
  if [ -f Packages/manifest.json ]; then
    for pkg in com.unity.inputsystem com.unity.netcode com.unity.addressables com.unity.render-pipelines.universal com.unity.render-pipelines.high-definition; do
      grep -q "\"$pkg\"" Packages/manifest.json 2>/dev/null && note "Package: $pkg"
    done
  fi
  # render pipeline hint
  if [ -d Assets/Settings ] && ls Assets/Settings/*URP* Assets/Settings/*Universal* >/dev/null 2>&1; then
    note "Render pipeline: URP (khả năng cao — phù hợp mobile)"
  elif grep -rql 'HDRP' Assets/Settings Packages/manifest.json 2>/dev/null; then
    note "Render pipeline: HDRP (desktop/console — KHÔNG dùng cho mobile)"
  fi
  note "Script: C# — check Assets/**/*.cs"
  note "Save path: Application.persistentDataPath"
  note "Reference: platform-matrix.md → Unity; game-loop.md → FixedUpdate/Update"
fi

if ls *.uproject *.uplugin >/dev/null 2>&1 || [ -d Source ] && ls Source/*.Target.cs >/dev/null 2>&1; then
  echo ""
  echo "🎮 Engine: UNREAL"
  FOUND=1
  UP=$(ls *.uproject 2>/dev/null | head -1)
  [ -n "$UP" ] && note "Project: $UP"
  note "Kiến trúc: Actor/Component, GameMode/GameState, UPROPERTY/UFUNCTION"
  note "Mobile: kiểm tra UE mobile renderer + scalability settings"
  note "Reference: platform-matrix.md → Unreal"
fi

# ---------- Web game frameworks ----------
if [ -f package.json ]; then
  PKGS=$(grep -oE '"(phaser|pixi\.js|three|babylonjs|kaboom|matter-js|planck|excalibur|melonjs|impact|react-three-fiber|@react-three/fiber|playcanvas|cannon|ammo)"' package.json 2>/dev/null | tr -d '"' | tr '\n' ' ')
  if [ -n "$PKGS" ]; then
    echo ""
    echo "🌐 Web game framework(s): $PKGS"
    FOUND=1
    note "Loop: tự viết rAF + fixed timestep (xem references/game-loop.md)"
    note "Nếu target mobile browser: budget 30fps, texture nhỏ, không thread"
  fi
  # Godot/Unity web export markers
  if ls *.pck *.wasm *.data.br >/dev/null 2>&1; then
    note "Có file export web (.pck/.wasm/.data) — game export sẵn"
  fi
fi

# ---------- Rust ----------
if [ -f Cargo.toml ] && grep -qE 'bevy|macroquad|ggez|macroquad|pixels|fyrox' Cargo.toml 2>/dev/null; then
  echo ""
  echo "🦀 Rust game: $(grep -oE 'bevy|macroquad|ggez|pixels|fyrox' Cargo.toml | head -1)"
  FOUND=1
fi

# ---------- MonoGame / .NET ----------
if ls *.sln >/dev/null 2>&1 && grep -rql 'MonoGame' --include='*.csproj' . 2>/dev/null; then
  echo ""
  echo "🎯 MonoGame (.NET)"
  FOUND=1
fi

# ---------- .NET MAUI / Xamarin ----------
if find . -maxdepth 3 -name "*.csproj" 2>/dev/null | head -5 | xargs grep -liE 'UseMaui|net[0-9.]+-(android|ios|windows|macos)|Xamarin' 2>/dev/null | head -1 | grep -q .; then
  echo ""
  echo "📱 .NET MAUI / Xamarin (cross-platform mobile/desktop)"
  FOUND=1
  note "Game thường dùng SkiaSharp/MonoGame-in-MAUI hoặc native views"
fi

# ---------- Cocos2d-x / Cocos Creator ----------
if [ -d cocos2d ] || [ -d CocosStudio ] || ls *.fire >/dev/null 2>&1 || grep -rlq 'cocos2d' CMakeLists.txt 2>/dev/null; then
  echo ""
  echo "🍊 Cocos2d-x / Cocos Creator"
  FOUND=1
  [ -d assets ] && ls assets/*.fire >/dev/null 2>&1 && note "Cocos Creator (.fire scene)"
  note "C++ native — performance tốt mobile, ecosystem nhỏ hơn Unity/Godot"
fi

# ---------- Defold ----------
if [ -f game.project ] || ls *.collection >/dev/null 2>&1 || [ -f input/game.input_binding ]; then
  echo ""
  echo "🧩 Defold (King)"
  FOUND=1
  note "Lua scripts; scenes=.collection; nhẹ, mobile-first, free"
  note "Save: sys.save/sys.load; RenderCam cho camera"
fi

# ---------- GameMaker ----------
if ls *.yyp >/dev/null 2>&1 || find . -maxdepth 2 -name "options" -type d 2>/dev/null | head -1 | grep -q .; then
  echo ""
  echo "🎮 GameMaker Studio"
  FOUND=1
  note "GML visual + code; export đa nền tảng qua Opera/GM runtime"
fi

# ---------- LÖVE (Love2D) ----------
if [ -f conf.lua ] && [ -f main.lua ]; then
  echo ""
  echo "❤️  LÖVE / Love2D (Lua)"
  FOUND=1
  note "Framework Lua siêu nhẹ — game 2D jam/prototype, desktop+mobile export"
fi

# ---------- Pygame / Python game ----------
if find . -maxdepth 3 -name "*.py" 2>/dev/null | head -10 | xargs grep -liE 'import pygame|import arcade|import pyglet' 2>/dev/null | head -1 | grep -q .; then
  echo ""
  echo "🐍 Python game (pygame/arcade/pyglet)"
  FOUND=1
  note "Prototype/education; PyInstaller/Nuitka để ship; mobile qua Kivy/BeeWare nếu cần"
fi

# ---------- Mobile native ----------
if ls *.xcodeproj *.xcworkspace Package.swift >/dev/null 2>&1; then
  if grep -rql 'SpriteKit\|SceneKit\|Metal\|GameplayKit' --include='*.swift' . 2>/dev/null; then
    echo ""
    echo "📱 iOS native game (Swift + SpriteKit/SceneKit/Metal)"
    FOUND=1
    note "Performance: 60fps target, thermal-aware"
  fi
fi
if [ -f build.gradle ] || [ -f build.gradle.kts ]; then
  if grep -rql 'libgdx\|gdx' build.gradle* settings.gradle* 2>/dev/null; then
    echo ""
    echo "🤖 Android native game (libGDX)"
    FOUND=1
  fi
fi

# ---------- Flutter ----------
if [ -f pubspec.yaml ] && grep -qE 'flame|godot|unity|games' pubspec.yaml 2>/dev/null; then
  echo ""
  echo "📱 Flutter game ($(grep -oE 'flame|godot|unity' pubspec.yaml | head -1))"
  FOUND=1
fi

# ---------- Platform hints from files ----------
echo ""
echo "--- Platform hints ---"
HINTS=0
[ -d ios ] && { echo "  📱 Thư mục ios/ → target iOS"; HINTS=1; }
[ -d android ] && { echo "  🤖 Thư mục android/ → target Android"; HINTS=1; }
[ -d macos ] && { echo "  💻 Thư mục macos/ → target macOS"; HINTS=1; }
[ -d windows ] && { echo "  🪟 Thư mục windows/ → target Windows"; HINTS=1; }
[ -d linux ] && { echo "  🐧 Thư mục linux/ → target Linux"; HINTS=1; }
[ -d web ] && { echo "  🌐 Thư mục web/ → target Web"; HINTS=1; }
ls capacitor.config.* >/dev/null 2>&1 && { echo "  📱 Capacitor → wrap web game thành mobile"; HINTS=1; }
grep -q '"type".*module' package.json 2>/dev/null && [ -f index.html ] && { echo "  🌐 index.html + package.json → web game"; HINTS=1; }
[ $HINTS -eq 0 ] && echo "  (không thấy hint platform cụ thể — hỏi user target)"

echo ""
if [ $FOUND -eq 0 ]; then
  echo "❓ Không detect được engine quen thuộc."
  echo "   Cho agent biết: engine gì (Unity/Godot/Unreal/web/khác),"
  echo "   target platform gì (mobile/desktop/web/console), rồi đọc"
  echo "   references/platform-matrix.md để chọn pattern."
  exit 2
fi

echo "=== Kết luận ==="
echo "1. Đọc references/platform-matrix.md → chọn architecture/convention"
echo "2. Đọc references/game-loop.md → đúng fixed timestep + pause"
echo "3. Đọc references/save-storage.md → nếu có save"
echo "4. Chạy tiếp: game-lint.sh, save-audit.sh trên code"
exit 0
