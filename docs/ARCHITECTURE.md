# ARCHITECTURE.md

## Directory Structure

```
res://
├── docs/                            # Project documentation (required files)
├── Scenes/
│   ├── main/
│   │   └── Main.tscn               # [M1] Entry point scene
│   ├── player/
│   │   └── Player.tscn             # [M1] Player scene
│   ├── enemies/                    # [M3] EnemyBase.tscn, Chaser.tscn, [M6] Swarm.tscn, Shooter.tscn, Tank.tscn
│   ├── weapons/                    # [M3] BasicLaser.tscn, [M6] RapidLaser.tscn, SpreadShot.tscn
│   ├── projectiles/                # [M3] PlayerProjectile.tscn, [M6] EnemyProjectile.tscn
│   ├── world/
│   │   ├── PlaceholderWorld.tscn   # [M1] Test world with player + obstacles
│   │   └── obstacles/
│   │       ├── TestObstacle.tscn   # [M1 PROTOTYPE ONLY] Test hazard
│   │       └── Obstacle.tscn       # [M2] Procedural meteor hazard
│   ├── managers/                   # [M4] EnemySpawnManager.tscn, ScoreManager.tscn, [M5] ProgressionManager.tscn, [M7] DifficultyManager.tscn
│   ├── progression/                # [M5] XPOrb.tscn
│   ├── powerups/                   # [M7] PowerUp.tscn
│   ├── bosses/                     # [Future M8+]
│   └── ui/                         # [M4/M5/M6/M7] GameplayHUD.tscn, [M10] TouchControls.tscn
├── scripts/
│   ├── managers/
│   │   ├── GameManager.gd          # [M0] Global singleton — entry point, future run lifecycle
│   │   ├── SaveManager.gd          # [M0] Stub — high scores, settings persistence
│   │   ├── EnemySpawnManager.gd    # [M4/M6/M7] Run-scoped timed spawner, dynamic weights, group spawn, cap, despawn
│   │   ├── ScoreManager.gd         # [M4/M6/M7] Run-scoped score & survival timer manager, double score buff, kill breakdown
│   │   ├── ProgressionManager.gd   # [M5/M6] Run-scoped XP, levels, upgrade pool (weapon unlocks), pause handling, [M10] Weapon Overclock
│   │   └── DifficultyManager.gd    # [M7] Run-scoped hidden difficulty manager, 45s steps, dynamic stat & cadence scaling
│   ├── components/
│   │   └── HealthComponent.gd      # [M1] Reusable health component
│   ├── player/
│   │   └── Player.gd               # [M1/M5/M6/M7] Player movement, damage, invulnerability, shield absorption, speed boost, death
│   ├── enemies/                    # [M3] EnemyBase.gd, EnemyData.gd, Chaser.gd, [M4] ObstacleAvoidance.gd, [M6] Swarm.gd, Shooter.gd, Tank.gd (with M7 difficulty scaling)
│   ├── weapons/                    # [M3/M5/M6] WeaponData.gd, WeaponController.gd (Attack-mode & focus target system), BasicLaser.gd, RapidLaser.gd, SpreadShot.gd, TargetingSystem.gd
│   ├── ui/
│   │   ├── GameplayHUD.gd          # [M4-M10] Live telemetry & upgrade presentation HUD
│   │   ├── TouchControls.gd        # [M10] Virtual joystick & touch pause CanvasLayer
│   │   └── FocusReticle.gd         # [M10] Corner-bracket focus reticle (strictly non-green)
│   ├── projectiles/                # [M3] PlayerProjectile.gd, [M6] EnemyProjectile.gd
│   ├── powerups/                   # [M7] PowerUp.gd (Shield, Health, Double Score, Speed Boost)
│   ├── world/
│   │   ├── World.gd                # [M3/M4/M5/M6/M7] Root world session controller, manager wiring, XP/power-up drops, telemetry
│   │   ├── SpawnArcHelper.gd       # [M3 Refinement] Directional arc spawn math (140° upper sector)
│   │   ├── WorldConfig.gd          # [M2] Authoritative world constants & coordinate math
│   │   ├── ChunkManager.gd         # [M2] Chunk lifecycle manager
│   │   ├── Chunk.gd                # [M2] Chunk instance script
│   │   └── Obstacle.gd             # [M2] Procedural hazard script
│   ├── progression/
│   │   └── XPOrb.gd                # [M5] Collectible XP pickup on Layer 6 with single-collection guard
│   └── ui/
│       └── GameplayHUD.gd          # [M4/M5/M6/M7] Live health, score, survival time, level, XP bar, upgrade overlay, attack mode, power-up buffs
├── resources/
│   ├── enemies/                    # [M3/M4/M6] EnemyData resources (ChaserData.tres, SwarmData.tres, ShooterData.tres, TankData.tres)
│   ├── weapons/                    # [M3/M4/M6] WeaponData resources (fire_interval = 2.0 / 3.0, RapidLaserData.tres, SpreadShotData.tres)
│   ├── difficulty/                 # [Future] DifficultyConfig.tres
│   └── powerups/                   # [Future] PowerUpData.tres
└── assets/
    ├── sprites/                    # [Future]
    ├── effects/                    # [Future]
    ├── audio/                      # [Future]
    └── fonts/                      # [Future]
```

---

### Main.tscn
Root `Node2D` (`Main.gd`). Single canonical lifecycle host holding all run overlays and dynamically instantiating `World.tscn` into `WorldContainer`.

```
Main (Node2D) — Main.gd
├── WorldContainer (Node2D)             — Dynamically hosts current World instance
├── MainMenuOverlay (CanvasLayer, l=50) — Title 'SPACE-SHOOTER!!', PLAY / HIGH SCORE / SETTINGS / QUIT
├── PauseOverlay (CanvasLayer, l=60)    — Translucent dim, Continue / Restart / Settings / Endgame / Quit
├── GameOverOverlay (CanvasLayer, l=65) — Translucent dim, PromptContainer / StatsContainer
├── SettingsOverlay (CanvasLayer, l=70) — Master / SFX Volume sliders, Fullscreen toggle, Back
└── HighScoreOverlay (CanvasLayer, l=70) — Stored High Score, Survival Time, Kills, Distance, Back
```

