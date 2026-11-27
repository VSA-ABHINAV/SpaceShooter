# GAME_DESIGN.md

## Frozen design decisions (Milestone 0 scope)

- **Genre**: 2D top‑down neon sci‑fi endless survival roguelite.
- **Perspective**: Top‑down 2D.
- **Core Loop**: Player moves, automatic combat, earn XP, level up, choose upgrades, continue until death; then restart.
- **Controls**: Desktop – WASD and Arrow keys for movement; actions `move_up`, `move_down`, `move_left`, `move_right`, `pause`.
- **Combat**: Automatic – player attacks nearest enemy automatically (not implemented yet).
- **Weapons**: Basic Laser (starting weapon), Rapid Laser, Spread Shot – data‑driven configuration planned.
- **Enemies**: Chaser, Swarm, Shooter, Tank – placeholder for later.
- **World**: Chunk‑based procedural generation, each chunk 1024×1024 px (future).
- **Health**: Max HP 100, collision invulnerability 0.75 s, obstacle damage ≈15.
- **XP & Progression**: Enemies drop XP → level up → upgrade selection.
- **Power‑ups**: Shield, Health, Double Score, Speed Boost (future).
- **Scoring**: Survival time, kills, distance (future).
- **Difficulty**: Hidden, scales with survival time (future).
- **Bosses**: Every 5 difficulty levels (future).
- **Menus & Save**: HUD, pause, game‑over, high‑score persistence (future).
- **Mobile**: Same movement system via touch joystick (future).

### Balance values (initial placeholders)
- Max HP: 100
- Move speed: 280 px/s
- Invulnerability time: 0.75 s
- Obstacle damage: 15
- No health regen.

These numbers are **not** immutable; they will be tuned later via data resources.

## Scope for Milestone 0
Only project foundation is created. No gameplay code beyond minimal stubs. All listed systems are documented but not implemented.

---

## Implemented Design (Milestones 1–4 Evolution)

### Milestone 1: Player Prototype
- Player movement: 280 px/s with normalized multi-axis diagonal clamping.
- Health: 100 max HP via `HealthComponent`, 0.75s invulnerability window with blink shader, 400 px/s directional knockback decaying at factor 8.0.
- Hazards: Procedural/static obstacles dealing damage on contact.

### Milestone 2: Infinite World
- Procedural chunk generation (1024×1024 px chunks, 50 px/meter scaling).
- Load radius 2 chunks (5×5 active grid), unload retention radius 3 chunks.
- Deterministic obstacle placement using coordinate hashing with 250 px safe player spawn exclusion.

### Milestone 3: First Combat Loop & Polish
- Enemy: Chaser ship (40 HP, 105 px/s pursuit, 10 contact damage, 0.7 visual scale, 22.4 px body collider).
- Weapon: Basic Laser (520 px targeting range, nearest valid enemy target selection; baseline 0.80s interval).
- Projectiles: Green laser bolts (700 px/s straight trajectory, 20 damage, despawns at max range or obstacle impact).
- Facing: Player visual rotates toward active target (+PI/2 offset) and returns forward (upward, rotation = 0) when idle (FACE-01).

