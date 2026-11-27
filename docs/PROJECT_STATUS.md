# PROJECT_STATUS.md

# Project Status

Current Version: v1.2.1 - Milestone 10 COMPLETE (Mobile + Polish + Rework R1–R3; User Sign-Off 2026-11-27)
Current Milestone: Milestone 10 - Mobile + Polish (COMPLETE - M10-01..M10-12 and R1–R3 verified; user playtest passed 2026-11-27).
Overall State: Milestone 10's core features (M10-01..M10-12) and rework requirements (R1–R3) are fully implemented and verified. TestM10 passes 124/124 assertions across all 11 test suites; full regression suite TestM1–M10 passes 100%. Real `Main.tscn` execution verified across desktop, touch demo, lifecycle demo, and `--m10-rework-demo` (multi-choice upgrade pause freeze, Weapon Overclock scaling, focused fight with reticle, meteor LOS gating, automatic fallback). User playtest passed on 2026-11-27. Milestone 10 is COMPLETE; Milestones 0–10 are COMPLETE.

## Completed

### Milestone 10 (Mobile + Polish - COMPLETE; R1–R3 Rework Verified; User Sign-Off 2026-11-27)
- **M10-01 (Virtual Joystick & Input Abstraction)**: `TouchControls.gd` and `Scenes/ui/TouchControls.tscn` on CanvasLayer 40. Features left-bottom virtual joystick (base ~140 px, knob ~60 px, deadzone 0.15, clamped radius) feeding `Player.input_override` directly with independent multi-touch finger tracking. Releasing resets vector to `Vector2.ZERO` and disables override. Desktop keyboard controls unaffected. Active on touch devices or with `--touch-demo` flag.
- **M10-02 (Touch Pause & Touch-Safe UI)**: On-screen touch pause button (56×56 px, exceeding ≥48×48 px) placed in top-right display safe area. Interactive UI overlays ensure minimum button heights ≥44×44 px with touch-friendly click and focus states.
- **M10-03 (Responsive UI & Safe Areas)**: Tested across 16:9, 19.5:9, 4:3, and ultrawide aspect ratios. Display safe-area insets dynamically applied via `DisplayServer.get_display_safe_area()`. World scale and camera units preserved.
- **M10-04 (AudioManager, Music Bus & Music Volume)**: Added `Music` bus (index 2) routed to Master in `default_bus_layout.tres`. Created `AudioManager.gd` autoload playing CC0 tracks `assets/audio/music/menu_theme.ogg` ("Deep Space Array") and `assets/audio/music/gameplay_theme.ogg` ("Space Music: Out There") with seamless OGG looping and state-driven crossfades (≤0.6s). Added `music_volume` (default 0.8) and `reduced_motion` to `SaveManager.gd` with backward-compatible save migration and Settings overlay controls.
- **M10-05 (SFX Expansion & Throttling)**: Audited and mapped all entity and projectile scenes to the `SFX` bus (`bus = &"SFX"`). Created 16-voice SFX pool with 0.05s per-sound throttle guard preventing clipping. Positional 2D audio for world entities and non-positional audio for UI and progression events.
- **M10-06 (Particles & Faction Colors)**: Created `VFXManager.gd` autoload pre-allocating a 32-emitter `CPUParticles2D` object pool. Enforces strict faction color rule: player emerald green; enemies strictly non-green (Chaser orange-red, Swarm yellow, Shooter cyan-blue, Tank magenta-purple, Boss orange/magenta multi-burst). Projectile sparks, muzzle flashes, and XP/power-up sparkles integrated.
- **M10-07 (Camera Shake & Reduced Motion)**: Trauma-based screen shake applied exclusively to `Camera2D.offset` (≤8 px) and `Camera2D.rotation` (≤0.5°, 0.0087 rad) with ~1.2/s decay rate. Player colliders, physics velocity, world chunks, and CanvasLayer UI never shaken. Persisted `reduced_motion` setting dampens camera shake amplitude by 50%+ and reduces particle density.
- **M10-08 (Neon Polish)**: Added WorldEnvironment 2D glow to `World.tscn`, layered starfield to chunks, subtle edge vignette (`GradientTexture2D`) to HUD, and dynamic player engine thruster trail.
- **M10-09 (Performance Measurement & Pooling)**: 90-second automated benchmark (`Scenes/tests/BenchmarkM10.tscn`) achieved 128.0 FPS (target ≥60 FPS), 7.73 ms frame time, only 3 frame spikes >16.6ms (0.03%), bounded node count (1232..2001), and 84.62 MB static memory.
- **M10-10 (Balance Tuning)**: Data-only balance evaluated across benchmark and test runs; all balance parameters in `.tres` validated with excellent feel; preserved all M6/M9 combat and progression formulas.
- **M10-11 (Cross-Platform Readiness)**: Zero platform-specific APIs in codebase; documented full export matrix for Windows, Linux, macOS, Web, and Android in `docs/ARCHITECTURE.md`.
- **M10-12 (Automated Test Suite & Real Main Runs)**: Added `Scenes/tests/TestM10.tscn` (124/124 assertions across 11 test suites, 100% passing). Full regressions TestM1–M10 (100% passing). Real Main.tscn execution verified via `--lifecycle-demo`, `--m10-rework-demo`, and `--touch-demo` with clean exit code 0.


