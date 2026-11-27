# CHANGELOG.md

All notable changes to this project will be documented in this file.

---

## v1.2.1 - Milestone 10 COMPLETE (Mobile + Polish + Rework R1–R3; User Sign-Off 2026-11-27)

### Added
- `scripts/ui/FocusReticle.gd` — Dedicated visual reticle component (`top_level = true`, `z_index = 25`) drawing 4 corner brackets around the player's active focus target in global coordinates. Renders in bright white/cyan (`Color(0.35, 0.9, 1.0, 0.95)`) when engaged in range and with clear line of sight, and automatically dims to 0.35 alpha when occluded by meteors or out of range. Invariant preserved: strictly never green!
- `scripts/tests/TestM10.gd` (Tests 9–11) — Added automated test coverage for Rework R1–R3:
  - Test 9 (R1): Upgrade pause guarantee, world node & VFXManager pausable verification, 2 queued level-ups freeze until final choice, death precedence.
  - Test 10 (R2): Weapon Overclock card appears as `LV 1/5` when `< 5`, stacks up to 5 times with +5%..+25% additive damage across all active modes (Basic, Rapid, Spread, Combined), leaves pool at 5/5, and resets cleanly to 0 on new run.
  - Test 11 (R3): Focus targeting selection, corner reticle non-green invariant, weapon focus priority over closer enemies, meteor line-of-sight gating (holds fire and dims reticle), obstacle removal re-engagement, target switching anytime, empty space click clearing, and automatic fallback to nearest enemy upon target death. Total assertions: 124/124 passed (100%).
- `scripts/main/Main.gd` (`--m10-rework-demo`) — Real Main.tscn automated verification coroutine testing R1 upgrade pause freeze, R2 Weapon Overclock card & damage scaling, and R3 focus targeting combat with meteor obstruction and target death in the real game scene.

### Changed
- `scripts/managers/VFXManager.gd` — Changed `process_mode` of `VFXManager` and all 32 pooled `CPUParticles2D` emitters to `Node.PROCESS_MODE_PAUSABLE` to guarantee world explosions and sparks freeze completely while the upgrade overlay is open (R1).
- `scripts/world/World.gd` — Guaranteed `process_mode = Node.PROCESS_MODE_PAUSABLE`. Added `_unhandled_input(event)` and `_handle_focus_click(click_pos)` supporting mouse click and screen touch focus targeting with forgiving ~40 px body radius, and empty space click clearing. Added scripted focus targeting demonstration during automated runs.
- `scripts/managers/ProgressionManager.gd` — Added `attack_power_level` (0-based, max 5, +5% additive scaling per stack). Generates "Weapon Overclock" card with level tag `LV x/5` when `< 5`, leaves pool at 5/5, and resets to 0 on new run/restart (R2). Added paused-state timer in `_process` for headless automated runs so `World` can remain pausable.
- `scripts/player/Player.gd` — Added `attack_power_level: int = 0`, `apply_attack_power_upgrade()`, and updated `apply_player_level()` to compound base player scaling with `(1.0 + 0.05 * attack_power_level)` and propagate to `WeaponController`.
- `scripts/weapons/WeaponController.gd` — Added focus target management (`set_focus_target()`, `clear_focus_target()`, `get_focus_target()`, `has_focus_target()`, `is_focus_target_engaged()`, `_on_focus_target_died()`), instantiated `FocusReticle`, and propagated `attack_power_level` to all weapon modes.
- `scripts/weapons/BasicLaser.gd`, `RapidLaser.gd`, `SpreadShot.gd` — Factored damage calculation with `(1.0 + 0.05 * attack_power_level)` additive scaling. Updated `_update_target()` to prioritize focus target with line-of-sight gating (holds fire when occluded by meteor).
- `scripts/ui/TouchControls.gd` — Added paused guard in `_process()` and called `get_viewport().set_input_as_handled()` on joystick interactions to ensure joystick movement touches do not conflict with enemy focus targeting (R3).

### Fixed
- `scripts/managers/AudioManager.gd` — Exit teardown is now clean. Added `_shutdown_audio()` (stops every music/SFX voice and releases its stream, kills the crossfade tween, clears caches), invoked from `_exit_tree`, `NOTIFICATION_PREDELETE`, and the new `shutdown_and_quit()` used by window-close requests (`auto_accept_quit` disabled) and by all `Main`/`World` quit paths, which waits two frames so the audio thread retires stopped playbacks. Added `is_playback_available()` and skipped playback on the headless Dummy driver and on throwaway `--quit-after` runs, where playbacks are never mixed and would be reported as leaked. Entity-local audio in `Player`, `Chaser`, `Shooter`, `Swarm`, `Tank`, `BasicLaser`, `RapidLaser`, `SpreadShot`, `XPOrb`, and `PowerUp` now consults that guard before calling `play()`.
  - Result: `WARNING: N ObjectDB instances were leaked at exit` / `ERROR: N resources still in use at exit` no longer appear. Verified with TestM1–TestM10 headless suites, `--headless` main-scene runs, windowed main-scene runs closed via `WM_CLOSE_REQUEST`, and five consecutive windowed `--quit-after 600` runs — all exit code 0 with empty stderr.

---

## v1.2.0 - Milestone 10 Implementation Complete (Mobile + Polish; M10-01..M10-12 Verified)