### Milestone 4: Enemy Spawning, Score, HUD & Follow-up Tuning
- Timed Spawner: `EnemySpawnManager` triggers every 1.2s, capping active living enemies at 25.
- Directional Arc: Spawns in upper 140° sector (-160° to -20° relative to player), outside visible camera rectangle (+80px margin), strictly inside active chunks and collision-free (layers 1/2/3).
- Despawn: Distant enemies (>2400px from player) despawn cleanly with zero score reward.
- Scoring: `ScoreManager` accumulates survival score (5 pts/s), distance score (1 pt per 5m traveled, monotonic), and kill score (20 pts per Chaser via `ChaserData.tres`). Exactly-once reward guard prevents duplicate kill points.
- Freeze on Death: Player death immediately halts spawner cadence, distance updates, and survival timer accumulation. Synchronous weapon shutdown halts firing.
- Minimal Sci-Fi HUD: `GameplayHUD` (`CanvasLayer`) displays live health bar/label, current score, and formatted survival time (`MM:SS` / `HH:MM:SS`). Prototype `TestUI` decoupled via `@export var show_debug_ui: bool = false`.
- Meteor Obstacle Routing (M4-NAV-01): Chaser enemies detect blocking circular meteors ahead via body-width clearance query (`ObstacleAvoidance.gd`), navigating along tangential detours with 6° buffer angle, latched left/right choices, and resuming direct pursuit once clear. 105 px/s speed cap strictly enforced.
- 20% Faster Basic Laser (M4-RATE-01): `fire_interval` tuned from 0.80s (1.25 shots/s) to `2.0 / 3.0` (~0.667s, 1.50 shots/s). Damage (20), range (520), and projectile speed (700) preserved.

### Milestone 5: Progression, Upgrades & Line of Sight
- Line of Sight Combat Rule (M5-LOS-01): The player only attacks enemies with an unobstructed direct line of sight against solid World obstacles (meteors, Layer 1). Occluded enemies are never fired upon; if the nearest enemy is blocked, the weapon targets the nearest unobstructed enemy in range. If all enemies are blocked, no weapon target is acquired and the player ship returns to upward forward facing (FACE-01). Clearance definition: center ray plus lateral corridor clearance rays matching projectile radius (6.0 px). Authoritative line of sight recheck is executed at the exact firing moment.
- XP Orbs & Collection (M5-01): Chaser enemies drop an XP orb at their death location (10 XP via `ChaserData.tres`). Orbs appear on Layer 6 (PowerUps), rendered with friendly green/cyan flare (`laserGreen14.png`). Single-collection guard prevents double awards; pickups trigger `sfx_zap.ogg`. Despawning enemies drop 0 XP. Uncollected orbs despawn cleanly if player travels >2400px away (matching spawner despawn radius) or after 120s max lifetime.
- Progression Scaling & Levels (M5-01): Level 1 starts with 0 XP. Next level requirement follows `int(round(20.0 + 10.0 * pow(float(level - 1), 1.25)))` (Lv1->2: 20 XP; Lv2->3: 30 XP; Lv3->4: 44 XP; Lv4->5: 59 XP). Exact overflow XP is retained; multi-level gains are queued.
- Upgrade Selection & Pause Flow (M5-02): Level-up freezes gameplay (`get_tree().paused = true`) and displays a 3-card upgrade selection panel. Upgrades are chosen via keyboard keys [1], [2], [3] or mouse clicks. Queued level-ups present additional 3-card sets sequentially while paused; gameplay unpauses after the final choice.
- Upgrade Tracks:
  - Basic Laser (Lv1-5): Lv1 (20 dmg, 1.50 shots/s, 2/3s interval), Lv2 (+40% dmg: 28 dmg, 1.50 shots/s), Lv3 (+33.3% fire rate: 28 dmg, 2.00 shots/s, 0.50s interval), Lv4 (Twin parallel lasers with ±12.0 px lateral offset; 28 dmg, 2.00 shots/s, each bolt evaluated independently for LOS), Lv5 (+28.6% dmg over Lv4: 36 dmg, +25% fire rate over Lv4: 2.50 shots/s, 0.40s interval, dual bolts).
  - Ion Thrusters (Lv1-4): +30 px/s move speed each tier (diagonal normalization preserved).
  - Reinforced Hull (Lv1-4): +25 max HP each tier with proportional heal clamped to max HP.
  - Fallbacks (always available when standard tracks maxed): Field Repairs (+25 HP heal clamped to max) and Data Bounty (+100 score).
- Progression HUD Integration (M5-03): `GameplayHUD` displays player level (`LV %d`), animated XP progress bar, and textual XP progress (`XP %d / %d`). Death takes precedence: upgrade menu is dismissed immediately, tree unpauses, and dead runs reject further XP/upgrades.