### Milestone 9 (Complete Run Lifecycle & Balance Rework M9-R1..R6 - COMPLETE)
- **M9-R6 (Stat Track 0-Initialization & 4-Stack Cap)**: `speed_level` and `max_health_level` initialize to 0 and reset to 0 on new run/restart in `ProgressionManager.gd`. Fresh run first level-up offers `LV 1/4` for both Ion Thrusters and Reinforced Hull, advancing through 4 purchases to reach `LV 4/4` (+120 px/s, +100 HP) before leaving the upgrade pool. Verified in TestM5 Test 20, TestM6 Test 21 & Test 23, and real `Main.tscn` upgrade screen check.
- **M9-R1 (Card Display)**: Upgrade cards show only their own ability level on tag pills (`LV x/y`, e.g. `LV 2/4`, `LV 1/7`); player level is never displayed on the upgrade overlay or cards and remains strictly in the top-left HUD label (`LevelLabel`). One-shot utility cards (Field Repairs, Data Bounty, Combined Mode) display `SPECIAL`. Removed duplicate `(Level x/y)` fragments from descriptions.
- **M9-R2 (Rapid Laser Rebase)**: Rapid Laser base damage table rebased to start at 15.0 damage (levels 1..7: 15.0, 17.0, 19.0, 21.0, 23.0, 25.0, 27.0). `RapidLaserData.tres` base damage updated to 15.0.
- **M9-R3 (Stack Multiplier Compounding)**: Added +5% compounding per ability stack (`pow(1.05, float(ability_level - 1))`) applied to weapon damage (Rapid Laser, Spread Shot, and Combined mode components) on top of the base tables and 2.5% player level base stat scaling. Stat cards (Ion Thrusters, Reinforced Hull) remain flat without stack compounding.
- **M9-R4 (Combined Mode Component Factor)**: Combined mode component damage factor changed from 0.50 (50% reduction) to 0.60 (40% reduction, components deal 60% of their separate damage).
- **M9-R5 (Basic Laser Permanent Conversion)**: Basic Laser is explicitly clarified in UI descriptions, WeaponController, and ProgressionManager as permanently "converted" into the chosen ability for the remainder of the run.
- `Main.gd` (`scripts/main/Main.gd`) & `Scenes/main/Main.tscn`: Canonical single-scene lifecycle host implementing explicit state machine: `MAIN_MENU`, `PLAYING`, `PAUSED`, `DEATH_BEAT`, `GAME_OVER_PROMPT`, `GAME_OVER_STATS`, `SETTINGS`, `HIGH_SCORE`. Dynamic world instantiation into `WorldContainer` on run start and clean teardown on `end_game()` / `show_main_menu()`. Input gating guarantees menu and pause inputs never leak into gameplay.
- Main Menu Overlay: Exact title text `SPACE-SHOOTER!!`, subtitle `ENDLESS SCI-FI SURVIVAL`, buttons `PLAY` (starts fresh run at Difficulty 1), `HIGH SCORE` (opens stored records), `SETTINGS` (opens volume and display settings), `QUIT` (clean quit with data saved). Mouse + keyboard Up/Down/Enter navigation with distinct focus highlights. Static background prevents live gameplay leakage while in menu.
- Translucent Pause Overlay: Triggered by `ESC` during `PLAYING`; freezes all game processes (`get_tree().paused = true`), enemies, spawners, difficulty steps, projectiles, and power-up timers. Buttons: `Continue` (resumes without timer jump), `Restart` (resets to fresh run), `Settings` (opens settings overlay; `Back` returns to pause overlay with game still paused), `Endgame` (full teardown to `MAIN_MENU`), `Quit` (clean exit with data saved). Level-up upgrade presentation and death precedence strictly block pause trigger.
- Death Sequence: 1.0s unpaused death beat (`DEATH_BEAT`) upon player reaching 0 HP allowing death explosion/sfx to resolve; automatically transitions to `GAME_OVER_PROMPT` displaying `GAME OVER` and `[ Press Enter or Click to Continue ]` over translucent frozen arena. Enter key or left mouse click reveals `GAME_OVER_STATS` panel.
- Game Over Stats Panel: Displays `FINAL SCORE`, `SURVIVAL TIME` (`mm:ss`, supports >99:59), `ENEMIES KILLED`, `DISTANCE` (meters), and `★ NEW HIGH SCORE! ★` (displayed only when score strictly beats stored high score). Buttons: `Restart`, `Endgame`, `Quit`. Run records submitted to `SaveManager` exactly once upon death prior to reveal.
- `SaveManager.gd` (`scripts/managers/SaveManager.gd`): Autoload persistence engine storing offline run records (`high_score`, `longest_survival`, `highest_kills`, `longest_distance`) and user settings (`master_volume`, `sfx_volume`, `fullscreen`) in `user://save.json`. Enforces atomic write via temporary file (`user://save.json.tmp` -> replace), corrupt-safe fallback to defaults without crashing, strict tie rule (`>`), single-write per run guard, and settings application to `AudioServer` and `DisplayServer`.
- Settings & High Score Overlays: Settings overlay features Master Volume slider, SFX Volume slider, Fullscreen toggle, and `Back` button (returns to either Main Menu or still-paused Pause overlay). High Score overlay displays stored high score, longest survival, most kills, and longest distance with `Back` button returning to Main Menu.
- Audio Bus Configuration (`default_bus_layout.tres`): Declares `Master` and `SFX` buses (SFX routing to Master) in `project.godot`.
- CLI Automation Flags: `--autoplay` bypasses `MAIN_MENU` directly into `PLAYING`; `--lifecycle-demo`, `--relaunch-demo`, and `--rework-demo` provide automated verification of the full loop, relaunch persistence, and real in-game upgrade screens.
- Hidden Difficulty Invariant: Difficulty is strictly omitted from all overlays, menus, pause, death, stats, and settings screens.
- Automated Test Suite (`Scenes/tests/TestM9.tscn`): 22/22 behavioral tests passing 100% across 3 consecutive runs covering boot state, title, fresh run, autoplay bypass, pause freeze, continue, pause restart, pause endgame teardown, quit save, upgrade/death ESC precedence, 1.0s death beat, prompt-to-stats transition, stats accuracy and time formatting >99:59, strictly-greater tie rule, persistence across restarts and relaunch, single-write guard, corrupt/missing save fallback, settings immediate application and back routing, high score display, and difficulty omission.
- Regression Suites: TestM1 (100%), TestM2 (100%), TestM3 (100%), TestM4 (15/15), TestM5 (20/20), TestM6 (23/23 with M9 rework Test 23), TestM7 (20/20), TestM8 (20/20) all passing 100%.
- Real Main Scene Run (`Main.tscn` via `run_game.bat`): Full loop execution (`MAIN_MENU` -> `PLAY` -> die -> 1.0s beat -> `GAME OVER` prompt -> Enter -> stats -> `Restart` -> pause -> `Continue` -> `Endgame` -> `MAIN_MENU`), app relaunch verification, and in-game upgrade screen verification (`--rework-demo`).