### Added
- `scripts/ui/TouchControls.gd` & `Scenes/ui/TouchControls.tscn` — Virtual joystick (base ~140 px, knob ~60 px, deadzone 0.15, clamped radius) on CanvasLayer 40 feeding `Player.input_override` directly, with independent multi-touch finger tracking and release-to-zero logic; on-screen pause button (56×56 px, exceeding ≥48×48 px); dynamic display safe-area insets via `DisplayServer.get_display_safe_area()`; `--touch-demo` CLI support.
- `scripts/managers/AudioManager.gd` & Audio Buses — Autoload manager orchestrating 3 audio buses (`Master`, `Music` -> `Master`, `SFX` -> `Master`). Seamless OGG looping music players with crossfading (`menu_theme.ogg` $\leftrightarrow$ `gameplay_theme.ogg` within ≤0.6s). 16-voice SFX pool with 0.05s per-sound throttle guard preventing audio clipping and voice exhaustion.
- `assets/audio/music/` — CC0 music tracks: `menu_theme.ogg` ("Deep Space Array" by Tozan) and `gameplay_theme.ogg` ("Space Music: Out There" by kripken), with `LICENSE.txt` attribution manifest.
- `scripts/managers/VFXManager.gd` — Autoload managing a 32-emitter `CPUParticles2D` object pool providing one-shot effects for enemy death, boss death, impact sparks, muzzle flashes, and XP/power-up sparkles. Enforces strict faction color rule: player emerald green, enemies strictly never green (Chaser orange-red, Swarm yellow, Shooter cyan-blue, Tank magenta-purple, Boss orange/magenta multi-burst).
- `scripts/player/Player.gd` Camera Shake & Thruster Trail — Trauma-based screen shake applied exclusively to `Camera2D.offset` (≤8 px) and `Camera2D.rotation` (≤0.5°, 0.0087 rad) with ~1.2/s decay rate; colliders, physics velocity, world chunks, and CanvasLayer UI never shaken. Added dynamic thruster trail particles behind ship nozzle modulated by speed and `reduced_motion`.
- `scripts/managers/SaveManager.gd` — Added `music_volume` (default 0.8) and `reduced_motion` (default false) with backward-compatible save migration, public getters/setters (`get_music_volume`, `is_reduced_motion`, `set_setting`), and immediate application to `Music` audio bus.
- `Scenes/main/Main.tscn` & `scripts/main/Main.gd` — Added Music Volume slider with % label and Reduced Motion checkbox to `SettingsOverlay`; added UI click SFX across all buttons; wired touch pause request; added `--touch-demo` automated verification coroutine (`_run_touch_demo`).
- `Scenes/world/World.tscn` & `scripts/world/Chunk.gd` — Added `WorldEnvironment` with additive 2D glow; added deterministic decorative starry background to world chunks.
- `Scenes/ui/GameplayHUD.tscn` — Added subtle radial sci-fi edge vignette (`GradientTexture2D`, `mouse_filter = 2`).
- `scripts/tests/TestM10.gd` & `Scenes/tests/TestM10.tscn` — 8-section automated test suite with 64 individual assertions validating joystick injection/release, touch pause, music bus routing, save migration, theme switching, SFX voice capping, particle pooling, faction colors, camera shake isolation, reduced motion damping, touch target sizes, and difficulty privacy. 100% pass rate across 3 consecutive runs.
- `scripts/tests/benchmark_m10.gd` & `Scenes/tests/BenchmarkM10.tscn` — 90-second automated performance profiling harness achieving 128 FPS (2.1× 60 FPS target), 7.73 ms frame time, 0.03% frame spikes, bounded node count (1232..2001), and 84.62 MB static memory.

### Changed
- `default_bus_layout.tres` — Added `Music` bus (index 2) routed to `Master` at 0.0 dB.
- Audio Bus Routing — Updated all entities and projectile scenes (`BasicLaser.tscn`, `RapidLaser.tscn`, `SpreadShot.tscn`, `Boss.tscn`, `Chaser.tscn`, `Shooter.tscn`, `Swarm.tscn`, `Tank.tscn`, `Player.tscn`) to route all `AudioStreamPlayer2D` instances to `bus = &"SFX"`.
- `scripts/projectiles/PlayerProjectile.gd` & `scripts/projectiles/EnemyProjectile.gd` — Integrated impact spark VFX on collision.
- `scripts/progression/XPOrb.gd` & `scripts/powerups/PowerUp.gd` — Integrated collection sparkle VFX and SFX.
- `scripts/enemies/Boss.gd` — Integrated telegraph, charge, and radial SFX and screen shake.
- `scripts/world/World.gd` — Integrated enemy death bursts and boss defeat multi-bursts.

---

## v1.1.0 - Milestone 9 COMPLETE (Complete Run Lifecycle & M9 Balance Rework M9-R1..R6 Verified; User Closure 2026-11-19)

### Added
- `scripts/main/Main.gd` & `Scenes/main/Main.tscn` — Single canonical lifecycle host orchestrating explicit state machine: `MAIN_MENU`, `PLAYING`, `PAUSED`, `DEATH_BEAT`, `GAME_OVER_PROMPT`, `GAME_OVER_STATS`, `SETTINGS`, `HIGH_SCORE`. Features dynamic `World` instantiation into `WorldContainer`, complete teardown on exit, and input isolation ensuring menu/pause inputs never propagate into gameplay. Includes `--rework-demo` CLI automation flag validating in-game upgrade screens.
- Main Menu Overlay — Title `SPACE-SHOOTER!!` and subtitle `ENDLESS SCI-FI SURVIVAL`, buttons `PLAY` (starts run at Difficulty 1), `HIGH SCORE` (displays stored records), `SETTINGS` (audio and window mode), `QUIT` (graceful application exit). Supports mouse and keyboard navigation with visible focus highlight styling.
- Translucent Pause Overlay — Triggered by `ESC` during `PLAYING`; freezes all game processes (`get_tree().paused = true`), enemies, spawners, difficulty steps, projectiles, and power-up timers. Buttons: `Continue`, `Restart`, `Settings`, `Endgame`, `Quit`. Level-up upgrade presentation and death precedence strictly block pause trigger.
- Death Sequence & Game Over — 1.0s unpaused death beat (`DEATH_BEAT`) upon player reaching 0 HP allowing death explosion/sfx to resolve; automatically transitions to `GAME_OVER_PROMPT` displaying `GAME OVER` and `[ Press Enter or Click to Continue ]` over translucent frozen arena. Enter key or left mouse click reveals `GAME_OVER_STATS` panel (`FINAL SCORE`, `SURVIVAL TIME` mm:ss supporting >99:59, `ENEMIES KILLED`, `DISTANCE`, `★ NEW HIGH SCORE! ★`, `Restart`, `Endgame`, `Quit`).
- `scripts/managers/SaveManager.gd` — Autoload persistence engine storing offline run records (`high_score`, `longest_survival`, `highest_kills`, `longest_distance`) and user settings (`master_volume`, `sfx_volume`, `fullscreen`) in `user://save.json`. Enforces atomic write via temporary file (`user://save.json.tmp` -> replace), corrupt-safe fallback to defaults without crashing, strict tie rule (`>`), single-write per run guard, and settings application to `AudioServer` and `DisplayServer`.
- Settings & High Score Overlays — Settings overlay features Master Volume slider, SFX Volume slider, Fullscreen toggle, and `Back` button (returns to either Main Menu or still-paused Pause overlay). High Score overlay displays stored high score, longest survival, most kills, and longest distance with `Back` button returning to Main Menu.
- `default_bus_layout.tres` — AudioBusLayout declaring `Master` and `SFX` buses (SFX routing to Master).
- `scripts/tests/TestM9.gd` & `Scenes/tests/TestM9.tscn` — 22-test automated test harness validating boot state, exact title, fresh run, autoplay bypass, pause freeze, continue, pause restart, pause endgame teardown, quit save, upgrade/death ESC precedence, 1.0s death beat, prompt-to-stats transition, stats accuracy and time formatting >99:59, strictly-greater tie rule, persistence across restarts and relaunch, single-write guard, corrupt/missing save fallback, settings immediate application and back routing, high score display, and difficulty omission. 100% pass rate.
- CLI Automation Flags — `--autoplay` bypasses `MAIN_MENU` directly into `PLAYING`; `--lifecycle-demo`, `--relaunch-demo`, and `--rework-demo` provide automated verification of full run lifecycle, persistence reload, and real in-game upgrade screens.