### Milestone 6: Full V1 Combat Roster (Separated Levels Rework, Attack Modes, Enemies & Sizing)
- **Separated Player Level vs. Ability Level**:
  - Player level increments via XP thresholds (`20 + 10 * (L - 1)^1.25`).
  - Base-stat compounding scaling: Every player level increases base stats by **2.5% compounding**:
    - `attack_damage = base_attack_damage * (1.025)^(L - 1)` (base 20.0)
    - `max_health = (base_max_hp * (1.025)^(L - 1)) + bonus_max_hp` (base 100.0)
    - `move_speed = (base_move_speed * (1.025)^(L - 1)) + bonus_move_speed` (base 280.0)
  - **Basic Laser**: Has no ability levels and no upgrade cards in the pool. It scales purely via player-level base stat scaling. Permanently converted into the chosen ability for the run once Rapid or Spread is selected.
  - **Ability Levels (1..7) & Upgrade Cards**: Rapid Laser and Spread Shot feature distinct ability levels from 1 to 7. Upgrade cards display only their own ability level (`LV x/y`); player level remains strictly in the top-left HUD label. Stat tracks (`speed_level` and `max_health_level`) initialize to 0 and reset to 0 on new run/restart (M9-R6); their first offer displays `LV 1/4`, advancing through `2/4`, `3/4`, and `4/4` (+120 px/s / +100 HP max caps across four purchases) before leaving the pool. One-shot utility cards (Field Repairs, Data Bounty, Combined Mode) display `SPECIAL`.
- **Attack-Mode System (M6-05 & M9-Rework)**:
  - Mode-based primary attack system: only the active mode auto-targets and fires.
  - Run starts with `Basic Laser` as the sole active mode.
  - Rapid Laser and Spread Shot unlock cards appear in the upgrade selection pool only at player level 5+.
  - Choosing Rapid Laser or Spread Shot permanently converts Basic Laser into the chosen ability for the remainder of the run (no return path); all Basic Laser upgrade cards are pruned from the pool.
  - Cycle Mode: `<Tab>` action cycles `Rapid ↔ Spread ↔ Rapid` between unlocked modes.
  - Combined Mode with 60% Component Damage: Unlocks when both Rapid Laser and Spread Shot reach ability level 7. Once activated, only Combined mode is visible and usable; individual Rapid and Spread modes are permanently merged. Both weapon components fire with 60% component damage (`damage *= 0.60`).
  - Damage Formula: `weapon_damage = table_damage(ability_level) * pow(1.05, float(ability_level - 1)) * pow(1.025, float(player_level - 1)) * (0.6 if is_combined else 1.0)`. Flat stat cards do not compound.
  - Facing orientation smoothly targets nearest valid enemy within range of the active mode, returning forward (upward) when idle.
  - On player death, `WeaponController` stops all firing synchronously.
- **Weapon Balance Roster**:
  - `Basic Laser`: Base 20 damage, 0.667s interval (1.50 shots/s), 520 px range, 700 px/s speed. Scales only via player-level base stats (`20.0 * 1.025^(player_level - 1)`). Permanently converted once another mode is chosen.
  - `Rapid Laser (Lv1..7)`: Base table damage 15.0 -> 27.0 (Lv1=15, Lv2=17, Lv3=19, Lv4=21, Lv5=23, Lv6=25, Lv7=27), fire interval 0.250s -> 0.150s (4.00 -> 6.67 shots/s), 470 px range, 800 px/s speed, 1 bolt. Multiplied by +5% compounding ability stack bonus (`1.05^(ability_level - 1)`) and player level scaling.
  - `Spread Shot (Lv1..7)`: Base table damage 14.0 -> 24.0 per bolt, fire interval 0.90s -> 0.60s (1.11 -> 1.67 shots/s), 3 to 5 bolts across a 25° total cone, 450 px range, 700 px/s speed. Multiplied by +5% compounding ability stack bonus (`1.05^(ability_level - 1)`) and player level scaling. Each bolt evaluates line of sight independently; occluded bolts are skipped while clear bolts fire.
  - `Combined Mode`: Fires both Rapid Laser and Spread Shot patterns simultaneously with 60% component damage on each weapon (`damage *= 0.60`).