### Milestone 8 (Boss - COMPLETE - User Sign-Off 2026-11-18)
- `BossData.gd` (`scripts/enemies/BossData.gd`) & `resources/enemies/BossData.tres`: Balance and configuration resource extending `EnemyData` with 1500 base HP, 70 pursuit speed, 30 contact damage, 500 score, 250 XP, 400 charge speed, 0.6s charge duration, 0.8s telegraph, 4.0s radial interval, 12 projectile count, 10 projectile damage, 180 projectile speed, and 2.2 visual scale.
- `Boss.gd` (`scripts/enemies/Boss.gd`) & `Scenes/enemies/Boss.tscn`: CharacterBody2D boss entity extending `EnemyBase` on Collision Layer 4 (mask 3: Player Layer 2 + World Layer 1), using `enemyBlack5.png` at 2.2 scale, CircleShape2D radius 75.0, ContactArea radius 80.0, DeathAudio, and red telegraph flash tween. State machine: `ENTRY`, `PURSUIT` (70 px/s toward player), `TELEGRAPH` (0.8s decelerating, direction locked), `CHARGE` (400 px/s for 0.6s), `DEAD`. Radial attack: 12 projectiles evenly spaced in 360° ring fired every 4.0s. Milestone scaling: `HP = round(1500 * (1 + 0.10 * (milestone_diff - 5)))` and `contact_damage = 30 * (1 + 0.05 * (milestone_diff - 1))`.
- `BossEncounterManager.gd` (`scripts/managers/BossEncounterManager.gd`) & `Scenes/managers/BossEncounterManager.tscn`: Node2D encounter manager wired to `DifficultyManager`, `EnemySpawnManager`, `GameplayHUD`, and `Player`. Enforces boss trigger at every difficulty divisible by 5, single active boss rule, FIFO milestone queuing when boss is alive or in grace, 2.0s post-defeat grace period, doubling normal spawn interval (`is_boss_alive = true`), and clean reset/death shutdown.
- `GameplayHUD.tscn` & `GameplayHUD.gd`: Added top-center `BossPanel` (y=68 to 104, width 460px) with `BossLabel` (`BOSS`) and `BossHPBar` (`ProgressBar` with custom red `StyleBoxFlat_boss_fill`); difficulty remains strictly hidden; wired via `show_boss_bar()`, `update_boss_health()`, and `hide_boss_bar()`.
- `EnemySpawnManager.gd`: Halves normal enemy spawn cadence (doubles interval by 2.0) while `is_boss_alive == true`.
- `World.gd`: Wired `BossEncounterManager`, boss rewards dropping ring (`drop_boss_rewards`) spawning 250 XP orb + all 4 power-ups (Shield, Health, Double Score, Speed Boost) in a 60px ring around boss death position, replacing uncollected same-type power-ups, with exactly-once reward guard.
- Automated Test Suite (`Scenes/tests/TestM8.tscn`): 20/20 behavioral tests passing 100% across 3 consecutive runs covering Diff 5 trigger, single-boss rule, HP formula, pursuit, charge telegraph and dash, direction locking, radial fire and damage, meteor blocking, contact damage scaling, HUD visibility and difficulty omission, rewards and power-up ring, spawn interval doubling, queued milestones with 2.0s grace, player death cleanup, and pause freeze.
- Regression Suites: TestM1 (5 sections/21 assertions), TestM2 (6/6), TestM3 (10/10), TestM4 (15/15), TestM5 (20/20), TestM6 (22/22), TestM7 (20/20) all passing 100%.
- Real Main Scene Run (`Main.tscn` via `run_game.bat`): Continuous execution to Diff 5 (180s+), boss spawn, combat, rewards collection, and telemetry logging.