### Changed (Milestone 9 Balance Rework: M9-R1 through M9-R6)
- **M9-R1 (Card Display)**: Upgrade cards show only their own ability level on tag pills (`LV x/y`, e.g. `LV 2/4`, `LV 1/7`); player level is never displayed on the upgrade overlay or cards and remains strictly in the top-left HUD label (`LevelLabel`). One-shot utility cards (Field Repairs, Data Bounty, Combined Mode) display `SPECIAL`. Removed duplicate `(Level x/y)` fragments from descriptions.
- **M9-R2 (Rapid Laser Rebase)**: Rapid Laser base damage table rebased to start at 15.0 damage (levels 1..7: 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 27.0). `RapidLaserData.tres` base damage updated to 15.0.
- **M9-R3 (Stack Multiplier Compounding)**: Added +5% compounding per ability stack (`pow(1.05, float(ability_level - 1))`) applied to weapon damage (Rapid Laser, Spread Shot, and Combined mode components) on top of the base tables and 2.5% player level base stat scaling. Stat cards (Ion Thrusters, Reinforced Hull) remain flat without stack compounding.
- **M9-R4 (Combined Mode Component Factor)**: Combined mode component damage factor changed from 0.50 (50% reduction) to 0.60 (40% reduction, components deal 60% of their separate damage).
- **M9-R5 (Basic Laser Permanent Conversion)**: Basic Laser is explicitly clarified in UI descriptions, WeaponController, and ProgressionManager as permanently "converted" into the chosen ability for the remainder of the run.
- **M9-R6 (Stat Track 0-Initialization & 4-Stack Cap)**: `speed_level` and `max_health_level` initialize to 0 and reset to 0 on new run/restart in `ProgressionManager.gd`. Fresh run first level-up offers `LV 1/4` for both Ion Thrusters and Reinforced Hull, advancing through 4 purchases to reach `LV 4/4` (+120 px/s, +100 HP) before leaving the upgrade pool.
- `project.godot` — Registered `buses/default_bus_layout="res://default_bus_layout.tres"`.
- `scripts/tests/TestM5.gd` — Updated reset and fresh expectations to 0-initialized stat tracks.
- `scripts/tests/TestM6.gd` — Updated tests 3, 4, 7, 8, 11, 21 and extended Test 23 (23/23 tests passing, 100%) validating M9-R1 through M9-R6.

---

## v1.0.0 - Milestone 8 COMPLETE (Boss Encounter System; M8-08 User Playtest Passed)

### Added
- `scripts/enemies/BossData.gd` & `resources/enemies/BossData.tres` — Configuration and balance resource extending `EnemyData` with 1500 base HP, 70 pursuit speed, 30 contact damage, 500 score, 250 XP, 400 charge speed, 0.6s charge duration, 0.8s charge telegraph, 4.0s radial interval, 12 radial count, 10 radial damage, 180 radial speed, and 2.2 visual scale.
- `scripts/enemies/Boss.gd` & `Scenes/enemies/Boss.tscn` — Boss CharacterBody2D entity on Layer 4 (`Enemies`, mask 3: Layer 1 World + Layer 2 Player), using `enemyBlack5.png` at 2.2 scale, CircleShape2D radius 75.0, ContactArea radius 80.0, DeathAudio, and telegraph red flash tween. Implements state machine (`ENTRY`, `PURSUIT` 70 px/s, `TELEGRAPH` 0.8s with direction lock, `CHARGE` 400 px/s for 0.6s, `DEAD`). Firing radial attack every 4.0s (12 projectiles, 10 dmg, 180 px/s, meteor-blocked). Milestone scaling: `HP = round(1500 * (1 + 0.10 * (milestone_diff - 5)))` and `contact_damage = 30 * (1 + 0.05 * (milestone_diff - 1))`.
- `scripts/managers/BossEncounterManager.gd` & `Scenes/managers/BossEncounterManager.tscn` — Encounter manager wired to `DifficultyManager`, `EnemySpawnManager`, `GameplayHUD`, and `Player`. Spawns boss every 5 hidden difficulty levels (Diff 5 at 3:00 / 180s, Diff 10 at 6:45 / 405s, etc.), enforces single active boss rule, queues milestones crossed during encounter, handles 2.0s post-defeat grace period, derives queued boss HP from queued milestone difficulty, doubles normal enemy spawn interval (`is_boss_alive = true`), and resets on new run.
- `scripts/tests/TestM8.gd` & `Scenes/tests/TestM8.tscn` — 20-test automated test harness covering Diff 5 milestone trigger, single-boss rule, HP formula, pursuit speed, charge cycle and direction locking, radial fire and damage, meteor blocking, contact damage scaling, HUD bar visibility and difficulty omission, rewards and power-up ring, spawn interval doubling, queued milestones with 2.0s grace, player death cleanup, and pause freeze. 100% pass rate across 3 consecutive runs.