- **Enemy Roster & Balance**:
  - `Chaser`: 40 HP, 105 px/s, 10 contact damage, 20 score, 10 XP. Direct pursuer with obstacle navigation.
  - `Swarm`: 15 HP, 150 px/s, 5 contact damage, 10 score, 5 XP. Fast lightweight group pursuer. Group size: exactly 3 at run start, +1 per 5 player levels (`clampi(3 + int((lvl - 1) / 5), 3, 10)`), capped at 10 max. Coordinated group attack. Pre-spawn overlap guard detects positions within 28.0 px of existing group units and re-rolls up to 15 times to prevent invisible stacked duplicates.
  - `Shooter`: 30 HP, 85 px/s, 8 contact damage, 30 score, 15 XP. Standoff attacker maintaining a 240-380 px band around the player. Gated by obstacle line-of-sight raycasts; fires red enemy projectiles only when line of sight is clear.
  - `Tank`: 160 HP, 55 px/s, 20 contact damage, 50 score, 25 XP. Heavy, durable pursuer.
- **Enemy Projectiles (M6-02)**:
  - Fired by Shooter enemies on Collision Layer 16 (mask 3: World Layer 1 + Player Layer 2).
  - Trajectory: straight toward player with speed 320 px/s, deals 8 damage to player, frees immediately on contact. Blocked by Layer 1 meteors.
  - Lifetime: 3.0s (or 800 px distance). Global active cap: 40 active projectiles. Post-mortem protection prevents damage to a dead player.
- **Spawner Roster & Group Spawning (M6-06)**:
  - Spawner employs fixed weights: Chaser 55%, Swarm 25%, Shooter 15%, Tank 5%.
  - Swarm spawn events create dynamic groups (`clampi(3 + int((lvl - 1) / 5), 3, 10)`), strictly bounded by the 25 max active enemy cap.
  - All enemies award data-driven score and XP upon death; despawn at >2400 px awards nothing.
  - Strictly one XP orb drops per enemy death (`xp_value = score_value / 2`: Swarm=5, Chaser=10, Shooter=15, Tank=25).
- **Progression Integration & HUD (M6-07)**:
  - `unlock_rapid` and `unlock_spread` cards appear only at player level 5+.
  - `unlock_combined` card appears only when both Rapid and Spread are level 7.
  - GameplayHUD displays current active attack mode only (`MODE: BASIC`, `MODE: RAPID [Tab: SPREAD]`, `MODE: SPREAD [Tab: RAPID]`, `MODE: COMBINED`). Tab cycle is reflected in the HUD label.

### Milestone 7: Difficulty Scaling & Power-Ups
- **Hidden DifficultyManager**:
  - Pacing steps every **45 seconds** of active survival time (paused during level-up upgrade screens).
  - Difficulty is **strictly hidden** from the HUD (no text, level, or indicator); player infers difficulty through rising spawn intensity and score acceleration.
  - Resets to Difficulty 1 on each fresh run.
- **Enemy Scaling Multipliers**:
  - `HP Multiplier`: `1.0 + 0.10 * (difficulty - 1)` (e.g. Diff 2: x1.10, Diff 5: x1.40).
  - `Speed Multiplier`: `1.0 + 0.05 * (difficulty - 1)` (e.g. Diff 2: x1.05, Diff 5: x1.20).
  - `Contact Damage Multiplier`: `1.0 + 0.05 * (difficulty - 1)` (e.g. Diff 2: x1.05, Diff 5: x1.20).