### Milestone 7 (Difficulty + Power-ups - COMPLETE - User Sign-Off 2026-11-18)
- `DifficultyManager.gd` (`scripts/managers/DifficultyManager.gd`) & `Scenes/managers/DifficultyManager.tscn`: Node2D manager tracking active survival time (paused during level-up upgrade screens), stepping difficulty level every 45s (`current_difficulty` = 1, 2, 3, ...), scaling enemy HP (×[1 + 0.10 × (diff - 1)]), speed (×[1 + 0.05 × (diff - 1)]), contact damage (×[1 + 0.05 × (diff - 1)]), spawn cadence (`1.2 * (1 - 0.08 * (diff - 1))` floored at 0.60s), active cap (+5 per diff, max 45), Swarm bonus (+1 per 2 diffs), dynamic enemy weights table, clean reset on new run, and death shutdown.
- `PowerUp.gd` (`scripts/powerups/PowerUp.gd`) & `Scenes/powerups/PowerUp.tscn`: Area2D collectible on Collision Layer 6 (PowerUps, bitmask 32), monitoring Mask 2 (Player), supporting Shield, Health, Double Score, and Speed Boost types with Kenney textures (`powerupBlue_shield.png`, etc.) and `sfx_shieldUp.ogg` sound. Enforces single-collection guard, 12s uncollected lifetime despawn, and >2400px player distance despawn.
- `EnemyBase.gd` & Enemy Subclasses (`Chaser.gd`, `Swarm.gd`, `Shooter.gd`, `Tank.gd`): Multipliers `hp_multiplier`, `speed_multiplier`, `damage_multiplier` applied in `_ready()` via `apply_difficulty_scaling()` reading live difficulty from `DifficultyManager`.
- `EnemySpawnManager.gd`: Integrated dynamic cadence, active cap, Swarm difficulty bonus, and dynamic weights table from `DifficultyManager`.
- `Player.gd` & `Scenes/player/Player.tscn`: Shield mechanic with `ShieldVisual` sprite (`shield1.png`), absorbing one hit (contact or projectile) with total damage negation, breaking on hit, refreshing timer without stacking hit points; Speed Boost mechanic granting +30% move speed for 10s; death cleanup immediately removing shield and cancelling power-up timers.
- `ScoreManager.gd`: Double Score mechanic doubling both kill score rewards and 5 pts/s survival score rate for 15s.
- `World.gd` & `Scenes/world/World.tscn`: Wired `DifficultyManager`, power-up drop evaluation on enemy death (8% base drop with x1.30 enemy-type bonus: Tank Health, Chaser/Shooter Speed, Swarm Shield).
- `GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn`: `PowerUpsPanel` displaying active indicators and timers for Shield, Speed Boost, and Double Score; Difficulty is strictly hidden from HUD.
- Automated Test Suite (`Scenes/tests/TestM7.tscn`): 20/20 behavioral tests passing 100% across 3 consecutive runs covering difficulty increments, HUD omission, stat multipliers, cadence flooring, cap, Swarm scaling, weights, shield contact/projectile absorption and non-stacking, health healing/clamping, double score rate and kills, speed boost, despawn bounds, single-collection guard, reset isolation, and death cleanup.
- Regression Suites: TestM1 (5 sections/21 assertions), TestM2 (6/6), TestM3 (10/10), TestM4 (15/15), TestM5 (20/20), TestM6 (22/22) all passing 100%.
- Real Main Scene Run (`Main.tscn` via `run_game.bat`): 50.0s continuous execution, 75 kills (55 Swarm, 14 Chasers, 6 Shooters), Lv8, 66 XP, 328.2m dist, 1325 score, stepping to Difficulty 2 at 45.0s, Rapid Laser Lv4, active shield, and clean teardown lines captured.
- `EnemyProjectile.gd` & `Scenes/projectiles/EnemyProjectile.tscn`: Area2D projectile on Layer 16 (mask 3: Player Layer 2 + Obstacle Layer 1), 8 damage, 320 px/s, 3.0s lifetime, bounded to 40 active cap, single-hit damage, post-mortem player protection.
- `Shooter.gd`, `Scenes/enemies/Shooter.tscn`, `ShooterData.tres`: Standoff combatant (30 HP, 85 px/s, 8 contact damage, 30 score, 15 XP) maintaining 240-380 px band around player, firing red projectiles only when line of sight is clear (gated by obstacle raycasts).
- `Swarm.gd`, `Scenes/enemies/Swarm.tscn`, `SwarmData.tres`: Fast lightweight pursuer (15 HP, 150 px/s, 5 contact damage, 10 score, 5 XP) spawning in coordinated groups (3 at start, +1 per 5 levels, max cap 10) with pre-spawn overlap guard (28.0 px candidate check with up to 15 retries).
- `Tank.gd`, `Scenes/enemies/Tank.tscn`, `TankData.tres`: Heavy durable pursuer (160 HP, 55 px/s, 20 contact damage, 50 score, 25 XP).
- `RapidLaser.gd`, `Scenes/weapons/RapidLaser.tscn`, `RapidLaserData.tres`: High-cadence energy weapon (levels 1..7: 10->22 dmg, 0.25s->0.15s interval, 470 px range, 800 px/s projectile speed). Unlockable at player level 5+.
- `SpreadShot.gd`, `Scenes/weapons/SpreadShot.tscn`, `SpreadShotData.tres`: Spread energy weapon (levels 1..7: 14->24 dmg, 0.90s->0.60s interval, 3 to 5 bolts, 450 px range, 25° cone) with independent per-bolt line-of-sight evaluation. Unlockable at player level 5+.
- `WeaponController.gd`: Mode-based primary attack system (`active_mode()`, `equip_mode()`, `cycle_mode()`). Starts with Basic Laser. Equipping Rapid Laser or Spread Shot permanently removes Basic Laser (no return path). `<Tab>` action cycles `Rapid ↔ Spread`. Combined mode activates when both Rapid and Spread reach ability level 7, applying 50% attack reduction and permanently replacing separate modes.
- `ProgressionManager.gd`: Upgrade pool enforces unlock cards for Rapid Laser and Spread Shot only appear at player level 5+. Equipping either permanently sets `is_basic_removed = true`, pruning all Basic Laser cards. Offers Combined mode card when both Rapid and Spread reach level 7.
- `EnemySpawnManager.gd`: Fixed-weight roster implementation (Chaser 55%, Swarm 25%, Shooter 15%, Tank 5%), dynamic Swarm group sizing `clampi(3 + int(lvl / 5), 3, 10)` with overlap rejection guard, strictly bounded by 25 active cap.
- `ScoreManager.gd`: Per-enemy-type kill tracking (`get_kills_by_type()`), data-driven scoring per EnemyData.
- `World.gd`: Defensive XP orb overlap check ensuring strictly one collectable orb per enemy death.
- `GameplayHUD.tscn` & `GameplayHUD.gd`: WeaponsPanel HUD element displaying current active attack mode only (`MODE: BASIC`, `MODE: RAPID [Tab: SPREAD]`, `MODE: SPREAD [Tab: RAPID]`, `MODE: COMBINED`).
- Automated Test Suite (`Scenes/tests/TestM6.tscn`): 22/22 behavioral tests passing 100% across 3 consecutive runs covering modes, level-5 unlocks, Tab cycling, Combined unlock, Swarm group sizing, overlap guard, Shooter/Tank behaviors, ability stacking, and one-orb rewards.
- Regression Suites: TestM1 (5 sections/21 assertions), TestM2 (6/6), TestM3 (10/10), TestM4 (15/15), TestM5 (20/20) all passing 100%.
- Real Main Scene Run (`Main.tscn` via `run_game.bat`): 35.0s continuous execution, 36 kills (8 Chasers, 28 Swarm), Lv5, 62 XP, 204.6m dist, 655 score, Rapid Laser unlock and Basic Laser removal demonstrated, verbatim exit teardown lines captured.