### Changed
- `scripts/managers/EnemySpawnManager.gd` — Added `is_boss_alive: bool` flag and doubled normal spawn interval (`spawn_interval = base_cadence * (2.0 if is_boss_alive else 1.0)`) during active boss fights.
- `scripts/managers/DifficultyManager.gd` — Updated difficulty stepping loop (`while current_difficulty < target_diff`) ensuring all intermediate milestone steps emit `difficulty_changed`.
- `scripts/ui/GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` — Added top-center `BossPanel` (y=68 to 104, width 460px) with `BossLabel` (`BOSS`) and `BossHPBar` (`ProgressBar` with custom red `StyleBoxFlat_boss_fill`); difficulty remains strictly hidden; wired via `show_boss_bar()`, `update_boss_health()`, and `hide_boss_bar()`.
- `scripts/world/World.gd` & `Scenes/world/World.tscn` — Wired `BossEncounterManager`, boss rewards dropping ring (`drop_boss_rewards`) spawning 250 XP orb + all 4 power-ups (Shield, Health, Double Score, Speed Boost) in a 60px ring around boss death position, replacing uncollected same-type power-ups, with exactly-once reward guard. Autoplay agent updated to fight and defeat the boss and collect dropped rewards.

---

## v0.9.0 — Milestone 7 Implementation & Verification Complete (Difficulty + Power-Ups; M7-08 User Playtest Passed)

### Added
- `scripts/managers/DifficultyManager.gd` & `Scenes/managers/DifficultyManager.tscn` — Run-scoped hidden difficulty manager stepping every 45s of active survival time (paused during level-up upgrade screens), scaling enemy HP (×[1 + 0.10 × (diff - 1)]), speed (×[1 + 0.05 × (diff - 1)]), contact damage (×[1 + 0.05 × (diff - 1)]), spawn cadence (`1.2 * (1 - 0.08 * (diff - 1))` floored at 0.60s), active cap (+5 per diff, max 45), Swarm bonus (+1 per 2 diffs), dynamic enemy weights table, clean reset on new run, and death shutdown.
- `scripts/powerups/PowerUp.gd` & `Scenes/powerups/PowerUp.tscn` — Power-up collectible on Collision Layer 6 (PowerUps, bitmask 32), monitoring Mask 2 (Player), supporting Shield, Health, Double Score, and Speed Boost types with Kenney textures (`powerupBlue_shield.png`, etc.) and `sfx_shieldUp.ogg` sound. Enforces single-collection guard, 12s uncollected lifetime despawn, and >2400px player distance despawn.
- `scripts/tests/TestM7.gd` & `Scenes/tests/TestM7.tscn` — 20-test automated test harness validating difficulty increments, HUD omission, stat multipliers, cadence flooring, cap, Swarm scaling, weights, shield contact/projectile absorption and non-stacking, health healing/clamping, double score rate and kills, speed boost, despawn bounds, single-collection guard, reset isolation, and death cleanup. 100% pass rate across 3 consecutive runs.

### Changed
- `scripts/enemies/EnemyBase.gd` & Subclasses (`Chaser.gd`, `Swarm.gd`, `Shooter.gd`, `Tank.gd`) — Added `hp_multiplier`, `speed_multiplier`, `damage_multiplier` and `apply_difficulty_scaling()` reading live difficulty multipliers on `_ready()`.
- `scripts/managers/EnemySpawnManager.gd` — Integrated dynamic cadence, active cap, Swarm difficulty bonus, and dynamic weights table from `DifficultyManager`.
- `scripts/player/Player.gd` & `Scenes/player/Player.tscn` — Added `ShieldVisual` sprite (`shield1.png`), one-hit absorption and total damage negation in `receive_damage()`, Speed Boost (+30% move speed for 10s), and player death cleanup immediately removing shield and cancelling power-up timers.
- `scripts/managers/ScoreManager.gd` — Integrated Double Score buff (doubling kill score rewards and 5 pts/s survival rate to 10 pts/s for 15s).
- `scripts/world/World.gd` & `Scenes/world/World.tscn` — Wired `DifficultyManager`, power-up drop rolls on enemy death (8% base drop with x1.30 enemy-type bonus: Tank Health, Chaser/Shooter Speed, Swarm Shield). Autoplay agent updated to steer toward collectibles and kite nearby enemies.
- `scripts/ui/GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` — Added `PowerUpsPanel` displaying active indicators and timers for Shield, Speed Boost, and Double Score; Difficulty is strictly hidden from HUD.

---

## v0.8.0 — Milestone 6 COMPLETE (User Sign-Off 2026-11-18)

### Added
- `project.godot` — Added `cycle_mode` input action mapped to `KEY_TAB` (keycode 4194306).
- `scripts/player/Player.gd` — Added `apply_player_level(lvl)` with 2.5% compounding base-stat scaling (`attack_damage`, `max_health`, `move_speed` multiplied by `pow(1.025, player_level - 1)`). Added getters `get_attack_damage()`, `get_move_speed()`, `get_max_health()`.
- `scripts/projectiles/EnemyProjectile.gd` & `Scenes/projectiles/EnemyProjectile.tscn` — Enemy projectile system on Collision Layer 16 (mask 3: World Layer 1 + Player Layer 2), speed 320 px/s, 8 damage, 3.0s lifetime, global 40 active projectile cap, single-hit collision, and post-mortem player protection.
- `scripts/enemies/Shooter.gd`, `Scenes/enemies/Shooter.tscn`, `resources/enemies/ShooterData.tres` — Shooter standoff combatant (30 HP, 85 px/s, 8 contact damage, 30 score, 15 XP) maintaining a 240-380 px band around player, firing red projectiles only when direct line of sight is clear of Layer 1 meteors.
- `scripts/enemies/Swarm.gd`, `Scenes/enemies/Swarm.tscn`, `resources/enemies/SwarmData.tres` — Swarm lightweight pursuer (15 HP, 150 px/s, 5 contact damage, 10 score, 5 XP) with coordinated group pursuit.
- `scripts/enemies/Tank.gd`, `Scenes/enemies/Tank.tscn`, `resources/enemies/TankData.tres` — Tank heavy combatant (160 HP, 55 px/s, 20 contact damage, 50 score, 25 XP).
- `scripts/weapons/RapidLaser.gd`, `Scenes/weapons/RapidLaser.tscn`, `resources/weapons/RapidLaserData.tres` — Rapid Laser data-driven weapon with ability levels 1..7 (damage 10.0->22.0, interval 0.250s->0.150s, 470 px range, 800 px/s projectile speed). Unlockable at player level 5+. Supports Combined mode with 50% attack reduction.
- `scripts/weapons/SpreadShot.gd`, `Scenes/weapons/SpreadShot.tscn`, `resources/weapons/SpreadShotData.tres` — 3-way spread shot weapon with ability levels 1..7 (damage 14.0->24.0, interval 0.90s->0.60s, bolts 3->5, 450 px range, 25° total cone) with per-bolt line-of-sight evaluation. Unlockable at player level 5+. Supports Combined mode with 50% attack reduction.
- `scripts/tests/TestM6.gd` & `Scenes/tests/TestM6.tscn` — 22-test automated test harness covering player-level base stat scaling (2.5% compounding), Basic Laser ability level absence, Rapid/Spread ability levels 1..7, level-5 gating, Tab cycling, Combined unlock at Lv7/7 with 50% reduction, Swarm group scaling & overlap guard, Shooter/Tank behaviors, ability stacking, and one-orb rewards. 100% pass rate across 3 consecutive runs.