- **Spawn Scaling**:
  - `Spawn Cadence`: `1.2 * (1.0 - 0.08 * (difficulty - 1))`, strictly floored at **0.60 seconds**.
  - `Active Enemy Cap`: `25 + 5 * (difficulty - 1)`, capped at **45 enemies**.
  - `Swarm Group Difficulty Bonus`: `+1 per 2 difficulty levels` (`int((diff - 1) / 2)`), added on top of player-level scaling.
- **Dynamic Enemy Weights**:
  - Weights shift dynamically as difficulty increases, keeping Swarm prominent and Tank rare:
    - Difficulty 1: Chaser 30% / Swarm 45% / Shooter 20% / Tank 5%
    - Difficulty 2: Chaser 25% / Swarm 45% / Shooter 22% / Tank 8%
    - Difficulty 3: Chaser 20% / Swarm 45% / Shooter 25% / Tank 10%
    - Difficulty 4: Chaser 15% / Swarm 45% / Shooter 30% / Tank 10%
    - Difficulty 5+: Chaser 10% / Swarm 45% / Shooter 35% / Tank 10%
- **Power-Up System**:
  - **Shield**: 10s duration. Visual blue shield sprite overlay on player ship (`shield1.png`). Absorbs **exactly one hit** (either contact damage or enemy projectile hit). Incoming damage is completely negated (player takes 0 damage). Shield breaks upon absorbing the hit. Does not stack hit points (timer refreshes on pickup).
  - **Health Pickup**: Instantly restores **+25 HP**, clamped strictly to player's current `max_health`.
  - **Double Score**: 15s duration. Doubles both enemy kill score rewards and the 5 pts/s survival score rate (`10 pts/s`). Timer refreshes on re-collection.
  - **Speed Boost**: 10s duration. Multiplies player movement speed by **+30%** (`move_speed = base_scaled * 1.30`). Timer refreshes on re-collection.
- **Drop Mechanics**:
  - Evaluated on enemy death in `World.gd`.
  - Base drop rate: **8%** across all 4 power-up types.
  - Enemy-type bonus roll: **+30% relative weighting** (`randf() < 0.08 * 0.30 = 0.024` rolled first for preferred type):
    - Tank: Health
    - Chaser / Shooter: Speed Boost
    - Swarm: Shield
  - Single-collection guard prevents duplicate collection.
  - Despawns after **12.0 seconds** if uncollected or if player distance exceeds **2400.0 px**.
- **HUD & UI**:
  - `PowerUpsPanel` displays live active status and timers for Shield, Speed Boost, and Double Score.
  - Difficulty is strictly omitted from the HUD.
### Milestone 8: Boss Encounter System
- **Boss Encounter Timing & Frequency**:
  - Triggers every **5 hidden difficulty levels**: Diff 5 (3:00 / 180s), Diff 10 (6:45 / 405s), Diff 15 (10:30 / 630s), etc.
  - **Single Active Boss Rule**: Only one boss is active at any time.
  - **Milestone Queuing**: If a milestone is crossed while a boss is alive or during grace, it is pushed to a FIFO queue (`queued_milestones`).
  - **Grace Period**: 2.0s post-defeat grace period before spawning the next queued boss. Normal spawn cadence restores during grace.
  - **Milestone HP Basis**: Queued bosses compute max HP from the difficulty milestone that queued them (`round(1500 * (1 + 0.10 * (milestone_diff - 5)))`), not spawn-time difficulty.
- **Boss Stats & Balance**:
  - Base HP: **1,500** at Diff 5 (+10% per difficulty milestone above Diff 5: Diff 10 = 2250 HP, Diff 15 = 3000 HP, Diff 20 = 3750 HP).
  - Pursuit Speed: **70 px/s**.
  - Contact Damage: **30** base (scaled per M7 contact damage multiplier for milestone difficulty: Diff 5 = 36.0 dmg, Diff 10 = 43.5 dmg).
  - Visual: `enemyBlack5.png` at **2.2 scale** (non-green, visually distinct from player ship).
  - Body Collider: CircleShape2D radius **75.0 px**; ContactArea radius **80.0 px**.