### Milestone 0 (Foundation)
- Repository inspected and documented.
- Folder structure established.
- Documentation files created.
- `GameManager` and `SaveManager` Autoload stubs created.
- Input actions declared in `project.godot`.
- Minimal scenes created.

### Milestone 1 (Player Prototype)
- `HealthComponent.gd` — reusable health component with full signal API.
- `Player.gd` — movement, damage, knockback, invulnerability, death.
- `Player.tscn` — CharacterBody2D scene with Camera2D, green ship sprite (`playerShip1_green.png`), audio players, and on-screen test HUD.
- `TestObstacle.gd` + `TestObstacle.tscn` — prototype hazard with brown meteor sprite (`meteorBrown_big1.png`).
- `PlaceholderWorld.tscn` — updated with green player ship, meteor obstacles, boundary walls, and tiled dark starry background (`darkPurple.png`).
- Audio feedback integrated: damage sound (`sfx_shieldDown.ogg`) and death sound (`sfx_lose.ogg`).
- On-screen test HUD (`CanvasLayer`) showing live HP, status, and controls.
- `Main.tscn` — corrected Godot 4 format, startup scene configured via `run/main_scene`.
- `project.godot` — fixed, input map added, autoloads configured.
- Automated test suite (`Scenes/tests/TestM1.tscn`) passing 100% of logic tests.
- All directory structure complete.
- Documentation updated (ARCHITECTURE, TESTING, CHANGELOG, PROCESS_STATUS).