### Changed
- `scripts/weapons/BasicLaser.gd` — Basic Laser has no ability levels (`get_ability_level()` returns 0) and scales only via player-level base stat scaling (`base_damage = 20.0 * pow(1.025, player_level - 1)`). Maintained `set_upgrade_level()` for legacy M5 test regression compatibility.
- `scripts/weapons/WeaponController.gd` — Replaced multi-slot always-firing model with an **attack-mode system**. Run starts with Basic Laser. Equipping Rapid Laser or Spread Shot permanently removes Basic Laser (no return path). `<Tab>` (`cycle_mode`) cycles `Rapid ↔ Spread`. Combined mode activates when both Rapid and Spread reach ability level 7, applying 50% attack reduction (`damage *= 0.5`) and permanently replacing separate modes. Stops firing on player death.
- `scripts/managers/ProgressionManager.gd` — Gated Rapid Laser and Spread Shot unlock cards to `current_level >= 5`. Ability cards stack (`upgrade_rapid`, `upgrade_spread`), incrementing level by 1 up to max level 7. Basic Laser cards removed from upgrade pool. Offered `unlock_combined` card when both Rapid and Spread reach ability level 7.
- `scripts/managers/EnemySpawnManager.gd` — Swarm group sizing updated to `clampi(3 + int((lvl - 1) / 5), 3, 10)` (3 at start, +1 per 5 levels, max cap 10). Implemented pre-spawn overlap guard checking 28.0 px distance threshold with up to 15 re-rolls to prevent invisible stacked duplicates. Fixed-weight roster (55% Chaser, 25% Swarm, 15% Shooter, 5% Tank) bounded by 25 active cap.
- `scripts/world/World.gd` — Connected spawn manager with progression manager for player level tracking. Added defensive XP orb overlap check ensuring strictly one collectable orb per enemy death. Autoplay agent updated to simulate `<Tab>` cycling every 3 seconds.
- `scripts/ui/GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` — Updated WeaponsPanel to show current attack mode only (`MODE: BASIC`, `MODE: RAPID [Tab: SPREAD]`, `MODE: SPREAD [Tab: RAPID]`, `MODE: COMBINED`).
- `scripts/managers/ScoreManager.gd` — Per-enemy-type kill tracking (`get_kills_by_type()`) and data-driven kill score rewards per `EnemyData`.

---

## v0.7.0 — Milestone 5 COMPLETE (User Sign-Off 2026-11-14)

### Added
- `scripts/progression/XPOrb.gd` & `Scenes/progression/XPOrb.tscn` — Collectible XP orb (Layer 32 PowerUps, Mask 2 Player) with green glowing flare visual (`laserGreen14.png`), pickup audio (`sfx_zap.ogg`), single-collection guard (`_is_collected`), far-despawn cleanup (>2400px from player matching spawner), and 120s maximum lifetime bound.
- `scripts/managers/ProgressionManager.gd` & `Scenes/managers/ProgressionManager.tscn` — Run-scoped progression manager (`process_mode = PROCESS_MODE_ALWAYS`) tracking `current_level` (starts at 1), `current_xp` (starts at 0), next level threshold formula `int(round(20.0 + 10.0 * pow(float(level - 1), 1.25)))`, exact overflow preservation, multi-level jump queuing, and 3-choice upgrade generation with deterministic fallbacks.
- `Scenes/tests/TestM5.tscn` & `scripts/tests/TestM5.gd` — Expanded to 20 comprehensive automated tests validating LOS (Tests 1-10), canonical 10 XP drops, single collection, and orb far-despawn lifecycle (Tests 11-13), upgrade choices, pause freeze, and sequential choices (Tests 14-15), weapon/stat upgrades (Tests 16-17), death precedence & HUD sync (Tests 18-19), and fresh run isolation (Test 20). 100% pass rate across 3 consecutive runs.

### Changed
- `scripts/weapons/BasicLaser.gd` — Added `set_upgrade_level(lvl)` supporting Lv1-5 upgrade progression with exact balance parameters: Lv1 (20 dmg, 1.50 shots/s, 2/3s interval), Lv2 (+40% dmg: 28 dmg, 1.50 shots/s), Lv3 (+33.3% fire rate: 28 dmg, 2.00 shots/s, 0.50s interval), Lv4 (Twin parallel lasers with ±12.0 px lateral offset; 28 dmg, 2.00 shots/s, each bolt evaluated independently for LOS), Lv5 (+28.6% dmg over Lv4: 36 dmg, +25% fire rate over Lv4: 2.50 shots/s, 0.40s interval, dual bolts).
- `scripts/player/Player.gd` — Added `apply_speed_upgrade(bonus_speed)` (+30 px/s with normalized diagonals) and `apply_max_health_upgrade(bonus_hp)` (+25 max HP with proportional heal clamped to max HP).
- `scripts/managers/ScoreManager.gd` — Added `add_bonus_score(amount)` for Data Bounty upgrade fallback rewards.
- `scripts/ui/GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` — Integrated player level indicator (`LV %d`), animated XP progress bar, XP text (`XP %d / %d`), and responsive 3-card upgrade overlay supporting keys [1], [2], [3] and mouse click selection.
- `scripts/world/World.gd` & `Scenes/world/World.tscn` — Added `Entities/Collectibles` container, instanced `ProgressionManager`, wired XP orb spawning on enemy death, connected `GameplayHUD.setup()` with progression manager, and added scripted progression demo support (`--autoplay`) for automated real-main validation.
- `resources/enemies/ChaserData.tres` — Configured `xp_value = 10`.