- **Combat Behavior & Charge Cycle**:
  - Attack cycle lasts ~4.0s: 3.0s pursuit -> 0.8s telegraph -> 0.6s charge.
  - Telegraph: Visible red flashing cue for **0.8 seconds**; boss decelerates. **Charge direction is strictly locked** at telegraph onset toward player position at that moment.
  - Charge: Dashes at **400 px/s for 0.6 seconds** in the locked direction (does not home; player can evade).
  - Obstacles: Boss collides with solid Layer 1 meteors; does not phase through them.
  - Radial Projectile Attack: Fires **12 projectiles** evenly spaced in a 360° ring every **4.0 seconds**. Each projectile deals **10 damage** at **180 px/s** speed (Layer 16 `EnemyProjectiles`). Projectiles are blocked and consumed by Layer 1 meteors; shares 40-cap.
  - Pause & Death: Freezes during level-up selection and pause. All boss projectiles clear immediately upon boss death or player death.
- **Boss HUD Bar**:
  - Dedicated `BossPanel` at top-center (`BOSS` label, red fill `ProgressBar`, live current/max HP).
  - Appears on boss spawn; updates dynamically on damage; hides on boss defeat/death.
  - Difficulty remains **strictly hidden** from the HUD.
- **Encounter Gating & Rewards**:
  - Normal enemy spawn cadence is halved (interval doubled: `cadence * 2.0`) while a boss is alive.
  - Score Reward: **500 score** (doubled to 1000 if Double Score is active).
  - XP Reward: **250 XP** delivered in exactly one XP orb.
  - Power-Up Drops: Spawns **all four power-ups** (Shield, Health, Double Score, Speed Boost) plus the 250 XP orb in a **60px radius ring** around the boss defeat location. Replaces any existing uncollected power-ups of those types.
  - Exactly-once reward guard ensures defeat rewards are credited only once.

### Milestone 9: Complete Run Lifecycle & Persistence
- **Canonical Lifecycle Architecture**:
  - Entire lifecycle resides inside `Scenes/main/Main.tscn` as coordinated UI overlays (`MainMenuOverlay`, `PauseOverlay`, `GameOverOverlay`, `SettingsOverlay`, `HighScoreOverlay`).
  - No separate menu scene exists; `World.tscn` is instantiated dynamically into `WorldContainer` on run start and cleanly torn down on exit to menu.
  - `--autoplay` command-line flag bypasses `MAIN_MENU` directly into active gameplay.
- **Main Menu**:
  - Exact Title: **`SPACE-SHOOTER!!`** with subtitle `ENDLESS SCI-FI SURVIVAL`.
  - Buttons: **PLAY** (starts run at Difficulty 1), **HIGH SCORE** (views saved records), **SETTINGS** (volume & display toggles), **QUIT** (graceful application exit).
  - Input: Full keyboard (Up/Down/Enter) with cyan focus highlights and mouse click support.
  - Menu background is a static starfield; no world or gameplay timers run while on menu.
- **Translucent Pause Menu**:
  - Triggered via `ESC` key or `pause` action during active gameplay (`PLAYING`).
  - Translucent overlay dims the frozen arena; pauses tree (`get_tree().paused = true`), freezing all enemies, bosses, spawns, projectiles, and timers.
  - Buttons: **Continue** (unpauses with zero timer jump), **Restart** (fresh run reset), **Settings** (opens settings; Back returns to paused game), **Endgame** (full teardown returning to `MAIN_MENU`), **Quit** (saves data and exits).
  - Precedence: `ESC` is ignored while 3-card upgrade cards are open and after player death.