### Milestone 2 (Infinite World)
- `WorldConfig.gd` (`scripts/world/WorldConfig.gd`): Centralized authoritative configuration for chunk dimensions (`1024x1024`), load radius (`2`), unload retention radius (`3`), obstacle density (`4..7`), safe spawn exclusion radius (`250 px`), and pixel-to-meter scaling (`50.0 px/m`).
- `Obstacle.gd` & `Scenes/world/obstacles/Obstacle.tscn`: Procedural hazard entity supporting 6 visual variants (`meteorBrown_big1`, `meteorBrown_big2`, `meteorBrown_med1`, `meteorBrown_med3`, `meteorBrown_small1`, `meteorBrown_tiny1`) with fitted circular collisions and damage triggers.
- `Chunk.gd` & `Scenes/world/Chunk.tscn`: Reusable chunk scene with seamless tiled dark space texture (`darkPurple.png`), isolated container hierarchy, and deterministic obstacle generation via coordinate/seed hashing.
- `ChunkManager.gd` (`scripts/world/ChunkManager.gd`): Active chunk dictionary lifecycle manager, target coordinate tracking, hysteresis unload bounds (`[25..49]`), and cumulative distance calculation.
- `World.tscn` (`Scenes/world/World.tscn`): Root infinite world scene instantiating `ChunkManager` and `Player`.
- `Main.tscn` (`Scenes/main/Main.tscn`): Updated startup root instantiating `World.tscn`.
- `Player.tscn`: Extended with real-time Milestone 2 debug HUD overlay displaying Player Position, Chunk Coordinate, Active Chunk Count, Cumulative Distance (m), and HP.
- Test Suite (`Scenes/tests/TestM2.tscn`): 6 comprehensive automated tests verifying coordinates, negative flooring, determinism, safe spawn zone, chunk manager bounding, and cumulative distance. 100% pass rate.
- M1 regression suite (`Scenes/tests/TestM1.tscn`): 100% pass rate.

### Milestone 3 (Chaser + Basic Laser)
- `EnemyData.gd` (`scripts/enemies/EnemyData.gd`): Data-driven Resource defining enemy parameters (`max_health = 40.0`, `move_speed = 105.0`, `contact_damage = 10.0`).
- `EnemyBase.gd` & `Scenes/enemies/EnemyBase.tscn`: Reusable CharacterBody2D base class with HealthComponent integration, hit flash visual tween, death signaling (`enemy_died`), and deferred collision cleanup.
- `Chaser.gd` & `Scenes/enemies/Chaser.tscn`: Chaser enemy variant with red starfighter visual (`enemyRed1.png`), 105 px/s player pursuit, circle collision (r=32), dedicated `ContactArea` applying 10 contact damage via player damage API, and death audio (`sfx_twoTone.ogg`).
- `WeaponData.gd` (`scripts/weapons/WeaponData.gd`): Data-driven Resource for weapon balance parameters (`damage = 20.0`, `fire_interval = 0.80`, `range_radius = 520.0`, `projectile_speed = 700.0`).
- `TargetingSystem.gd` (`scripts/weapons/TargetingSystem.gd`): Pure static utility acquiring the nearest valid, living enemy in group `"enemies"` within range.
- `PlayerProjectile.gd` & `Scenes/projectiles/PlayerProjectile.tscn`: Area2D projectile with green laser visual (`laserGreen04.png`), capsule collider (r=6, h=36), straight 700 px/s trajectory, automatic hit response against Layer 3 Enemies and Layer 1 World obstacles, and automatic range/lifetime cleanup.
- `BasicLaser.gd` & `Scenes/weapons/BasicLaser.tscn`: Starting player weapon automatically targeting nearest enemy within 520 px, spawning projectiles in decoupled `Entities/Projectiles` container, and playing `sfx_laser1.ogg`.
- `WeaponController.gd` (`scripts/weapons/WeaponController.gd`): Player child component managing weapon inventory and targeting queries.
- `World.tscn` (`Scenes/world/World.tscn`): Configured with decoupled `Entities/Enemies` and `Entities/Projectiles` containers and 3 controlled test Chasers.
- `Player.tscn` & `Player.gd`: Attached `WeaponController`, added player to group `"player"`, and upgraded on-screen HUD to display live combat metrics (target name, distance, HP, laser cooldown, enemies alive).
- Test Suite (`Scenes/tests/TestM3.tscn`): 10 comprehensive automated tests verifying nearest target selection, range exclusion, two-hit death (40 -> 20 -> 0 HP), dead target reference clearance, projectile cleanup, contact damage & invulnerability, speed relationship, 140° upper spawn sector math, player target-facing rotation (+PI/2 offset), and 30% Chaser scale/collider reduction. 100% pass rate.
- Full regression suites (`Scenes/tests/TestM1.tscn` and `Scenes/tests/TestM2.tscn`): 100% pass rate.

