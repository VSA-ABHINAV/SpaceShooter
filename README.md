# SPACE-SHOOTER!! 🚀

[![Godot Engine](https://img.shields.io/badge/Godot-v4.7.2--stable-blue?logo=godotengine&logoColor=white)](https://godotengine.org)
[![Platform Support](https://img.shields.io/badge/Platforms-Windows%20%7C%20Linux%20%7C%20macOS%20%7C%20Web%20%7C%20Android-green)](https://github.com/VSA-ABHINAV/SpaceShooter/releases)
[![Milestones](https://img.shields.io/badge/Milestones-0%20through%2010%20COMPLETE-brightgreen)](docs/PROCESS_STATUS.md)
[![License](https://img.shields.io/badge/License-MIT%20%2F%20CC0-orange)](#credits--assets)

**SPACE-SHOOTER!!** is a 2D top-down neon sci-fi endless survival roguelite built with Godot 4.7.2. Pilot your starfighter through an infinite procedurally generated cosmos, harvest XP from enemy fleets, unlock modular weapons and overclocks, and survive periodic encounters with screen-filling bosses!

---

## 🎮 Play & Download

### 🌐 Play in Your Browser (Instant — No Installation!)
Play the game directly in any modern desktop or mobile browser (Chrome, Firefox, Safari, Edge):
👉 **[Play SPACE-SHOOTER!! Online](https://vsa-abhinav.github.io/SpaceShooter/)**

> **Mobile Note:** On iOS or Android devices, the game automatically switches to on-screen virtual joystick and touch-safe controls!

### 📦 Standalone Downloads (Any Platform & System)
Pre-packaged standalone builds are available on the [**Releases Page**](https://github.com/VSA-ABHINAV/SpaceShooter/releases/latest):

| Platform | Package | Architecture | Requirements |
|---|---|---|---|
| **Windows Desktop** | `SpaceShooter-Windows-x86_64.zip` | 64-bit x86 | Windows 10/11 |
| **Linux Desktop** | `SpaceShooter-Linux-x86_64.zip` | 64-bit x86 | Modern Linux (GLIBC 2.31+) |
| **macOS** | `SpaceShooter-macOS.zip` | Universal (Apple Silicon + Intel) | macOS 10.15+ |
| **Web** | `SpaceShooter-Web.zip` | WebAssembly / WebGL2 | Any web server or local HTTP |
| **Android Mobile** | `SpaceShooter-Android.apk` | ARM64 / ARMv7 | Android 8.0+ |

---

## 🕹️ Controls

SPACE-SHOOTER!! supports seamless platform-agnostic input across desktop keyboards, mice, and mobile touchscreens:

### Desktop (Keyboard & Mouse)
- **Flight Movement**: `W`, `A`, `S`, `D` or `Arrow Keys` (normalized diagonal speeds)
- **Target Selection**: Left-Click on an enemy to focus all weapons on it
- **Clear Focus**: Left-Click in empty space to resume automatic nearest-target acquisition
- **Cycle Weapon Mode**: `Tab` (toggles between unlocked Rapid Laser and Spread Shot)
- **Pause Menu**: `ESC` (pauses game loop, power-ups, spawner, and telemetry)
- **Level-Up Cards**: `1`, `2`, `3` or Left-Click card buttons
- **Game Over Flow**: `Enter` or Left-Click to reveal run statistics

### Mobile (Touchscreens & Tablets)
- **Virtual Joystick**: Drag anywhere in the bottom-left screen zone to steer
- **Focus Tap**: Tap any enemy to lock onto it with corner-bracket reticle
- **Clear Focus**: Tap empty space to return to automatic targeting
- **Touch Pause**: Dedicated `||` pause button in the top-right display safe area (≥48×48 px)
- **Responsive UI**: Automatically handles notch / display safe areas via `DisplayServer.get_display_safe_area()`

---

## ⚡ Core Features & Systems

### 1. Weapon Evolution & Attack Modes
- **Basic Laser**: Starting twin-bolt emerald laser with compounding player-level damage scaling.
- **Rapid Laser**: High-cadence pulse cannon (15→27 base damage, 0.25s cadence).
- **Spread Shot**: 3-way to 5-way conical spread (14→24 base damage per projectile).
- **Combined Mode**: Merge Rapid and Spread into an omni-firing battery dealing 60% component damage.
- **Weapon Overclock**: Repeatable +5% attack damage card (stacks up to 5 times for +25% additive damage across all modes).
- **Meteor Line-of-Sight Gating**: Raycast corridor validation ensures shots never clip through floating meteors; weapons hold fire and focus reticles dim when obstructed.

### 2. Diverse Enemy Faction
All enemy variants follow strict neon faction palettes (never player emerald green):
- 🔸 **Chaser** (Orange-Red): Direct intercept pursuit ship (105 px/s).
- 🟡 **Swarm** (Yellow): Fast, agile group formations that scale with player survival.
- 🔵 **Shooter** (Cyan-Blue): Tactical standoff craft maintaining range and firing energy bolts with LOS gating.
- 🟣 **Tank** (Magenta-Purple): Armored behemoth (160 HP, 55 px/s, 20 contact damage).
- 🔴 **Boss Battles**: Screen-filling mothership triggering every 5 difficulty tiers (1,500 base HP, pursuit mode, 400 px/s telegraphed charge, 12-bolt 360° radial barrage, and 4-power-up ring drop upon defeat).

### 3. Infinite Procedural Cosmos
- Chunk-based infinite world (1024×1024 px chunks, 50 px/meter scaling) with 5×5 chunk active streaming grid.
- Procedural obstacle placement with hash determinism and 250 px safe initial spawn buffer.
- Parallax starfields and subtle vignette bloom.

### 4. Audio & Visual Polish
- **3-Bus Audio Layout**: `Master`, `Music`, and `SFX` buses with independent sliders in the Settings menu.
- **Original CC0 Soundtracks**: Seamless looping ambient synth themes (`menu_theme.ogg` and `gameplay_theme.ogg`) with dynamic crossfades.
- **Pooled VFX**: 32-emitter particle pool for explosion bursts, impact sparks, and thruster trails.
- **Camera-Only Shake**: Trauma-based screen shake applied strictly to `Camera2D` (player physics and UI are never displaced); includes a `Reduced Motion` accessibility toggle.

### 5. Run Persistence & Local Records
- Atomic single-slot storage in `user://save.json` with corrupt-safe fallback.
- Tracks High Score, Longest Survival Time, Most Kills, and Longest Distance with strict-greater tie breaking.
- Hidden difficulty invariant: exact difficulty levels remain strictly confidential throughout all menus, HUDs, and screens.

---

## 🛠️ Tech Stack & Architecture

- **Engine**: Godot Engine 4.7.2 Forward+ / OpenGL Compatibility
- **Language**: GDScript 2.0 (Strictly typed, decoupled signals, zero circular dependencies)
- **Architecture**:
  - `HealthComponent` for entity health and damage response
  - `WeaponController` managing dynamic mode equipping, cycling, and focus targeting
  - `EnemySpawnManager`, `DifficultyManager`, `ScoreManager`, `ProgressionManager`, `BossEncounterManager`
  - `AudioManager` and `VFXManager` autoload singletons
- **Verification Suite**: 10 automated test harnesses (`TestM1` through `TestM10`) with 100% pass rates across all milestones.

---

## 📄 Credits & Assets

- **Graphics & Sound Effects**: [Kenney Space Shooter Redux](https://kenney.nl/assets/space-shooter-redux) (CC0 Public Domain).
- **Music**:
  - Main Menu: *"Deep Space Array"* by Tozan (CC0).
  - Gameplay: *"Space Music: Out There"* by kripken (CC0).
- **Engine**: [Godot Engine](https://godotengine.org) (MIT License).