- **Death Sequence & Game Over**:
  - **1.0s Death Beat (`DEATH_BEAT`)**: Player death triggers an unpaused 1.0s window for destruction visuals/audio to finish; all input is locked.
  - **`GAME_OVER_PROMPT`**: After 1.0s, gameplay freezes and is dimmed by translucent layer displaying `GAME OVER` and `[ Press Enter or Click to Continue ]`.
  - **`GAME_OVER_STATS`**: Pressing `Enter` or clicking anywhere reveals the stats panel:
    - `FINAL SCORE`: Final run score including bonus and double-score multipliers.
    - `SURVIVAL TIME`: Formatted `mm:ss` (supporting runs >99:59).
    - `ENEMIES KILLED`: Total kills including boss.
    - `DISTANCE`: Cumulative meters travelled.
    - `★ NEW HIGH SCORE! ★`: Displayed only if score strictly exceeded the stored high score.
    - Buttons: **Restart**, **Endgame**, **Quit**.
- **Persistence & Save System (`SaveManager.gd`)**:
  - Stored locally in `user://save.json` (offline, single slot).
  - Records: `high_score`, `longest_survival`, `highest_kills`, `longest_distance`.
  - Settings: `master_volume` (0.0..1.0), `sfx_volume` (0.0..1.0), `fullscreen` (bool).
  - Atomic File Writing: Writes to `user://save.json.tmp` then atomically renames to `user://save.json`.
  - Corrupt Handling: Missing or malformed save files fall back to safe defaults without crashing.
  - Strict Tie Rule: New records require strictly greater (`>`) values than stored records.
  - Single-Write Guard: Records write exactly once upon player death; repeated prompt interactions do not write twice.
- **Hidden Difficulty Invariant**:
  - Difficulty remains strictly hidden across all screens: Main Menu, Pause, Death Beat, Game Over, Settings, and High Score.

### Milestone 10: Mobile + Polish
- **Touch Controls & Mobile Input (`TouchControls.gd`)**:
  - Left-bottom virtual joystick: base ~140 px, knob ~60 px, deadzone 0.15, clamped radius.
  - Multi-touch tracking: movement finger tracked independently from UI taps; releasing resets output vector to `Vector2.ZERO` and disables input override.
  - Feeds existing `Player.input_override` / `Player._use_input_override` path; zero duplicated movement logic.
  - Top-right on-screen pause button (56×56 px, exceeding ≥48×48 px touch target) respecting safe-area insets.
  - All interactive UI targets on overlays meet or exceed ≥44×44 px minimum touch targets.
  - Visibility: active on devices with touchscreens available or when `--touch-demo` CLI flag is passed; hidden on pure desktop keyboard/mouse setups.
- **Audio Architecture (`AudioManager.gd` & Audio Buses)**:
  - 3-bus audio layout: `Master`, `Music` (routed to Master), and `SFX` (routed to Master).
  - Background music tracks: `assets/audio/music/menu_theme.ogg` ("Deep Space Array" by Tozan, CC0) for `MAIN_MENU` / `HIGH_SCORE` / `SETTINGS`, and `assets/audio/music/gameplay_theme.ogg` ("Space Music: Out There" by kripken, CC0) for `PLAYING` / `PAUSED` / `DEATH_BEAT` / `GAME_OVER_*`. Seamless OGG loop playback; crossfading transitions (≤0.6s) on state changes.
  - Volume control: Master, Music, and SFX sliders independently configurable in Settings overlay (0.0..1.0); persisted in `user://save.json` (`music_volume` default 0.8 with backwards-compatible save migration).
  - SFX voice pool: 16-voice dynamic pool with 0.05s per-sound throttle guard preventing audio clipping and voice exhaustion.