### Milestone 4 (Enemy Spawning + Score & Follow-up Navigation/Rate Tuning)
- `ChaserData.tres`: EnemyData resource defining `score_value = 20`, `max_health = 40.0`, `move_speed = 105.0`, `contact_damage = 10.0`.
- `EnemySpawnManager.gd` & `Scenes/managers/EnemySpawnManager.tscn`: Timed 1.2s cadence, 25 max active cap, upper 140° arc, safe rect ray exit, shape collision check against layers 1/2/3, and 2400px despawn.
- `ScoreManager.gd` & `Scenes/managers/ScoreManager.tscn`: 5 pts/s survival, 1 pt per 5m distance, 20 pts per kill, exactly-once kill reward guard (`_rewarded_enemy_ids`).
- `GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn`: Minimal sci-fi HUD with animated health bar, current score, and formatted elapsed survival time (`MM:SS` / `HH:MM:SS`).
- `World.gd` & `Scenes/world/World.tscn`: Production wiring of run managers and HUD, player death freeze handling.
- `ObstacleAvoidance.gd` (`scripts/enemies/ObstacleAvoidance.gd`): Reusable local obstacle avoidance and routing helper (M4-NAV-01); detects Layer 1 World obstacles using body-width clearance (`body_radius = 23.0`, `safety_margin = 6.0`), computes tangential detours with 6° buffer angle, latches avoidance side to avert oscillation, and resumes direct pursuit.
- `Chaser.gd`: Wired `ObstacleAvoidance`, routes around meteors toward player, respects 105 px/s max speed cap, and rotates ship nose toward movement direction.
- `BasicLaser.gd` & `WeaponData.gd`: Increased Basic Laser firing rate by 20% (M4-RATE-01), tuning `fire_interval = 2.0 / 3.0` (~0.667s, 1.50 shots/s). Damage 20, range 520, speed 700 preserved.
- Test Suite (`Scenes/tests/TestM4.tscn`): 15 automated unit/integration tests covering all M4 criteria plus M4-NAV-01 (collinear, off-center, multi-obstacle, open pursuit, obstacle removal recovery, speed cap) and M4-RATE-01 (cadence 4 shots/2.0s, idle, death shutdown) (100% pass rate).
- Full regression suites (`TestM1.tscn`, `TestM2.tscn`, `TestM3.tscn`): 100% pass rate.
- Main scene runtime verification (`run_game.bat`): clean execution, no crashes, enemies route around meteors, kills accumulating.