---

## v0.6.0 — Line-of-Sight Combat Rule *(M5-LOS-01)*

### Added
- `Scenes/tests/TestM5.tscn` & `scripts/tests/TestM5.gd` — Automated test harness validating all 10 acceptance checks for the line-of-sight combat rule:
  - Test 1: Clear enemy in range fires.
  - Test 2: Centered meteor blocks all auto-shots over multiple cooldown cycles (0 shots over 2.5s) and blocks direct `fire()`.
  - Test 3: Removing meteor allows immediate targeting and firing.
  - Test 4: Moving meteor into path halts subsequent shots.
  - Test 5: Blocked nearest vs clear farther chooses the clear farther enemy.
  - Test 6: All blocked gives no target and returns facing upward (`FACE-01` compliance).
  - Test 7: Edge and tangent corridor clearance verification (6.0 px lateral margin).
  - Test 8: Deep negative world coordinates verification (-2800, -3500).
  - Test 9: Responsive target switch when current target becomes occluded.
  - Test 10: After-death no-fire preservation (`M4-DEATH-01`).

### Changed
- `scripts/weapons/TargetingSystem.gd` — Added `has_line_of_sight(space_state, from_pos, to_pos, clearance_margin, ignored_bodies)` evaluating primary ray and lateral offset corridor rays (`PROJECTILE_CLEARANCE_MARGIN = 6.0 px` matching `PlayerProjectile` radius) against Layer 1 (World obstacles). Updated `find_nearest_target` to sort candidates by distance and select the nearest candidate with unobstructed line of sight.
- `scripts/weapons/BasicLaser.gd` — Updated `_update_target()` to evaluate space state line of sight. Added immediate occlusion clearing in `_physics_process()` when target becomes blocked during cooldown, and added authoritative line-of-sight check in `fire(target)` to reject firing when occluded by Layer 1 obstacles.

---

## v0.5.2 — Meteor Obstacle Avoidance & 20% Faster Laser *(M4-NAV-01 & M4-RATE-01)*

### Added
- `scripts/enemies/ObstacleAvoidance.gd` — Reusable local obstacle avoidance and routing helper for enemies. Performs Layer 1 physics shape queries to identify blocking circular meteor footprints ahead using body-width clearance (`body_radius = 23.0`, `safety_margin = 6.0`, `lookahead_distance = 140.0`), calculates tangential detour directions around inflated circles with 6° outward buffer margins, latches avoidance side (left/right) to eliminate collinear/symmetric oscillation, and smoothly resumes direct pursuit once clear.
- `Scenes/tests/TestM4.tscn` & `scripts/tests/TestM4.gd` — Added automated behavioral verification checks:
  - Test 14 (`_test_m4_nav_chaser_meteor_routing`): verifies Chaser navigation around collinear symmetric obstacles, off-center obstacles, multi-obstacle corridors, open pursuit, and recovery when obstacles are removed mid-flight; asserts entity reaches defined near-player distance without penetrating the inflated meteor footprint or exceeding the 105 px/s speed cap.
  - Test 15 (`_test_m4_rate_basic_laser_cadence`): verifies 20% faster Basic Laser interval (2.0 / 3.0s = ~0.667s, 1.50 shots/s), validates firing events over simulated physics time (4 shots over 2.0s accounting for immediate first shot and float tick quantization), preserves no-target idle behavior, and verifies death shutdown.

### Changed
- `scripts/enemies/Chaser.gd` — Integrated `ObstacleAvoidance.new()`. In `_physics_process()`, queries local space state to obtain avoidance steering direction, caps velocity strictly at `move_speed` (105 px/s), and rotates spaceship visual toward movement direction (`nav_direction.angle() + PI / 2.0`).
- `scripts/weapons/BasicLaser.gd` & `scripts/weapons/WeaponData.gd` — Increased firing rate by 20%: changed `fire_interval` from 0.80s (1.25 shots/s) to `2.0 / 3.0` (~0.666667s, 1.50 shots/s). Damage (20), range (520), and projectile speed (700) preserved.

---

## v0.5.1 — Stop Weapon Firing on Player Death *(M4-DEATH-01 Resolution)*

### Changed
- `scripts/weapons/BasicLaser.gd` — Added `stop()` API to set `_is_active = false`, clear `current_target = null`, and disable physics processing; guarded `_physics_process()`, `_update_target()`, and `fire()` to strictly reject any targeting or firing once stopped.
- `scripts/weapons/WeaponController.gd` — Added `stop_all_weapons()` API and `is_stopped()` query method to stop all equipped weapons and children.
- `scripts/player/Player.gd` — In `_on_died()`, synchronously invoke `weapon_controller.stop_all_weapons()` before `player_died` emission to halt weapon processing immediately upon death.
- `scripts/tests/TestM4.gd` — Expanded Test 11 to verify that dead player halts weapon firing, clears target, blocks post-mortem ticks across multiple cooldown intervals, rejects explicit `fire()`, remains safe under repeated shutdown, and allows newly instantiated players to fire normally.

---

## v0.5 — Enemy Spawning + Score *(Milestone 4 — Ready for Codex Review)*

### Added
- `resources/enemies/ChaserData.tres` — Data-driven Resource for Chaser enemies configuring `score_value = 20`, `max_health = 40.0`, `move_speed = 105.0`, `contact_damage = 10.0`.
- `scripts/managers/EnemySpawnManager.gd` & `Scenes/managers/EnemySpawnManager.tscn` — Run-scoped manager executing timed spawning at 1.2s intervals in the upper 140° arc relative to the player outside the camera rectangle (with 80px margin), validating chunk activation and collision clearance, enforcing a 25 active enemy cap, and despawning distant enemies (>2400px) cleanly without score rewards.
- `scripts/managers/ScoreManager.gd` & `Scenes/managers/ScoreManager.tscn` — Run-scoped score manager accumulating survival score (5 pts/s), monotonic distance score (1 pt per 5m), and enemy kill score (20 pts per Chaser) with an exactly-once kill reward guard (`_rewarded_enemy_ids`).
- `scripts/ui/GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` — Production minimal sci-fi HUD displaying current and max health with animated health bar, current score, and formatted elapsed survival time (`MM:SS` / `HH:MM:SS`).
- `Scenes/tests/TestM4.tscn` & `scripts/tests/TestM4.gd` — Automated test harness validating all 10 Milestone 4 acceptance criteria (cadence, cap, upper 140° arc, safe rect clearance, chunk containment, collision avoidance, far despawn, score arithmetic, exactly-once kill guard, player death freeze, and HUD formatting).