- **Visual Effects & Camera Shake (`VFXManager.gd`)**:
  - Trauma-based camera shake: max offset ≤8 px, max rotation ≤0.5° (0.0087 rad), decay rate ~1.2/s.
  - Strict camera isolation: shake applies exclusively to `Camera2D.offset` and `Camera2D.rotation`; player physics collider, velocity, world chunks, and CanvasLayer UI elements are never perturbed.
  - Persisted `reduced_motion` accessibility setting (default `false`) stored in `user://save.json`; scales down camera shake amplitude and particle emitter counts.
  - 32-emitter CPUParticles2D object pool: provides one-shot bursts for enemy death, projectile impact sparks, muzzle flashes, and XP/power-up sparkles without runtime allocations.
  - Faction color rule: Player ship and effects are emerald green; enemies and their effects are strictly non-green (Chaser orange-red, Swarm yellow, Shooter cyan-blue, Tank magenta-purple, Boss orange/magenta multi-burst).
  - Neon sci-fi polish: WorldEnvironment 2D glow, layered chunk starfield, subtle edge vignette (`mouse_filter = 2`), and dynamic thruster trails behind player ship nozzle.
- **Cross-Platform Compatibility**:
  - Zero platform-specific APIs; identical codebase runs on Windows, Linux, macOS, Web, and Android.
  - Responsive layout adapts cleanly across 16:9, 19.5:9, 4:3, and ultrawide aspect ratios with display safe-area insets.

### Milestone 10 Rework (R1–R3)
- **R1: Upgrade Presentation Pause Guarantee & World VFX Freeze**:
  - `VFXManager` and all 32 pooled emitters operate under `process_mode = PROCESS_MODE_PAUSABLE`.
  - `World` node and gameplay entities operate under `process_mode = PROCESS_MODE_PAUSABLE`.
  - Presentation of level-up cards immediately sets `get_tree().paused = true`, freezing all player physics, enemy pursuit/firing, spawner clocks, difficulty steps, and world particle VFX.
  - Sequential queued level-ups remain paused across choices until the very last queued choice is resolved.
  - Audio and CanvasLayer UI continue processing smoothly. Player death precedence immediately dismisses upgrade overlays and clears queued picks.
- **R2: Weapon Overclock Card & Additive Damage Scaling**:
  - Card Title: "Weapon Overclock" with tag `LV x/5` and description `+5% attack damage.`.
  - Appears in upgrade choices whenever `attack_power_level < 5`; permanently leaves the upgrade pool once capped at `LV 5/5`.
  - Stacks additively (`1.0 + 0.05 * attack_power_level`, giving +5%, +10%, +15%, +20%, +25%) across all weapon modes: Basic Laser, Rapid Laser, Spread Shot, and Combined mode components.
  - Resets to 0 (`attack_power_level = 0`) on new run and restart.
- **R3: Click/Tap Enemy Focus Targeting & Corner Reticle**:
  - Left-click (mouse) or screen tap (touch) within a forgiving ~40 px body radius selects an active enemy as the focus target.
  - All active weapon modes (Basic, Rapid, Spread) prioritize and concentrate fire on the focus target, overriding nearest-enemy selection.
  - Line of Sight Gating: Focus target selection strictly respects meteor obstacles; if occluded by a meteor, weapons hold fire and the reticle dims to 0.35 alpha. Firing never bypasses meteor line of sight.
  - Display-Only Corner Reticle (`FocusReticle.gd`): 4 corner brackets drawn around target radius in global coordinates (`top_level = true`, `z_index = 25`). Strictly non-green (bright white/cyan `Color(0.35, 0.9, 1.0, 0.95)` when clear; dimmed `Color(0.35, 0.9, 1.0, 0.35)` when occluded/out of range).
  - Target Fallback & Retargeting: When the focus target dies, weapons automatically fall back to the nearest visible enemy on the very next frame and the reticle hides. Retargeting to another enemy is available at any time. Clicking/tapping empty space clears focus back to automatic nearest-enemy targeting.
  - Touch Non-Conflict: Joystick touch interactions call `set_input_as_handled()`, ensuring movement drags do not inadvertently retarget enemies.