### Milestone 5 — XP, Level-ups, Upgrades & Line of Sight (COMPLETE — User Sign-Off 2026-11-14)
- **M5-LOS-01 (Line of Sight Rule)**: `TargetingSystem.gd` and `BasicLaser.gd` evaluate line of sight against Layer 1 (World obstacles) using primary center ray and 6.0 px lateral corridor rays. Nearest unobstructed target prioritized; occluded targets bypassed or cleared at fire time; FACE-01 idle forward facing (upward, rotation = 0) preserved when all targets occluded.
- **M5-01 (XP Orbs & Level Progression)**: `XPOrb.gd` & `Scenes/progression/XPOrb.tscn` drop at enemy death positions (10 XP via `ChaserData.tres`) on Layer 6 with friendly green/cyan flare (`laserGreen14.png`) and `sfx_zap.ogg` pickup audio. Single-collection guard prevents duplicate awards; despawning enemies drop 0 XP; uncollected orbs despawn cleanly if player travels >2400px away or after 120s max lifetime. `ProgressionManager.gd` & `Scenes/managers/ProgressionManager.tscn` run-scoped progression starts at Lv1 with 0 XP, threshold formula `int(round(20.0 + 10.0 * pow(float(level - 1), 1.25)))` (20, 30, 44, 59, 77, 95 XP), exact overflow preservation, and multi-level queuing.
- **M5-02 (Upgrade Choice Pool & Pause Flow)**: 3 distinct valid choices presented per level-up with keyboard (1/2/3) and mouse click support. Pauses gameplay tree (`process_mode = PROCESS_MODE_ALWAYS` on UI/ProgressionManager), sequences queued level-ups while paused, and unpauses after final choice. Basic Laser Lv1-5 upgrades (Lv1: 20 dmg, 1.50 shots/s; Lv2: 28 dmg / +40%; Lv3: 28 dmg, 2.00 shots/s / 0.50s / +33.3% rate; Lv4: dual parallel bolts with ±12.0 px offset and independent bolt LOS; Lv5: 36 dmg / +28.6%, 2.50 shots/s / 0.40s / +25% rate), player stat upgrades (move speed +30 px/s with normalized diagonals, max HP +25 with proportional heal), deterministic fallbacks (Field Repairs +25 HP, Data Bounty +100 score).
- **M5-03 (GameplayHUD Progression Integration)**: `GameplayHUD.gd` & `Scenes/ui/GameplayHUD.tscn` integrated with player level label (`LV %d`), animated XP progress bar, textual XP progress (`XP %d / %d`), and 3-card upgrade overlay. Player death precedence immediately dismisses upgrade UI, unpauses tree, and blocks post-mortem XP/upgrades. Responsive layout anchors configured; layout reviewed during the user playtest (2026-11-14).
- **M5-04 (Automated Test Suite)**: `Scenes/tests/TestM5.tscn` expanded to 20 comprehensive behavioral tests covering LOS (Tests 1-10), XP drop, collection, and orb lifecycle (Tests 11-13), upgrade choices & pause flow (Tests 14-17), death precedence & HUD sync (Tests 18-19), and fresh run isolation (Test 20). 100% pass rate (20/20) across 3 consecutive runs. Zero regression in TestM1 (5/5), TestM2 (6/6), TestM3 (10/10), TestM4 (15/15) (all 100%).
- **M5-05 (Real Main Scene Runtime Verification)**: Executed `run_game.bat` against canonical main scene `Scenes/main/Main.tscn` (35.0s, 26 kills, 200.5m dist, 5 level-ups reaching Lv6, 5 upgrades chosen and applied with exact effects verified, 0 crashes, 0 gameplay errors; exit teardown warnings 4 ObjectDB / 2 resources recorded). User playtest passed 2026-11-14.
- **M5-06 (Cleanup & Documentation Sync)**: Unused file audit completed (manifest: "none"); all 8 documentation files fully synchronized.
- **M5-07 (User Visual Playtest Acceptance)**: COMPLETE — user confirmed "M5 playtest passed" on 2026-11-14.

## Next Phase
- All planned milestones (0–10) are COMPLETE. No Milestone 11 is authorized.
- Post-release work, if requested later, would be a new milestone with its own requirements.

## Not Started
- None. Milestone 10 rework R1–R3 is complete and user-accepted.

## Known Issues

### Critical
- None.

### High
- None.

### Medium
- None.

### Low
- `TestObstacle.tscn` remains in repository as a legacy M1 asset; M2 world uses `Scenes/world/obstacles/Obstacle.tscn`.
- Visual seam between tiled background and adjacent chunk textures is imperceptible due to seamless `darkPurple.png`, but high-speed parallax layers will be considered in future polish.
- Dense/fully enclosed maze-like obstacle configurations (unreachable target) gracefully fall back to collision-safe sliding/retrying (documented limitation; sparse procedural world ensures open paths).

## Technical Debt
- Single run seed is currently randomized at runtime or configurable; full user seed input hook will be tied into the future main menu / save system.
- Projectile and enemy allocation currently uses dynamic instantiation/freeing; object pooling can be introduced cleanly in Milestone 4 or 5 when enemy density reaches hundreds of entities.

## Next Milestone
- Milestone 6 — Full V1 Combat (Additional enemy archetypes, weapon unlocks, and full combat loop).

## Last Verified State
- **Static Validation**: PASSED. Godot headless editor scan completed with 0 errors, 0 warnings.
- **Renderer Verification**: PASSED. Both Forward+ (D3D12) and GL Compatibility (OpenGL 3.3.0) launch cleanly on NVIDIA GeForce RTX 3050 Laptop GPU.
- **Automated Integration Tests**: PASSED (100%).
  - `Scenes/tests/TestM3.tscn` (10/10 tests passed).
  - `Scenes/tests/TestM2.tscn` (6/6 tests passed).
  - `Scenes/tests/TestM1.tscn` (all tests passed).
- **Interactive Runtime Verification**: PASSED. Canonical main scene (`Scenes/main/Main.tscn`) runs cleanly via `run_game.bat` and Antigravity `Run Main Game` profile. Smooth Chaser pursuit from 140° upper arc, green player ship rotates to face target (+PI/2 offset), auto-targeting nearest enemy within 520 px, laser projectile straight trajectory, two-hit enemy death sequence, clean entity removal, player contact damage & invulnerability, 30% reduced Chaser scale and colliders, decoupled infinite world chunk traversal.