### Changed
- `scripts/enemies/Chaser.gd` — Wired `enemy_data` (`ChaserData.tres`) to drive initial speed, contact damage, health component max health, and score value.
- `scripts/player/Player.gd` — Added `@export var show_debug_ui: bool = false` to hide prototype test HUD and allow production `GameplayHUD` to render cleanly.
- `scripts/world/World.gd` & `Scenes/world/World.tscn` — Instanced `EnemySpawnManager`, `ScoreManager`, and `GameplayHUD`; wired player death to freeze spawning and scoring; removed manual preset test enemies in favor of procedural spawn management.

---

## v0.4.2 — Return Player to Upward Facing When Idle *(FACE-01 Follow-up)*

### Changed
- `scripts/player/Player.gd` — Updated `_update_facing(delta)` to return the visual ship sprite to forward/upward facing (`Visual.rotation = 0.0`, Vector2.UP) when no valid combat target exists or when the target is out of range, replacing the previous keep-last-facing behavior per user design directive (FACE-01). Preserves smooth rotation policy (`rotate_toward()`) when `rotation_speed > 0.0` and immediate rotation when `rotation_speed == 0.0`.
- `scripts/weapons/BasicLaser.gd` — Added explicit `not current_target.is_queued_for_deletion()` validation to `_update_target()` and firing loop to prevent targeting or facing stale references during single-frame deferred deletions.
- `scripts/tests/TestM3.gd` — Updated `_test_player_target_facing()` (Test 9) to verify upward facing when idle, target-facing in combat, returning upward on out-of-range or target destruction, reacquiring on re-entry, and smooth interpolation without spinning.

---

## v0.4.1 — Combat Refinements *(Milestone 3 Refinement)*

### Added
- `scripts/world/SpawnArcHelper.gd` — Reusable mathematical utility calculating spawn vectors within a directional arc. Preconfigured with a 140° upper spawn sector (`DEFAULT_ARC_CENTER = -PI/2`, `DEFAULT_ARC_WIDTH = deg_to_rad(140.0)`, min 420 px, max 620 px) and validation APIs.
- `scripts/world/World.gd` — Attached to `Scenes/world/World.tscn` to distribute controlled test enemies across the 140° upper spawn sector.
- Automated tests in `TestM3.gd` covering 140° spawn arc validation (Test 8), player target-facing rotation (Test 9), and Chaser 30% scale/collider verification (Test 10).

### Changed
- `scripts/player/Player.gd` — Added target-facing logic (`_update_facing(delta)`) rotating the visual sprite towards the combat target with `SPRITE_FORWARD_OFFSET = PI / 2.0` (aligned with `playerShip1_green.png` pointing UP at rotation=0), retaining last facing orientation when no target is present.
- `Scenes/enemies/Chaser.tscn` — Reduced Chaser visible size and collision footprint by 30%: scaled `Visual` to `(0.7, 0.7)`, resized body `CollisionShape2D` to `radius = 22.4` (from 32.0), and resized `ContactArea/CollisionShape2D` to `radius = 23.8` (from 34.0). Balance stats (HP 40, speed 105 px/s, contact damage 10) remained unchanged.
- `Scenes/world/World.tscn` — Updated test enemy initial positions to lie within the 140° upper sector (`(0, -450)`, `(-300, -420)`, `(300, -450)`).

---

## v0.4 — First Combat Loop *(Milestone 3 — Complete)*

### Added
- `scripts/enemies/EnemyBase.gd` & `Scenes/enemies/EnemyBase.tscn` — Reusable base class for all enemies with HealthComponent integration, hit flash tweening, death signal emission, and deferred collision cleanup.
- `scripts/enemies/EnemyData.gd` — Data-driven Resource for enemy health, speed, and damage parameters.
- `scripts/enemies/Chaser.gd` & `Scenes/enemies/Chaser.tscn` — Chaser enemy variant pursuing the player at 105 px/s using red starfighter sprite (`enemyRed1.png`), circular collision shape (r=32), dedicated `ContactArea` dealing 10 contact damage, and audio playback (`sfx_twoTone.ogg`).
- `scripts/weapons/WeaponData.gd` — Data-driven Resource for weapon balance parameters.
- `scripts/weapons/TargetingSystem.gd` — Pure utility selecting the nearest valid, living enemy in group `enemies` within weapon range.
- `scripts/weapons/BasicLaser.gd` & `Scenes/weapons/BasicLaser.tscn` — Starting player weapon automatically targeting nearest enemy within 520 px, firing 20-damage projectiles every 0.80 s with audio feedback (`sfx_laser1.ogg`).
- `scripts/weapons/WeaponController.gd` — Player child node managing active weapons and exposing targeting queries.
- `scripts/projectiles/PlayerProjectile.gd` & `Scenes/projectiles/PlayerProjectile.tscn` — Area2D projectile traveling straight at 700 px/s with green laser sprite (`laserGreen04.png`), fitted capsule collider, collision handling against Layer 3 Enemies and Layer 1 World obstacles, and automatic range/lifetime cleanup.
- `Scenes/tests/TestM3.tscn` & `scripts/tests/TestM3.gd` — Automated test harness validating nearest targeting, range boundaries, two-hit death, target switching on death, projectile cleanup, contact damage, and speed relationships (100% pass rate).

### Changed
- `Scenes/player/Player.tscn` & `scripts/player/Player.gd` — Added `WeaponController` as child node, registered player in group `player`, and extended on-screen HUD to display live target name, distance, HP, laser cooldown, and enemies alive.
- `Scenes/world/World.tscn` — Added decoupled `Entities/Enemies` and `Entities/Projectiles` containers and placed 3 controlled test Chasers for main scene runtime verification.

---