#### Canonical Runtime Entry Point Rule
`Scenes/main/Main.tscn` is the authoritative, canonical runtime and integration entry point for the project (configured in `project.godot` under `application/run/main_scene`).
- All integration verification, manual playtesting, and milestone validation must be performed by running the project through this main scene (via Antigravity's `Run Main Game` profile or `run_game.bat`).
- Dedicated test scenes (e.g. `Scenes/tests/TestM1.tscn`, `Scenes/tests/TestM2.tscn`, `Scenes/tests/TestM4.tscn`, `Scenes/tests/TestM9.tscn`) exist solely for headless, automated component testing and must never replace `Main.tscn` as the default runtime target.

### World.tscn
```
World (Node2D)
├── ChunkManager (Node2D) — ChunkManager.gd (target = Player)
├── Entities (Node2D)
│   ├── Enemies (Node2D)        — Container for all active enemies (decoupled from chunk lifecycle)
│   └── Projectiles (Node2D)    — Container for all active player & enemy projectiles
└── Player (instance)
```

### Player.tscn (`CharacterBody2D`)
```
Player (CharacterBody2D) — Player.gd
├── Visual (Node2D)                 — Rotates to face current weapon target (+PI/2 forward offset)
│   └── Sprite2D                    — res://SpaceShooterRedux/PNG/playerShip1_green.png
├── CollisionShape2D (Circle r=35)
├── HealthComponent (Node)          — HealthComponent.gd
├── InvulnerabilityTimer (Timer)    — 0.75 s one-shot
├── Camera2D                        — follows player, smooth position (speed=8)
├── DamageAudio (AudioStreamPlayer2D) — res://SpaceShooterRedux/Bonus/sfx_shieldDown.ogg
├── DeathAudio (AudioStreamPlayer2D) — res://SpaceShooterRedux/Bonus/sfx_lose.ogg
├── WeaponController (Node2D)       — WeaponController.gd
│   └── BasicLaser (Node2D)         — BasicLaser.tscn / BasicLaser.gd
└── TestUI (CanvasLayer)             — On-screen test HUD (HP, status, pos, chunk, target, CD, enemies)
```

### Chaser.tscn (`CharacterBody2D`, extends `EnemyBase`)
```
Chaser (CharacterBody2D) — Chaser.gd (extends EnemyBase.gd, uses ObstacleAvoidance.gd)
├── Visual (Node2D, scale=0.7)      — 30% visual size reduction; rotates toward travel direction
│   └── Sprite2D                    — res://SpaceShooterRedux/PNG/Enemies/enemyRed1.png
├── CollisionShape2D (Circle r=22.4) — 30% reduced footprint (32.0 * 0.7)
├── HealthComponent (Node)          — HealthComponent.gd (max_health = 40.0)
├── ContactArea (Area2D)            — Collision Layer 0, Mask 2 (Player)
│   └── CollisionShape2D (Circle r=23.8) — 30% reduced contact radius (34.0 * 0.7)
└── DeathAudio (AudioStreamPlayer2D) — res://SpaceShooterRedux/Bonus/sfx_twoTone.ogg
```
- Navigation & Avoidance: Uses `ObstacleAvoidance.gd` helper for body-width Layer 1 circular meteor detection, tangential detours with 6° buffer margins, latched left/right choices, and direct-pursuit resumption. Speed is strictly capped at `105.0 px/s`.

### PlayerProjectile.tscn (`Area2D`)
```
PlayerProjectile (Area2D) — PlayerProjectile.gd
├── Sprite2D                        — res://SpaceShooterRedux/PNG/Lasers/laserGreen04.png
└── CollisionShape2D (CapsuleShape2D r=6, h=36)
```

### BasicLaser.tscn (`Node2D`)
```
BasicLaser (Node2D) — BasicLaser.gd
└── FireAudio (AudioStreamPlayer2D) — res://SpaceShooterRedux/Bonus/sfx_laser1.ogg
```
- Firing Rate: `fire_interval = 2.0 / 3.0` (~0.666667s, 1.50 shots/s), tuned from baseline 0.80s (1.25 shots/s) via M4-RATE-01. Damage 20.0, range 520.0, projectile speed 700.0. Stopped synchronously on player death.

---

## Infinite World Architecture (Milestone 2)

### Chunk Configuration (`WorldConfig.gd`)
- `CHUNK_SIZE`: `Vector2i(1024, 1024)`
- `LOAD_RADIUS`: `2` (produces a 5×5 grid of 25 active chunks around the player)
- `UNLOAD_RADIUS`: `3` (hysteresis retention radius: prevents load/unload thrashing at boundaries; active chunks bounded between 25 and 49)
- `PIXELS_PER_METER`: `50.0` (authoritative conversion)
- `SAFE_SPAWN_RADIUS`: `250.0` (guaranteed clear circle around world origin `Vector2.ZERO`)
- `OBSTACLE_COUNT_MIN / MAX`: `4` to `7` obstacles per chunk
- `OBSTACLE_MIN_DISTANCE`: `120.0` px minimum spacing between obstacles

### Coordinate System & Negative Flooring
Chunk coordinates are integer vectors (`Vector2i`). To guarantee mathematical symmetry and eliminate truncation bugs in negative quadrants:
```gdscript
static func world_to_chunk_coord(world_pos: Vector2, chunk_size: Vector2i = CHUNK_SIZE) -> Vector2i:
    return Vector2i(
        floori(world_pos.x / float(chunk_size.x)),
        floori(world_pos.y / float(chunk_size.y))
    )
```
- World position `(1800, -600)` → Chunk `(1, -1)`
- World position `(-1, -1)` → Chunk `(-1, -1)`
- World position `(-1024, -1024)` → Chunk `(-1, -1)`
- World position `(-1025, -1025)` → Chunk `(-2, -2)`

### Chunk Lifecycle & Management (`ChunkManager.gd`)
- Tracks player movement in `_physics_process`.
- When player enters a new chunk, evaluates required coordinates `[-LOAD_RADIUS .. +LOAD_RADIUS]`.
- Instantiates missing chunks deterministically via `Chunk.tscn`.
- Unloads distant chunks outside `UNLOAD_RADIUS` via `queue_free()`.
- Active chunk count is bounded (`O(1)` memory relative to travel distance).

### Deterministic Procedural Generation
- Every chunk's layout depends strictly on `(coord, run_seed)`.
- Pseudo-random number generator is seeded using `hash(Vector3i(coord.x, coord.y, run_seed))`.
- Approaching a chunk from North, South, East, or West yields the exact same obstacle count, positions, and variants.
- Loading order does not alter generation.

### Distance Tracking
- Measures cumulative player movement: `total_distance_pixels += current_pos.distance_to(last_pos)`.
- Prevents displacement-cancellation: travelling 500m East and 500m West yields 1000m travelled (not 0m).
- Exposes `get_total_distance_meters()` and `distance_updated` signal for future score integration.

---

## Visual Design & Entity Color Convention

To guarantee immediate visual clarity and combat readability:

| Entity Type | Color / Asset Tone | Reference Asset / Policy |
| :--- | :--- | :--- |
| **Player** | **Green** | `res://SpaceShooterRedux/PNG/playerShip1_green.png` |
| **Hazards / Obstacles** | **Brown / Orange / Red** | `res://SpaceShooterRedux/PNG/Meteors/meteorBrown_big1.png` |
| **Enemies (Future M3+)** | **Red / Blue / Purple / Yellow** | Non-green only (`enemyRed*.png`, `enemyBlue*.png`) |
| **Friendly Effects** | **Green / Cyan** | Green laser beams, cyan shields |
| **Hostile Effects** | **Red / Orange** | Red projectiles, fire hazards |
| **Background** | **Dark Starry Space** | `res://SpaceShooterRedux/Backgrounds/darkPurple.png` (high contrast) |

---

## Audio Integration (Milestone 1)

Minimal, lightweight sound effects hooked directly into entity lifecycle events:
- **Player Damaged**: `res://SpaceShooterRedux/Bonus/sfx_shieldDown.ogg` (played via `DamageAudio` on `receive_damage`).
- **Player Death**: `res://SpaceShooterRedux/Bonus/sfx_lose.ogg` (played via `DeathAudio` on `_on_died`).

---

## Player Architecture

### Input Flow
```
Godot Input Actions (move_up/down/left/right)
    ↓
Player._get_input_direction()       ← abstracted; mobile joystick sets input_override
    ↓
input_dir: Vector2 (normalized)
    ↓
Player._physics_process()
    ↓
velocity = (input_dir × speed) + knockback_velocity
    ↓
move_and_slide()
```

**Mobile compatibility**: `input_override: Vector2` public field allows a future touch joystick to inject a direction without modifying movement logic. Set `_use_input_override = true` to activate.

### Damage Flow
```
Hazard/Enemy calls Player.receive_damage(amount, source_pos)
    ↓
Check: _is_invulnerable? → ignore
    ↓
HealthComponent.take_damage(amount)
    ↓
Emit health_changed, damaged
    ↓
If dead → emit died (once, guarded)
    ↓
Apply knockback vector from source direction
    ↓
Start InvulnerabilityTimer (0.75 s)
    ↓
Timer ends → _is_invulnerable = false
```

### Health Architecture
- `HealthComponent.gd` — stateless beyond `_current_health` and `max_health`. No player coupling.
- Signals: `health_changed(current, max)`, `damaged(amount)`, `healed(amount)`, `died()`
- API: `take_damage(n)`, `heal(n)`, `reset_health()`, `is_alive()`, `get_ratio()`

---

## Managers & Autoloads

| Autoload | Script | Role |
|----------|--------|------|
| `GameManager` | `scripts/managers/GameManager.gd` | Global lifecycle, future signals hub |
| `SaveManager` | `scripts/managers/SaveManager.gd` | Offline persistence engine (`user://save.json`) for records & settings |

**Future autoloads (not yet created):**
- `AudioManager` — global audio playback (Milestone 10)

**Run-scoped (NOT autoloads):**
- `ScoreManager`, `DifficultyManager`, `EnemySpawnManager`, `ProgressionManager`, `BossEncounterManager` — belong to the active World run scene

---

## Run Lifecycle & State Architecture (Milestone 9)

### State Machine (`Main.gd`)
The complete run lifecycle is orchestrated as an explicit state machine inside `Main.gd`:

| State | Role & Screen Behavior |
|-------|------------------------|
| `MAIN_MENU` | Boot state. Title screen (`SPACE-SHOOTER!!`), no world instance, no spawners, no timers, no score ticking |
| `PLAYING` | Active gameplay run inside dynamic `World` child of `WorldContainer` |
| `PAUSED` | `get_tree().paused = true`. Translucent overlay over frozen arena; Continue, Restart, Settings, Endgame, Quit |
| `DEATH_BEAT` | 1.0s unpaused delay after player HP reaches 0; allows explosion animation/sfx to resolve; no player inputs accepted |
| `GAME_OVER_PROMPT` | `get_tree().paused = true`. Translucent dim overlay over frozen arena; displays `GAME OVER` and `[ Press Enter or Click to Continue ]` |
| `GAME_OVER_STATS` | Revealed upon Enter/click. Shows Score, Survival Time, Enemies Killed, Distance, `NEW HIGH SCORE` star, Restart, Endgame, Quit |
| `SETTINGS` | Volume and fullscreen sliders/toggles; returns to whichever screen opened it (`MAIN_MENU` or still-paused `PAUSED`) |
| `HIGH_SCORE` | Displays persisted records (`high_score`, `longest_survival`, `highest_kills`, `longest_distance`); returns to `MAIN_MENU` |

### Input Routing & Precedence Rules
- **Menu Input Isolation**: UI overlays operate with `process_mode = Node.PROCESS_MODE_ALWAYS` and handle input events via standard Godot control signals and `_unhandled_input()`. Menu navigation never propagates into gameplay.
- **Pause Precedence**:
  - `ESC` opens `PauseOverlay` only during `State.PLAYING`.
  - While level-up 3-card upgrade selection is active (`ProgressionManager.is_presenting_upgrade == true`), `ESC` is ignored.
  - After player death (`DEATH_BEAT`, `GAME_OVER_PROMPT`, `GAME_OVER_STATS`), `ESC` is ignored; the death sequence owns the screen.
- **Teardown on Exit**: Calling `end_game()` or `restart_game()` fully purges `current_world` via `queue_free()`, resetting active enemies, projectiles, bosses + queues, XP orbs, power-ups, score, and difficulty timers.

### Persistence Architecture (`SaveManager.gd`)
- **Storage Target**: Local file `user://save.json`.
- **Atomic File Writing**: Writes payload to `user://save.json.tmp`, flushes and closes, then removes old save and renames `.tmp` to target. Prevents corrupt half-written files.
- **Corrupt-Safe Fallback**: Parse failures or malformed dictionaries immediately fall back to default records (all 0) and default settings (master=1.0, sfx=1.0, fullscreen=false) with a warning, never crashing.
- **Strict Tie Rule**: New records require `candidate > stored_record` (strictly greater). Ties do not trigger new records or `NEW HIGH SCORE`.
- **Single-Write Run Guard**: `_has_written_current_run` ensures death records are submitted exactly once per run, blocking duplicate disk writes on repeated Enter/clicks.
- **Engine Server Integration**: Volume changes immediately call `AudioServer.set_bus_volume_db` / `AudioServer.set_bus_mute`; fullscreen changes call `DisplayServer.window_set_mode`.

---

## Progression & Upgrade Architecture (Milestone 5)

### XP & Level Formula
- Threshold formula: `threshold(level) = round(20 + 10 × (level - 1)^1.25)`.
- Level 1: 0 XP (20 needed for Lv2).
- Level 2: 30 XP needed for Lv3.
- Level 3: 44 XP needed for Lv4.
- Level 4: 59 XP needed for Lv5.
- Overflow XP is preserved across level-ups without loss.
- Multi-level jumps from large XP grants are queued and presented sequentially.

### Collectible XP Orb Lifecycle
- Dropped at enemy death positions with canonical value `xp_value = 10` (matching `ChaserData.tres`).
- Single-collection guard (`_is_collected`) prevents duplicate pickup rewards.
- Far despawn: automatically frees (`queue_free()`) if player moves beyond `despawn_distance = 2400.0 px` (matching `EnemySpawnManager` despawn radius).
- Lifetime bound: `max_lifetime = 120.0s` prevents unbounded accumulation in endless gameplay.

### Upgrade System & Pool
- 3 distinct upgrade choices offered per level-up.
- Basic Laser upgrade track (exact balance & rates):
  - Lv1 (Baseline): 20.0 damage, fire interval 2/3s (~0.6667s, 1.50 shots/s), 1 projectile bolt.
  - Lv2 (Laser Amplifier): 28.0 damage (+40.0% damage over Lv1: 20 -> 28), fire interval 2/3s (~0.6667s, 1.50 shots/s), 1 bolt.
  - Lv3 (Rapid Capacitors): 28.0 damage, fire interval 0.50s (-25.0% interval reduction), 2.00 shots/s (+33.3% fire rate over Lv1/2: 1.50 -> 2.00 shots/s), 1 bolt.
  - Lv4 (Twin Emitters): 28.0 damage, fire interval 0.50s (2.00 shots/s), 2 parallel bolts (±12.0 px lateral offset, per-bolt independent line-of-sight checks).
  - Lv5 (Overcharged Plasma): 36.0 damage (+28.6% damage over Lv4: 28 -> 36), fire interval 0.40s (-20.0% interval reduction), 2.50 shots/s (+25.0% fire rate over Lv4; +66.7% over Lv1), 2 parallel bolts.
- Player stat upgrades:
  - Ion Thrusters (Lv1-4): +30 px/s move speed each tier (normalized diagonal movement preserved).
  - Reinforced Hull (Lv1-4): +25 max HP each tier with proportional heal clamped to max HP.
- Fallback upgrades (always available when standard tracks maxed out):
  - Field Repairs: Heals 25 HP immediately (clamped to max HP).
  - Data Bounty: Grants +100 bonus score immediately.

### Pause & UI Flow
- When a level-up occurs, `get_tree().paused = true` freezes world, player, enemies, and spawners.
- `ProgressionManager` and `GameplayHUD` run under `process_mode = PROCESS_MODE_ALWAYS`.
- Upgrades are chosen via keyboard (1, 2, 3) or mouse clicks.
- Queued level-ups present another 3 choices sequentially while staying paused.
- Game resumes immediately once all queued choices are resolved.
- Player death takes precedence: upgrade menu is dismissed immediately, tree unpauses, and post-mortem XP/upgrades are rejected.

---

## Combat & Targeting Architecture (Milestone 3 & M5-LOS-01)

### Line of Sight (LOS) and Auto-Targeting Flow
1. **Candidate Query & Sorting**:
   - `TargetingSystem.find_nearest_target(tree, origin, max_range, space_state)` queries all alive enemies in group `"enemies"`.
   - Candidates within `max_range` are sorted ascending by distance from shooter origin.
2. **Line of Sight Raycast Evaluation**:
   - Evaluated against Layer 1 (World obstacles/meteors).
   - Primary ray from shooter origin to target enemy center.
   - Corridor clearance: lateral offset rays perpendicular to the firing vector with `clearance_margin = 6.0 px` (matching `PlayerProjectile` collider radius).
   - If an obstacle intersects either the primary ray or corridor rays, the candidate is occluded.
   - Nearest unobstructed candidate is selected as `current_target`. If all are occluded, returns `null`.
3. **Firing Moment Gate**:
   - In `BasicLaser._physics_process()`, when cooldown expires, LOS is re-checked against `current_target`. If occluded at fire time, `current_target` is cleared immediately without firing.
   - In `BasicLaser.fire(target)`, an authoritative LOS check prevents firing even on direct invocation if occluded.
4. **Visual Facing Integration (FACE-01)**:
   - When `current_target` is valid and visible, player visual rotates toward it.
   - When no visible target exists or all are blocked by meteors, player visual smoothly/deterministically returns to upward forward facing (rotation = 0.0 rad).

---

## Collision Layer Convention

| Layer | Bit Value | Name | Used By |
|-------|-----------|------|---------|
| 1 | 1 | World | StaticBody walls, procedural Obstacles |
| 2 | 2 | Player | Player CharacterBody2D |
| 3 | 4 | Enemies | EnemyBase / Chaser / Swarm / Shooter / Tank CharacterBody2D |
| 4 | 8 | PlayerProjectiles | PlayerProjectile Area2D |
| 5 | 16 | EnemyProjectiles | EnemyProjectile Area2D (Shooter red lasers) |
| 6 | 32 | PowerUps | XPOrb Area2D, PowerUp Area2D (collectibles) |
| 7 | 64 | Hazards | Special damage zones |

**Active masks:**
- **Player**: `collision_layer = 2`, `collision_mask = 1` (navigates solid World obstacles)
- **EnemyBase / Chaser / Swarm / Tank**: `collision_layer = 4`, `collision_mask = 3` (navigates World obstacles and collides with Player)
- **Enemy ContactArea**: `collision_layer = 0`, `collision_mask = 2` (detects Player body to deal contact damage)
- **Shooter**: `collision_layer = 4`, `collision_mask = 3` (navigates World obstacles and maintains 240-380px standoff)
- **PlayerProjectile**: `collision_layer = 8`, `collision_mask = 5` (collides with Layer 3 Enemies and Layer 1 World obstacles)
- **EnemyProjectile**: `collision_layer = 16`, `collision_mask = 3` (collides with Layer 2 Player and Layer 1 World obstacles)
- **Obstacle StaticBody**: `collision_layer = 1`, `collision_mask = 2` (detected by Player)
- **Obstacle DamageArea**: `collision_layer = 0`, `collision_mask = 2` (detects Player body)
- **XPOrb**: `collision_layer = 32`, `collision_mask = 2` (detects Player body for collection)
- **PowerUp**: `collision_layer = 32`, `collision_mask = 2` (detects Player body for collection)

---

## Milestone 8 Boss Encounter Architecture

### 1. Boss Entity & Configuration (`Boss.gd`, `BossData.gd`, `Boss.tscn`)
- **Scene Hierarchy**:
  ```text
  Boss (CharacterBody2D) — Boss.gd (extends EnemyBase.gd)
  ├── Visual (Node2D, scale=2.2)          — Non-green enemyBlack5.png
  │   └── Sprite2D                        — res://SpaceShooterRedux/PNG/Enemies/enemyBlack5.png
  ├── CollisionShape2D (Circle r=75.0)    — Scaled body footprint
  ├── HealthComponent (Node)              — HealthComponent.gd (max_health = 1500.0)
  ├── ContactArea (Area2D)                — Collision Layer 0, Mask 2 (Player)
  │   └── CollisionShape2D (Circle r=80.0) — Contact damage trigger radius
  └── DeathAudio (AudioStreamPlayer2D)    — res://SpaceShooterRedux/Bonus/sfx_lose.ogg
  ```
- **Collision Rules**: Layer 4 (`Enemies`, bitmask 4), Mask 3 (Layer 1 World obstacles + Layer 2 Player). Boss collides with solid meteors and does not phase through them.
- **State Machine**:
  - `ENTRY`: Moves into screen at pursuit speed (~900px spawn offset). No contact damage until fully engaged.
  - `PURSUIT`: Continuous steering toward player at `70.0 px/s` for 3.0s.
  - `TELEGRAPH`: Decelerates over 0.8s with red flashing visual cue (`_flash_tween`). **Locks charge direction** toward player position at telegraph start.
  - `CHARGE`: Dashes at `400.0 px/s` for 0.6s along locked direction without homing.
  - `DEAD`: Halts movement, clears radial timers, cleans up visual tweens.
- **Milestone Scaling**:
  - `HP = round(1500.0 * (1.0 + 0.10 * (milestone_diff - 5)))` (Diff 5=1500, Diff 10=2250, Diff 15=3000, Diff 20=3750).
  - `contact_damage = 30.0 * (1.0 + 0.05 * (milestone_diff - 1))` (Diff 5=36.0 dmg, Diff 10=43.5 dmg).

### 2. Radial Projectile Attack
- **Attack Loop**: Independent 4.0s timer firing 12 evenly-spaced projectiles in a full 360° ring.
- **Projectile Specifications**: Reuses `EnemyProjectile.tscn` on Collision Layer 16 (`EnemyProjectiles`), mask 3 (Player + Obstacles), 10.0 damage, 180.0 px/s speed, 3.0s lifetime.
- **Obstacle & Global Cap**: Projectiles are blocked and destroyed by Layer 1 meteors; shares global 40-projectile cap.
- **Death Cleanup**: All active radial projectiles are purged immediately upon boss death or player death.

### 3. Boss Encounter Management (`BossEncounterManager.gd`)
- **Milestone Triggers**: Listens to `DifficultyManager.difficulty_changed`. Spawns a boss on every multiple of 5 (Diff 5 at 3:00 / 180s, Diff 10 at 6:45 / 405s, etc.).
- **Single Active Boss Rule**: Exactly one boss may exist at any time.
- **Milestone Queuing**: If a milestone is crossed while a boss is alive or during grace, it is pushed to `queued_milestones: Array[int]`.
- **Grace Period**: 2.0s post-defeat grace period before the next queued boss spawns. During grace, normal spawn cadence returns to standard rate.
- **HP Basis**: Queued bosses calculate HP from the milestone difficulty that queued them, not spawn-time difficulty.
- **Spawn Cadence Halving**: While `is_boss_alive == true`, normal enemy spawn interval is doubled (`spawn_interval = base_cadence * 2.0`).

### 4. Boss HUD & UI Wiring (`GameplayHUD.gd`)
- **Boss Panel**: Top-center `BossPanel` (`ProgressBar` with custom red `StyleBoxFlat_boss_fill` and `BossLabel`).
- **Visibility**: Shown only while a boss is active (`show_boss_bar()`) and hidden on boss defeat/death (`hide_boss_bar()`).
- **Difficulty Privacy**: Difficulty level remains strictly hidden from HUD across all boss fights.

### 5. Rewards & Drops (`World.gd`)
- **Rewards Ring**: On boss defeat, clears existing uncollected power-ups of matching types and spawns 5 items in a 60px radius ring:
  - 1 × XP Orb containing exactly 250 XP.
  - 4 × Power-Ups: Shield, Health (+25 HP), Double Score (15s), Speed Boost (10s).
- **Score Reward**: 500 score (doubled to 1000 if Double Score is active).
- **Exactly-Once Guard**: `_awarded_boss_rewards` array ensures death rewards fire strictly once per boss instance.

---

## Milestone 7 Architecture — Difficulty + Power-Ups

### 1. Hidden Difficulty Scaling (`DifficultyManager.gd`)
- **Progression**: Steps every **45 seconds** of active survival time (`current_difficulty` = 1, 2, 3, 4, 5, ...). Pauses during level-up upgrade screens. Resets on new run.
- **Strictly Hidden**: No HUD element, text, or indicator. The player infers difficulty exclusively through pacing and score acceleration.
- **Stat Multipliers**:
  - `HP Multiplier`: `1.0 + 0.10 * (difficulty - 1)`
  - `Speed Multiplier`: `1.0 + 0.05 * (difficulty - 1)`
  - `Contact Damage Multiplier`: `1.0 + 0.05 * (difficulty - 1)`
- **Spawn Scaling**:
  - `Spawn Cadence`: `1.2 * (1.0 - 0.08 * (difficulty - 1))`, strictly floored at **0.60 s**.
  - `Active Enemy Cap`: `25 + 5 * (difficulty - 1)`, capped at **45 enemies**.
  - `Swarm Difficulty Bonus`: `+1 per 2 difficulty levels` (`int((diff - 1) / 2)`), added to player-level group sizing.
- **Dynamic Roster Weights**:
  - Diff 1: Chaser 30 / Swarm 45 / Shooter 20 / Tank 5
  - Diff 2: Chaser 25 / Swarm 45 / Shooter 22 / Tank 8
  - Diff 3: Chaser 20 / Swarm 45 / Shooter 25 / Tank 10
  - Diff 4: Chaser 15 / Swarm 45 / Shooter 30 / Tank 10
  - Diff 5+: Chaser 10 / Swarm 45 / Shooter 35 / Tank 10

### 2. Power-Up System (`PowerUp.gd` & `Player.gd`)
- **Drop Mechanics**:
  - Evaluated in `World.gd` upon `spawn_manager.enemy_died`.
  - Base drop rate: **8%** across all 4 power-up types.
  - Enemy-type bonus roll: **+30% relative weighting** (`randf() < 0.08 * 0.30 = 0.024` rolled first for preferred type):
    - Tank: Health
    - Chaser / Shooter: Speed Boost
    - Swarm: Shield
- **Lifecycle & Safety**:
  - Single-collection guard: `_is_collected` atomic flag prevents double-collection.
  - Despawns after **12.0 seconds** if uncollected.
  - Despawns if distance to player exceeds **2400.0 px**.
- **Power-Up Types & Mechanics**:
  - **Shield**: 10s duration. Visual blue shield sprite overlay on player ship (`shield1.png`). Absorbs **exactly one hit** (either contact damage or enemy projectile hit). The incoming damage is completely negated (player takes 0 damage). Shield breaks upon absorbing the hit. Does **not stack** hits (timer refreshes on subsequent pickup, but remains 1 hit protection).
  - **Health Pickup**: Instantly restores **+25 HP**, clamped strictly to player's current `max_health`.
  - **Double Score**: 15s duration. Managed via `ScoreManager.gd`. Doubles both enemy kill score rewards and the 5 pts/s survival score rate (`10 pts/s`). Timer refreshes on re-collection.
  - **Speed Boost**: 10s duration. Multiplies player movement speed by **+30%** (`move_speed = base_scaled * 1.30`). Timer refreshes on re-collection.
- **Death Precedence**: Player death immediately cleans up all active buffs: shield visual and absorption removed, speed boost deactivated, double score deactivated.

### 3. Gameplay HUD Integration (`GameplayHUD.gd`)
- `PowerUpsPanel` displays live active status and timers for Shield, Speed Boost, and Double Score.
- Difficulty is **strictly omitted** from HUD layout and script to preserve the hidden difficulty requirement.

---

## Milestone 6 Combat Architecture (Rework)

### 1. Separated Player Level vs. Ability Level
- **Player Level**: Increments strictly via collected XP thresholds (`20 + 10 * (L - 1)^1.25`).
- **Base-Stat Compounding Scaling**: Every player level increases base stats by **2.5% compounding**:
  - `attack_damage = base_attack_damage * pow(1.025, player_level - 1)` (base 20.0)
  - `max_health = (base_max_hp * pow(1.025, player_level - 1)) + bonus_max_hp` (base 100.0)
  - `move_speed = (base_move_speed * pow(1.025, player_level - 1)) + bonus_move_speed` (base 280.0)
- **Basic Laser**: Has **no ability levels** and no upgrade cards in the pool. It scales purely through player-level base stat scaling. It is permanently converted into the chosen ability for the remainder of the run once Rapid or Spread is selected.
- **Ability Levels & Damage Formula**: Rapid Laser and Spread Shot feature distinct ability levels from 1 to 7:
  - **Rapid Laser (1..7)**: Base table damage 15.0 -> 27.0 (Lv1=15.0, Lv2=17.0, ..., Lv7=27.0), fire interval 0.250s -> 0.150s.
  - **Spread Shot (1..7)**: Base table damage 14.0 -> 24.0, fire interval 0.90s -> 0.60s, bolt count 3 -> 5.
  - **Stack Multiplier**: In addition to base tables and player level scaling, abilities receive a multiplicative +5% per ability stack on top: `pow(1.05, float(ability_level - 1))`. Effective formula: `damage = table_damage * pow(1.05, ability_level - 1) * pow(1.025, player_level - 1) * (0.6 if is_combined else 1.0)`. Flat stat upgrades (Speed, HP) do not compound.
- **Upgrade Card Presentation & Stat Tracks (`GameplayHUD.gd`, `ProgressionManager.gd`)**: Upgrade cards display only their own ability level on tag pills (`LV x/y`, e.g. `LV 1/4`..`LV 4/4` for stat cards, `LV 1/7`..`LV 7/7` for weapons); player level is never displayed on the upgrade overlay or cards and remains strictly in the top-left HUD label (`LevelLabel`). Per M9-R6, `speed_level` and `max_health_level` initialize to 0 and reset to 0 on new run/restart (`level = current + 1`), so the initial offer displays `LV 1/4`, and purchasing 4 stacks reaches `LV 4/4` (+120 px/s, +100 HP) before leaving the pool. One-shot utility cards (Field Repairs, Data Bounty, Combined Mode) display `SPECIAL`.

### 2. Attack-Mode System (`WeaponController.gd`)
- **Mode-Based Design**: Replaces simultaneous multi-slot weapons with a primary attack-mode model. Only the currently active mode fires and auto-targets.
- **Run Start**: Run begins with `basic_laser` as the sole active mode.
- **Unlock Timing**: Unlock cards for `rapid_laser` and `spread_shot` are gated behind `current_level >= 5` in `ProgressionManager.gd`.
- **Permanent Basic Conversion**: Equipping either Rapid Laser or Spread Shot permanently converts Basic Laser into the chosen ability for the remainder of the run (`is_basic_removed = true`) and prunes all Basic Laser cards from the upgrade pool. Basic cannot return.
- **Cycle Mode (`<Tab>`)**: When multiple modes are unlocked (`_available_modes.size() > 1`), pressing `<Tab>` (`cycle_mode` input action) cycles between available modes (`Rapid ↔ Spread`).
- **Combined Mode with 60% Component Damage**: When both Rapid Laser and Spread Shot reach ability level 7, the `unlock_combined` card is offered. Activating Combined mode permanently merges individual Rapid and Spread modes, equipping Combined mode as the sole primary attack mode. Both weapons fire simultaneously with a **60% component damage factor** (`damage *= 0.60`, 40% reduction).
- **Line-of-Sight Integrity**: All modes evaluate obstacle occlusion via `TargetingSystem.gd`. Spread Shot evaluates each bolt independently (occluded bolts skipped, clear bolts fire).

### 3. Swarm Group Sizing & Overlap Guard (`EnemySpawnManager.gd`)
- **Group Formula**: `clampi(3 + int((current_player_level - 1) / 5), 3, 10)`. Starts at 3; increments by 1 every 5 levels (Lv1->3, Lv5->4, Lv10->5, ... up to cap of 10).
- **Spawn Overlap Guard**: Before instantiating each Swarm unit in a group, candidates are checked against existing spawn locations within a 28.0 px distance threshold. Overlapping positions are re-rolled up to 15 times or skipped, preventing invisible stacked duplicates.
- **Population Cap**: Each Swarm unit counts individually toward the 25 active enemy limit.

### 4. Enemy Projectile System (`EnemyProjectile.gd`)
- **Layer & Mask**: Collision Layer 16 (`EnemyProjectiles`), Mask 3 (Layer 1 World obstacles + Layer 2 Player).
- **Parameters**: 8 damage, 320 px/s, 3.0 s lifetime, bounded to 40 active cap.
- **Shooter Enemy**: Maintains a 240–380 px standoff band; checks line of sight before firing; halts firing on player death or game pause.

### 5. Reward Lifecycle & Collectables
- **One Orb Per Enemy**: Exactly one XP orb spawns per enemy death (`xp_value = score_value / 2`: Swarm=5, Chaser=10, Shooter=15, Tank=25).
- **Orb Overlap Defense**: Defensive proximity check in `World._spawn_xp_orb()` ensures collectable positions remain distinct.

---

## Milestone 10 Subsystems & Architecture

### 1. Touch Input & Abstraction (`TouchControls.gd`)
- **CanvasLayer Layer 40**: Positioned above GameplayHUD (10) and below modal overlays (50/60/65/70).
- **Virtual Joystick**: Left-bottom virtual joystick (base ~140 px, knob ~60 px, deadzone 0.15, clamped radius).
- **Input Pipeline**: Feeds `Player.input_override` / `Player._use_input_override` directly. No movement logic duplication; keyboard and touch share the identical physics movement loop in `Player._physics_process()`.
- **Multi-Touch Separation**: Touch ID latching ensures joystick dragging ignores taps on pause or UI buttons. Releasing resets `input_override` to `Vector2.ZERO` and disables override.
- **Display Safe Area**: Insets calculated dynamically via `DisplayServer.get_display_safe_area()`, placing the joystick and pause button (56×56 px, exceeding ≥48×48 px) safely outside camera cutouts or notches.

### 2. Audio Subsystem (`AudioManager.gd` & Audio Buses)
- **Autoload Singleton**: Registered under `[autoload]` in `project.godot`.
- **Audio Bus Configuration (`default_bus_layout.tres`)**:
  - `Master` (0): Root audio bus.
  - `SFX` (1): Routed to `Master`. Controls all weapon, enemy, explosion, UI, and collectible sounds.
  - `Music` (2): Routed to `Master`. Controls background music streams.
- **Crossfading Music Player**: Two dedicated `AudioStreamPlayer` nodes crossfade between `assets/audio/music/menu_theme.ogg` ("Deep Space Array" by Tozan, CC0) and `assets/audio/music/gameplay_theme.ogg` ("Space Music: Out There" by kripken, CC0). State-driven selection via `update_music_for_state(state)`:
  - Menu theme: `MAIN_MENU`, `HIGH_SCORE`, `SETTINGS` (when opened from menu).
  - Gameplay theme: `PLAYING`, `PAUSED`, `DEATH_BEAT`, `GAME_OVER_PROMPT`, `GAME_OVER_STATS`.
- **SFX Voice Pool**: 16 pre-instantiated `AudioStreamPlayer` and `AudioStreamPlayer2D` voices with 0.05s per-sound throttle guard preventing machine-gunning, clipping, or voice starvation.
- **Shutdown & Headless Lifecycle**:
  - `auto_accept_quit` is disabled so window-close requests run `shutdown_and_quit()`: all music/SFX playbacks are stopped, streams released, and the engine quits two frames later so the audio thread can retire the playbacks. This keeps exit logs free of Godot's `ObjectDB instances were leaked` / `resources still in use` teardown warnings.
  - Headless runs (`--headless`, i.e. the Dummy audio driver) and throwaway `--quit-after` automation runs update music state but skip playback. That driver never mixes audio, so started playbacks could never be released and would be reported as leaks.
  - Entity-local `AudioStreamPlayer` nodes (`Player`, enemies, weapons, `XPOrb`, `PowerUp`) consult `AudioManager.is_playback_available()` before calling `play()` for the same reason.

### 3. Visual Effects & Camera Trauma (`VFXManager.gd` & `Player.gd`)
- **VFXManager Autoload**: Pre-allocates a 32-emitter `CPUParticles2D` object pool on Layer 0. Emitters auto-recycle on completion without runtime allocations.
- **Strict Faction Color Invariant**: Player ship and projectiles are emerald green; enemies and their effects are strictly non-green (Chaser orange-red, Swarm amber yellow, Shooter cyan-blue, Tank magenta-purple, Boss orange/magenta multi-burst).
- **Camera Trauma Shake**:
  - Exclusively applied to `camera.offset` and `camera.rotation` on the Player's `Camera2D`.
  - Player collider, physics velocity, world chunks, and CanvasLayer UI are completely unaffected.
  - Trauma decays at ~1.2/s; maximum offset is clamped to ≤8.0 px; maximum rotation is clamped to ≤0.5° (0.0087 rad).
  - `reduced_motion` setting dampens camera shake amplitude and particle density by 50%+.

### 4. Cross-Platform Export Matrix & Prerequisites
The game codebase contains zero platform-specific APIs, registry accesses, or platform-bound file paths. All audio uses open OGG formats.

| Platform | Target Binary / Package | Prerequisites & Setup | Export Profile Notes |
|----------|------------------------|------------------------|----------------------|
| **Windows Desktop** | `SpaceShooter.exe` (x86_64) | Godot Windows Export Templates | Current development platform; Forward+ or gl_compatibility |
| **Linux Desktop** | `SpaceShooter.x86_64` | Godot Linux Export Templates | Self-contained binary, standard X11/Wayland |
| **macOS** | `SpaceShooter.dmg` / `.app` | Godot macOS Export Templates, Xcode Command Line Tools for codesigning | Universal binary (Apple Silicon + Intel x86_64) |
| **Web (HTML5)** | `index.html` + `.wasm` / `.pck` | Godot Web Export Templates, Web server with COOP/COEP headers (`Cross-Origin-Opener-Policy: same-origin`, `Cross-Origin-Embedder-Policy: require-corp`) | OpenGL Compatibility renderer recommended for maximum browser coverage |
| **Android** | `SpaceShooter.apk` / `.aab` | Godot Android Export Templates, Android SDK (API 34+), OpenJDK 17, debug keystore | Uses touch joystick and safe-area insets automatically |

---

## Resource Strategy
All configurable game data will be `.tres` Resource files in `res://resources/`. Scripts will load via `load()` or exported `Resource` properties.

**Planned resources (Milestone 3+):**
- `WeaponData.tres` — damage, cooldown, range, projectile scene
- `EnemyData.tres` — speed, HP, damage, XP value
- `DifficultyConfig.tres` — spawn rate curve, difficulty steps

---

## Signal Strategy
- Component-level signals (`health_changed`, `died`) emitted by components.
- Run-level signals (`player_died`, `level_up`) will be defined in `GameManager` or a future `RunManager`.
- UI should never directly read internal state; it listens to signals only.

---

## Naming Conventions
- Scripts: `snake_case.gd`
- Scenes: `PascalCase.tscn`
- Nodes: `CamelCase`
- Resources: `PascalCase` ending with `Data` or `Config`
- Signal names: `snake_case` past-tense verbs

---

## Architectural Constraints
- No gameplay logic inside UI scripts.
- No circular dependencies between managers.
- `HealthComponent` must remain player-agnostic.
- Input actions abstracted — no hardcoded keys in movement code.
- Knockback/invulnerability duration must be configurable via `@export`.