## v0.3 — Infinite World *(Milestone 2 — Complete)*

### Added
- `scripts/world/WorldConfig.gd` — Authoritative configuration class establishing chunk dimensions (`1024×1024`), load radius (`2`), unload hysteresis radius (`3`), safe spawn radius (`250 px`), pixel-to-meter conversion (`50.0 px/m`), and mathematical coordinate conversions.
- `scripts/world/ChunkManager.gd` — ChunkManager node responsible for infinite chunk lifecycle (loading within active radius, unloading distant chunks beyond retention range), player tracking, and cumulative distance accumulation.
- `Scenes/world/Chunk.tscn` & `scripts/world/Chunk.gd` — Reusable chunk scene featuring seamless tiled starry background (`darkPurple.png`) and deterministic procedural obstacle generation based on chunk coordinates and run seed.
- `Scenes/world/obstacles/Obstacle.tscn` & `scripts/world/Obstacle.gd` — Procedural hazard entity supporting 6 distinct `SpaceShooterRedux` meteor variants (`meteorBrown_big1/2`, `meteorBrown_med1`, `meteorBrown_small1`, `meteorGrey_big1`, `meteorGrey_med1`) with matched circle collision geometry and scaled damage.
- `Scenes/world/World.tscn` — Root infinite world scene instancing `ChunkManager` and `Player`.
- `Scenes/tests/TestM2.tscn` & `scripts/tests/TestM2.gd` — Automated test harness covering coordinate flooring, negative coordinates, deterministic seeding, safe start zones, active chunk bounds, and cumulative distance.

### Changed
- `Scenes/main/Main.tscn` — Updated entry point to instance `Scenes/world/World.tscn`.
- `Scenes/player/Player.tscn` & `scripts/player/Player.gd` — Extended on-screen test HUD to display real-time player position, chunk coordinates, active chunk count, and cumulative distance travelled.

---

## v0.2 — Player Prototype *(Milestone 1 — Complete)*

### Added
- `scripts/components/HealthComponent.gd` — Reusable health management component with signals (`health_changed`, `damaged`, `healed`, `died`). Works for Player, Enemies, Bosses, and destructibles.
- `scripts/player/Player.gd` — Player root script (`CharacterBody2D`) with:
  - WASD + arrow key movement via abstracted input actions
  - Normalized movement (no diagonal speed advantage)
  - Configurable speed (280 px/s), knockback, and invulnerability
  - `receive_damage()` entry point for external damage sources
  - Temporary invulnerability (0.75 s) with alpha blink feedback
  - Knockback impulse from damage source direction
  - Death state guard (single `player_died` signal emission)
  - `input_override` vector for future touch joystick integration
- `scripts/world/TestObstacle.gd` — Prototype obstacle (MILESTONE 1 ONLY) that damages Player on DamageArea body_entered.
- `Scenes/player/Player.tscn` — Player scene hierarchy: `CharacterBody2D > Visual > CollisionShape2D > HealthComponent > InvulnerabilityTimer > Camera2D`
- `Scenes/world/obstacles/TestObstacle.tscn` — Test hazard (neon red block): `StaticBody2D > Visual > CollisionShape2D > DamageArea`
- `Scenes/world/PlaceholderWorld.tscn` — Updated with player, 3 test obstacles, 4 boundary walls, and dark background.
- `Scenes/tests/TestM1.tscn` & `scripts/tests/TestM1.gd` — Automated logic and integration test suite covering HealthComponent, Player node tree, movement vectors, damage, invulnerability timing, knockback, and death signaling.
- Full folder structure established: `Scenes/` (all categories), `scripts/` (all categories), `resources/`, `assets/`.

### Milestone 1 Correction Pass (Assets, Visual Clarity & Audio)
- **Player Visual**: Replaced polygon placeholder with `res://SpaceShooterRedux/PNG/playerShip1_green.png` (high-res green starfighter).
- **Hazard Visual**: Replaced polygon placeholder with `res://SpaceShooterRedux/PNG/Meteors/meteorBrown_big1.png` (rugged brown meteor).
- **Background**: Integrated tiled dark starry space backdrop (`res://SpaceShooterRedux/Backgrounds/darkPurple.png`) with clean contrast.
- **Audio Feedback**:
  - `res://SpaceShooterRedux/Bonus/sfx_shieldDown.ogg` on player taking damage.
  - `res://SpaceShooterRedux/Bonus/sfx_lose.ogg` on player death event.
- **Visual Feedback & Test Readability**:
  - Added on-screen test HUD (`TestUI` CanvasLayer) displaying live HP, invulnerability countdown, and status.
  - Added damage flash on impact.
  - Added invulnerability modulate blink (45% alpha).
  - Maintained complete decoupled architecture without introducing Milestone 2 systems.

### Changed
- `Scenes/main/Main.tscn` — Corrected to Godot 4 format, now correctly instances `PlaceholderWorld.tscn`.
- `project.godot` — Fixed duplicate rendering line, added correct Godot 4 input map format for `move_up`, `move_down`, `move_left`, `move_right`, `pause`. Startup scene set via `run/main_scene`.

### Fixed (from M0 & M1 Pre-flight)
- `project.godot` — Corrupted line 31 (literal line number artifact from M0 edit).
- `project.godot` — Corrected `config/run/main_scene` to `run/main_scene` so engine correctly discovers entry point scene on launch.
- `.godot/global_script_class_cache.cfg` — Regenerated global class cache via headless editor run, eliminating script parse errors for `HealthComponent`, `Player`, and `TestObstacle`.
- `PlaceholderWorld.tscn` — Removed broken `ext_resource` reference to non-existent `placeholder_bg.png`.
- `Main.tscn` — Fixed Godot 3 scene format to Godot 4.

---

## v0.1 — Foundation *(Milestone 0 — Complete)*

### Added
- Initial Godot 4.7.2 project structure.
- `docs/` directory with required documentation files.
- `scripts/managers/GameManager.gd` — Autoload singleton stub.
- `scripts/managers/SaveManager.gd` — Persistence stub.
- `Scenes/main/`, `Scenes/world/` directories.
- Basic `project.godot` with autoload declarations.
- `.gitignore`, `.gitattributes`, `.editorconfig` (pre-existing).
- `SpaceShooterRedux` asset pack (pre-existing, unused).
