# TESTING.md

## How to Open the Project

1. Executable location:
   `D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe` (or `_console.exe`)
2. In the Godot Project Manager, select **Space Shooter** (or click **Import** and browse to `D:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter\project.godot`).
3. Click **Edit** to launch the editor.

# Running the Game from Antigravity

You can launch and debug the real main game scene directly within the Antigravity IDE without opening the Godot editor first.

### Run & Debug Panel Options (Antigravity IDE)
Navigate to the **Run and Debug** view (`Ctrl+Shift+D`) in Antigravity, select a profile from the dropdown, and press **Play** (or **F5**):
1. **Run Main Game**: Launches the project's configured main scene (`Scenes/main/Main.tscn`) in normal graphical execution with console output visible in the integrated terminal.
2. **Debug Main Game**: Launches the main scene with local stdout debugging (`-d`), immediately surfacing script warnings, runtime traces, and error logs in Antigravity.
3. **Debug Main Game + Collisions**: Launches the main scene with debugging enabled and in-game collision shapes visibly rendered (`-d --debug-collisions`).
4. **Run Main Game — Compatibility**: Fallback launch profile forcing the OpenGL Compatibility renderer (`--rendering-method gl_compatibility`).

### Main Scene Path
- Canonical Entry Point: `res://Scenes/main/Main.tscn` (configured in `project.godot` under `run/main_scene`).

### Project-Local Launch Scripts (Terminal Fallbacks)
Direct script execution from the repository root:
- Normal run: `.\run_game.bat` (or `cmd.exe /c run_game.bat`)
- Debug run: `.\debug_game.bat`
- Debug collisions: `.\debug_game_collisions.bat`
- Compatibility renderer: `.\run_game_compatibility.bat`

### Godot CLI Direct Commands
From project root:
- Normal: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path .`
- Debug: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -d --path .`
- Debug Collisions: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" -d --debug-collisions --path .`
- Compatibility: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --rendering-method gl_compatibility --path .`

---

## How to Open the Project in Godot Editor

1. Executable location:
   `D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe` (or `_console.exe`)
2. In the Godot Project Manager, select **Space Shooter** (or click **Import** and browse to `D:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter\project.godot`).
3. Click **Edit** to launch the editor.

## Automated Verification Harness
- Run automated unit and integration tests:
  - Milestone 3 suite: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM3.tscn`
  - Milestone 2 suite: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM2.tscn`
  - Milestone 1 suite: `& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM1.tscn`

---

## Milestone 0 — Baseline Expected Behaviour

| Check | Expected Result |
|-------|-----------------|
| Project opens | No errors in editor |
| GameManager Autoload | Prints `[GameManager] Ready – startup complete.` in Output |
| SaveManager Autoload | Loads silently |
| Main scene loads | No missing script/resource errors |

---

## Milestone 1 — Player Prototype Tests

### Visual Inspection
1. **Player Ship**: Distinct green spaceship (`playerShip1_green.png`) centered on screen.
2. **Obstacles**: Visible large brown rugged meteors (`meteorBrown_big1.png`) placed at distinct coordinates.
3. **Background**: Dark purple starry space texture (`darkPurple.png`) providing clean contrast.
4. **On-Screen Test HUD**: Fixed at top-left displaying:
   ```text
   [M1 TEST HUD]
   HP: 100 / 100  |  STATUS: OK
   Controls: WASD / Arrows
   ```

### Manual Movement Test
1. Run the project (press **F5** in Godot editor, or execute console runner).
2. Use **W/S/A/D** or **Arrow Keys** to move.

| Test | Expected |
|------|----------|
| W / Up pressed | Green ship moves upward |
| S / Down pressed | Green ship moves downward |
| A / Left pressed | Green ship moves left |
| D / Right pressed | Green ship moves right |
| Diagonal (e.g. W+D) | Green ship moves at 45° with no speed boost |
| Key release | Green ship stops immediately (no sliding drift) |
| Collision with boundary wall | Ship stops, cannot pass through |

### Camera Test

| Test | Expected |
|------|----------|
| Move ship across arena | Camera2D follows smoothly with position smoothing |
| Stability | Camera remains centered, no jitter or boundary snapping |

### Health / Damage & Audio Test

1. Drive ship into a brown meteor obstacle.

| Test | Expected |
|------|----------|
| Contact triggers damage | On-screen HUD updates: `HP: 85 / 100 \| STATUS: HIT (-15 HP)!` |
| Audio feedback | `sfx_shieldDown.ogg` plays immediately on impact |
| Hit flash | Ship visual flashes briefly |
| Invulnerability period | Status shows `INVULNERABLE (0.75s)`, ship blinks/modulates to 45% alpha |
| Continuous contact | Holding against meteor does NOT damage every frame |
| Re-damage window | After 0.75s, contact deals another 15 damage (HP → 70), plays sound |

### Knockback Test

| Test | Expected |
|------|----------|
| Contact with meteor | Ship is pushed directly away from the meteor center |
| Recovery | Knockback decays smoothly within fraction of a second |
| Control return | Full steering control resumes immediately without sticking |

### Death Test

1. Hold ship against a meteor until HP reaches 0.

| Test | Expected |
|------|----------|
| HP → 0 | On-screen HUD shows: `HP: 0 / 100 \| STATUS: DIED (PROTOTYPE DEATH)` |
| Audio feedback | `sfx_lose.ogg` defeat jingle plays |
| Visual response | Ship turns red/translucent, movement ceases |
| Death signal guard | `player_died` emitted strictly once; no duplicate spam in console |
| Stability | No engine crash or script errors |

---

## Milestone 2 — Infinite World Tests

### Automated Test Suites
Run all automated unit and integration tests from terminal:
```powershell
# Milestone 2 Suite (Coordinates, Determinism, Safe Zone, Lifecycle, Distance, Long Travel)
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "d:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter" --scene res://Scenes/tests/TestM2.tscn

# Milestone 1 Regression Suite (HealthComponent, Player, Movement, Collision, Signals)
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "d:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter" --scene res://Scenes/tests/TestM1.tscn
```

### Manual Acceptance Tests

#### Test 1 — Initial Generation & Safe Spawn
- Run project (F5).
- Verify player spawns at `(0, 0)` in Chunk `(0, 0)`.
- Player is surrounded by 25 active chunks (5×5 grid).
- No obstacles spawn on or within 250 px of the player.
- No blank edges visible on screen.

#### Test 2 — Four-Direction Travel & Seamless Background
- Fly North (W/Up), South (S/Down), East (D/Right), West (A/Left).
- Verify dark starry space background tiles seamlessly with zero seams or gaps.
- Verify HUD Chunk coordinate updates accordingly:
  - North: `Chunk: (0, -1)`, `(0, -2)`, ...
  - South: `Chunk: (0, 1)`, `(0, 2)`, ...
  - East: `Chunk: (1, 0)`, `(2, 0)`, ...
  - West: `Chunk: (-1, 0)`, `(-2, 0)`, ...

#### Test 3 — Negative Coordinate Verification
- Fly deep into the North-West quadrant.
- Confirm negative chunk coordinates display properly (e.g. `Chunk: (-2, -3)`).
- Verify boundaries around `0`, `-1`, `-1024`, `-1025` transition cleanly without flickering or duplicate generation.

#### Test 4 — Chunk Boundary Crossing & Collision Stability
- Fly back and forth across a chunk boundary (e.g. between Chunk `(0, 0)` and `(1, 0)`).
- Verify no duplicate chunks appear.
- Verify ship movement and physics collision remain completely stable without stutter.

#### Test 5 — Long-Distance Travel (20+ Chunks)
- Fly continuously in one direction for 20+ chunk transitions.
- Verify HUD displays:
  - Distance accumulating continuously.
  - Active chunks bounded between 25 and 49 (due to hysteresis).
  - No memory growth or slowdown.

#### Test 6 — Return Journey & Determinism
- Fly 5+ chunks away, then fly back to `(0, 0)`.
- Confirm origin chunks regenerate with identical obstacle layouts.
- Confirm distant chunks unload properly.

#### Test 7 — Obstacle Collision Regression (Milestone 1)
- Fly into procedurally placed meteors.
- Confirm damage (15/10/5 HP), hit sound, red flash, and knockback function identically to Milestone 1.

#### Test 8 — Distance Tracking
- Move 100 meters away, then return to start.
- Confirm HUD Distance reads ~200 meters (cumulative movement, not displacement).

---

## Milestone 3 — Combat & Chaser Tests

### Automated Test Suite (`Scenes/tests/TestM3.tscn`)
Run command:
`& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM3.tscn`

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Nearest Target Selection | Nearest enemy chosen among candidates | Enemy B (150 px) targeted over A (300 px) and C (400 px) |
| Test 2 | Weapon Range Exclusion | Enemies beyond 520 px ignored | Enemy at 550 px ignored by TargetingSystem |
| Test 3 | Damage & Two-Hit Death | 20 damage per hit on 40 HP Chaser | Hit 1: 40 -> 20 HP; Hit 2: 20 -> 0 HP + `enemy_died` emitted once |
| Test 4 | Dead Target Switch | Reference cleared upon target death | When Target 1 dies, targeting switches to Target 2 |
| Test 5 | Projectile Range & Cleanup | Projectile travels and despawns | Despawns upon reaching max range (`queue_free`) |
| Test 6 | Player Contact Damage | Chaser deals contact damage to Player | Player loses 10 HP, enters invulnerability, blocks rapid re-hits |
| Test 7 | Speed Relationship | Player faster than Chaser | Player (280 px/s) > Chaser (105 px/s), player can escape |
| Test 8 | 140° Upper Spawn Arc | Sector math centered at -PI/2 with 140° width | 100% of samples within arc [-160°..-20°] & [420..620 px]; downward vectors excluded |
| Test 9 | Player Target Facing | Visual rotates to face combat target | Faces target at UP (0 rad), RIGHT (PI/2 rad); returns forward (0 rad) when out of range or removed; supports smooth rotation (FACE-01) |
| Test 10 | Chaser Scale & Footprint | Visual & colliders reduced by ~30% | Visual scale (0.7, 0.7), colliders 22.4 & 23.8 px; HP 40, speed 105, contact 10 unchanged |

### Manual Runtime Integration Tests (Main Scene: `Scenes/main/Main.tscn`)
Launch via Antigravity `Run Main Game` or `run_game.bat`:

#### Test 1 — Chaser Pursuit
- Observe `Chaser_Test1` (at 300 px) turn towards green player ship and move smoothly at 105 px/s.
- Move player around using WASD; verify Chaser continuously updates its pursuit vector.

#### Test 2 — Auto-Targeting & Basic Laser Firing
- With Chaser in range (<= 520 px), Basic Laser automatically acquires Chaser.
- HUD shows `Target: Chaser_Test1 (40/40 HP, ~300 px)`.
- Green laser projectile fires automatically with `sfx_laser1.ogg` audio feedback.

#### Test 3 — Projectile Collision & Hit Response
- Laser bolt travels straight at 700 px/s.
- On collision with Chaser, bolt despawns instantly and Chaser flashes white.
- Hit 1 reduces Chaser HP from 40 to 20.
- Hit 2 reduces Chaser HP from 20 to 0.

#### Test 4 — Enemy Death & Next Target Acquisition
- Upon reaching 0 HP, Chaser emits `enemy_died`, plays `sfx_twoTone.ogg`, and frees cleanly.
- HUD updates `Enemies Alive: 2`.
- Basic Laser automatically switches to `Chaser_Test2`.

#### Test 5 — Out of Range Target
- `Chaser_Test3` starts at 650 px (outside 520 px range).
- Weapon does not fire at it until player approaches within range or Chaser flies into range.

#### Test 6 — Enemy Contact Damage & Invulnerability
- Allow a Chaser to contact the player ship.
- Player takes 10 damage (HP 100 -> 90), plays `sfx_shieldDown.ogg`, blinks with 0.75s invulnerability, and receives directional knockback impulse.

#### Test 7 — Infinite World & Chunk Boundary Combat
- Engage combat across chunk boundaries.
- Projectiles and Chasers move smoothly across chunk seams without hitching or reference loss.

---

## Milestone 4 Automated Test Suite (`Scenes/tests/TestM4.tscn`)

Run command:
`& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM4.tscn`

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Real Spawner Cadence | Timed 1.2s cadence without manual stepping | Enemy spawned at ~1.2s via Timer |
| Test 2 | Population Cap & Reactivation | Hard 3/25 cap enforcement | Cap blocks spawn; killing enemy reactivates spawning |
| Test 3 | Bounded Retries & Unverifiable Safety | 10 retries; null ChunkManager returns false | Safe exit; null dependencies reject candidate |
| Test 4 | Upper 140° Arc & Camera Clearance | Spawns in [-160°..-20°] outside camera rect | 20/20 candidates within arc and outside camera rect |
| Test 5 | Moving Player & Negative Coords | Spawner works at (-3500, -4200) with zoom | Safe candidates generated with dynamic camera transforms |
| Test 6 | Real Physics Collisions | Detects L1 Obstacle, L2 Player, L3 Enemy | Shape query accurately detects each layer |
| Test 7 | Far Despawn (2400px) & External Cleanup | Despawns >2400px; purges manual deletions | 0 score reward on despawn; active count purges external free |
| Test 8 | Score Arithmetic & Monotonic Distance | 5 pts/s time, 1 pt/5m distance, 20 pts/kill | Exact step equivalence, monotonic distance, 0-score respected |
| Test 9 | Bounded Reward Bookkeeping | `_rewarded_enemy_ids` pruned on tree exit | Duplicates blocked; dictionary size drops to 0 on tree_exited |
| Test 10 | Combat Signal Chain | Enemy death traverses spawner to ScoreManager | Kills (+1) and score (+20) updated automatically |
| Test 11 | Tree Pause & Death Freeze + Weapon Shutdown | Freezes timing/score/spawn; halts weapons on death | Pauses guarded; death stops weapon firing permanently (M4-DEATH-01) |
| Test 12 | GameplayHUD Signal Sync | Health bar, score, and formatted time | HP updates, score updates, MM:SS and HH:MM:SS formats exact |
| Test 13 | Fresh Run Isolation | New run components zeroed | Clean zero state on fresh instantiation |
| Test 14 | M4-NAV-01 Meteor Avoidance & Local Routing | Routes around circular meteors to reach player | Collinear, off-center, multi-obstacle detours pass; footprint safe; <=105 px/s cap |
| Test 15 | M4-RATE-01 20% Faster Basic Laser Cadence | 2/3s interval (~0.667s, 1.50 shots/s) | 4 shots fired over 2.0s; idle no-fire preserved; death shutdown enforced |

---

## Milestone 5 Automated Test Suite (`Scenes/tests/TestM5.tscn`)

Run command:
`& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . Scenes/tests/TestM5.tscn`

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Clear Enemy in Range Fires | Enemy at (0, 200) without obstacles | Target acquired, >=1 shots fired within 1.0s |
| Test 2 | Centered Meteor Blocks All Shots | Meteor at (0, 100), r=42; Enemy at (0, 200) | 0 auto-shots over 2.5s (3+ cooldowns), null target, direct fire() blocked |
| Test 3 | Removing Meteor Allows Immediate Firing | Obstacle removed via `queue_free()` | Blocked initially, immediately acquires target and fires after removal |
| Test 4 | Moving Meteor Into Path Stops Shots | Obstacle spawned into active firing path | Initial shot fires, all subsequent shots stopped, target cleared |
| Test 5 | Blocked Nearest vs Clear Farther | Near at 150px blocked, Far at 250px clear | Far clear enemy targeted and fired upon; near blocked enemy bypassed |
| Test 6 | All Blocked Gives No Target & Idle Face | All enemies blocked by meteors | Target is null, player visual rotation returns to upward forward facing (0.0 rad) |
| Test 7 | Edge & Tangent Obstacle Clearance | Tangent boundary with 6.0px corridor margin | Inside-tangent blocked, outside-tangent clear, clear enemy fired upon |
| Test 8 | Deep Negative Coordinates | Target and meteor at (-2800, -3500) | Full LOS evaluation and auto-combat function accurately at negative coords |
| Test 9 | Responsive Target Switch on Occlusion | 2 enemies in range; 1st gets occluded | Targeting seamlessly switches to 2nd clear enemy upon 1st occlusion |
| Test 10 | After-Death No-Fire Preservation | Player takes fatal damage | 0 shots fired post-mortem, weapon is inactive, direct fire() rejected |
| Test 11 | XP Drop on Death, Single Collection & Orb Lifecycle | Canonical 10 XP orb; distant orb (>2400px); aged orb (>=120s) | Exactly 1 collection (+10 XP awarded), single-collection guard verified; distant orb (>2400px) and aged orb (>=120s) despawn cleanly (0 XP) |
| Test 12 | Despawn Without Death Grants No XP | Distant despawn (>2400px) | 0 enemy_died signals emitted, 0 XP granted |
| Test 13 | XP Thresholds, Overflow & Multi-Level Jump | Formula scaling & 100 XP grant | Thresholds exact (20, 30, 44, 59), overflow preserved (5 XP), queued to Lv4 (31 XP) |
| Test 14 | Upgrade Choices Generation & Fallbacks | Pool generation uncapped vs capped | Always 3 distinct valid choices; fallbacks (repairs, bounty) when tracks capped |
| Test 15 | Pause Freeze & Sequential Queued Choices | Multi-level-up pause handling | Tree paused on level-up; sequential choices stay paused; resumes after final |
| Test 16 | Basic Laser Level Effects & Multi-Shot LOS | Basic Laser Lv1-5 exact stats & dual-shot bolts | Dmg/interval/rate scaled (Lv2: 28 dmg, Lv3: 2.0 shots/s / 0.50s, Lv4: dual bolts, Lv5: 36 dmg / 2.5 shots/s / 0.40s); ±12px dual bolts evaluate LOS independently per bolt |
| Test 17 | Player Stat Upgrades (Speed & Max HP) | Speed (+30) & Max HP (+25) | Speed updates with normalized diagonals; Max HP heals proportionally and clamps |
| Test 18 | Player Death Precedence & Upgrade Cancellation | Player dies while upgrade menu pending | Upgrade overlay dismissed immediately, tree unpauses, post-mortem XP rejected |
| Test 19 | GameplayHUD Level & XP Synchronization | HUD dynamic signal wiring | Level text, XP bar ratio, and 3-card upgrade overlay display verified |
| Test 20 | Fresh Run Isolation & Clean Reset | Reinitialization of progression state | All values reset cleanly to baseline Lv1 with 0 XP |

---

## Milestone 6 Automated Test Suite (`Scenes/tests/TestM6.tscn`)

The M6 test suite validates the full V1 combat roster, weapons, slots, enemy AI, enemy projectiles, spawner, and progression integration:

```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless Scenes/tests/TestM6.tscn
```

### Test Matrix (Milestone 6 Separated Levels Rework)

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Player-Level Base Stat Scaling (2.5% Compounding) | Base stats scale by (1.025)^(L-1) | Attack: 20.00->20.50->22.08, HP: 100.0->102.5->110.4, Speed: 280.0->287.0->309.1 at Lv1->2->5 |
| Test 2 | Basic Laser Has No Ability Level | Scales only via player level; 0 upgrade cards | ability_level=0, 0 cards in pool, damage matches player level base scaling |
| Test 3 | Rapid Laser Ability Levels 1->7 | Levels 1..7 stat progression & stack multiplier | Base table 15.0->27.0, effective with +5% stack compounding 15.00->36.18, interval 0.250s->0.150s, max level 7 |
| Test 4 | Spread Shot Ability Levels 1->7 | Levels 1..7 stat progression & stack multiplier | Base table 14.0->24.0, effective with +5% stack compounding 14.00->32.16, interval 0.90s->0.60s, bolts 3->5, max level 7 |
| Test 5 | Rapid/Spread Unlock Cards Absent Below Lv5 | Upgrade choices at Lv1..4 | No Rapid or Spread unlock cards appear |
| Test 6 | Rapid/Spread Unlock Cards Appear at Lv5+ | Upgrade choices at Lv5+ | Both Rapid and Spread unlock cards appear in pool |
| Test 7 | Choosing Rapid Removes Basic Permanently | Apply `unlock_rapid` | Active mode = Rapid; Basic permanently converted; Basic cards pruned |
| Test 8 | Choosing Spread Removes Basic Permanently | Apply `unlock_spread` | Active mode = Spread; Basic permanently converted; Basic cards pruned |
| Test 9 | `<Tab>` Cycles Rapid → Spread → Rapid | Input action cycling | Mode switches between Rapid and Spread |
| Test 10 | Combined Unlock Option Appears at Lv7/7 | Gating in ProgressionManager | Absent when either sub-max; offered when both Rapid Lv7 & Spread Lv7 |
| Test 11 | Combined Mode Merged with 60% Component Factor | Apply `unlock_combined` card | Active mode = Combined; Rapid & Spread merged; components deal 60% damage (Rapid 21.71, Spread 19.30) |
| Test 12 | Swarm Group Sizing at Run Start | Group size at Lv1 | Exactly 3 Swarm units spawned per event from start |
| Test 13 | Swarm Scales +1 per 5 Levels | Group size across levels | Lv1->3, Lv4->3, Lv5->4, Lv9->4, Lv10->5, Lv15->6 |
| Test 14 | Swarm Max 10 per Spawn Event | Group size at Lv35, Lv50, Lv100 | Strictly clamped to 10 units max |
| Test 15 | Swarm Spawn Overlap Guard | Candidate placement within 28.0 px | Detects duplicate positions within 28.0 px; re-rolls or rejects duplicates |
| Test 16 | Shooter Standoff and LOS-Gated Firing | 30 HP, 85 px/s, standoff 240-380 px | Maintains standoff; fires when clear; 0 shots fired when meteor blocks |
| Test 17 | Shooter Projectile Deals 8 Dmg to Player | Red projectile on Layer 16 hits player | Player takes 8 damage (100->92 HP), projectile frees immediately |
| Test 18 | Enemy Projectile Lifetime, 40 Cap & Post-Mortem | 3.0s lifetime, 40 cap, player death | Expire at 3.0s, cap bounded at 40, no damage dealt post-mortem |
| Test 19 | Tank Stats and Durability | 160 HP, 55 px/s, 20 contact dmg, 50 score, 25 XP | High durability, survives 3 hits (100 HP remaining) |
| Test 20 | Death Stops Active Mode & Weapon Processing | Player died with active weapon mode | Mode firing stops, processing halted, run stays dead |
| Test 21 | Fresh Run Isolation | New run component reinitialization | Starts with 1 mode (Basic), 0 score, 0 XP, Lv1, 0 active projectiles |
| Test 22 | Ability Cards Stack (+1 Level Each Selection) | Multiple ability card picks | Lv1 -> Lv2 -> Lv3, ability level incremented correctly |
| Test 23 | Milestone 9 Rework Validation (M9-R1..R6) | Ability tags, 0-init stat tracks (M9-R6), overlay isolation, Rapid 15->27, stack +5%, Combined 60% | Fresh stat tracks 0-init/reset (first offer LV 1/4, 4 stacks reach +120/+100 and leave pool); Card tags show LV x/y or SPECIAL; no player level on overlay; HUD displays player LV; Rapid 15->27; +5% compounding; Combined 60%; flat stats |

---

## Milestone 7 Automated Test Suite (`Scenes/tests/TestM7.tscn`)

The M7 test suite validates the hidden DifficultyManager, enemy stat scaling, dynamic weights, spawn cadence and active cap scaling, power-up entity lifecycle, shield absorption mechanics, health/double score/speed boost mechanics, HUD indicator wiring, and fresh run reset:

```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless Scenes/tests/TestM7.tscn
```

### Test Matrix (Milestone 7 Difficulty & Power-Ups)

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | DifficultyManager increments every 45s survival time | Steps 0s->Diff 1, 45.1s->Diff 2, 90.1s->Diff 3, 135.1s->Diff 4 | `current_difficulty` increments every 45s of active survival time |
| Test 2 | Difficulty hidden from HUD (no UI element) | HUD inspection | No label or node containing "diff" or difficulty display exists in GameplayHUD |
| Test 3 | Chaser HP scales x1.10 at Diff 2 vs Diff 1 | Enemy HP multiplier formula | Diff 1 = 40.0 HP, Diff 2 = 44.0 HP (x1.10) |
| Test 4 | Enemy speed scales x1.05 per difficulty step | Enemy speed multiplier formula | Tank Diff 1 = 55.0 px/s, Diff 3 = 60.5 px/s (x1.10) |
| Test 5 | Contact damage scales x1.05 per difficulty step | Contact damage multiplier formula | Chaser Diff 1 = 10.0, Diff 3 = 11.0 (x1.10) |
| Test 6 | Spawn cadence decreases, floored at 0.60s | Cadence scaling formula | Diff 1=1.20s, Diff 2=1.104s, Diff 3=1.008s, Diff 10=0.60s (strictly floored) |
| Test 7 | Active cap increases +5 per diff (max 45) | Active enemy cap formula | Diff 1=25, Diff 2=30, Diff 3=35, Diff 5=45, Diff 10=45 (max 45) |
| Test 8 | Swarm group size +1 per 2 difficulty levels | Swarm group difficulty bonus | Diff 1=3, Diff 2=3, Diff 3=4, Diff 4=4, Diff 5=5 |
| Test 9 | Enemy weights follow table | Dynamic weight table | Diff 1 (30/45/20/5), Diff 2 (25/45/22/8), Diff 3 (20/45/25/10), Diff 4 (15/45/30/10), Diff 5+ (10/45/35/10) |
| Test 10 | Shield absorbs one contact hit, then breaks | Player contact damage with shield | Hit 1: 0 dmg (HP 100->100), shield breaks; Hit 2: deals 20 dmg (HP 100->80) |
| Test 11 | Shield absorbs one projectile hit, then breaks | Player enemy projectile hit with shield | Hit 1: 0 dmg (HP 100->100), shield breaks; Hit 2: deals 8 dmg (HP 100->92) |
| Test 12 | Shield does not stack (refresh timer only) | Multiple shield pickups | Timer refreshes to 10.0s, hit absorption remains strictly 1 hit |
| Test 13 | Health pickup heals 25 HP clamped to max | Health power-up pickup | Heals +25 HP (60->85 HP), clamped at max (90->100 HP) |
| Test 14 | Double Score doubles kill + survival score for 15s | Double score power-up | Survival rate doubles (20 pts in 2s), kill score doubles (20->40 pts), expires at 15s |
| Test 15 | Speed Boost +30% move speed for 10s | Speed boost power-up | Move speed multiplies +30% (280.0->364.0 px/s), expires at 10s |
| Test 16 | Power-up despawns after 12s if uncollected | Uncollected power-up lifetime | Survives at 11.0s, queues free and despawns cleanly at 12.0s |
| Test 17 | Power-up despawns when player >2400 px away | Distant power-up cleanup | Despawns when distance exceeds 2400.0 px |
| Test 18 | Single-collection guard per power-up | Simultaneous pickup triggers | Second pickup attempt rejected; `_is_collected` guard prevents double awards |
| Test 19 | Difficulty resets on new run | Run isolation | Stepped to Diff 4, reset() restores Diff 1 (0.0s time) |
| Test 20 | Death stops power-up timers and removes shield | Player died with active buffs | Death immediately removes active shield and halts all power-up timers |

---

## Milestone 8 Automated Test Suite (`Scenes/tests/TestM8.tscn`)

The M8 test suite validates the Boss encounter system, milestone triggers, single active boss rule, HP scaling, pursuit and charge cycle, direction locking, radial projectile attack, meteor blocking, contact damage scaling, HUD bar visibility, difficulty omission, rewards and power-up ring, spawn interval doubling, queued milestones with 2.0s grace period, player death cleanup, and pause freeze:

```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless Scenes/tests/TestM8.tscn
```

### Test Matrix (Milestone 8 Boss Encounter)

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Boss does not spawn before Diff 5 (180s) | Milestone trigger gating | No boss spawned or queued across Diff 1..4 |
| Test 2 | Boss spawns at Diff 5 | Difficulty milestone trigger | Boss spawns at Difficulty 5 milestone crossing |
| Test 3 | Only one boss active at a time | Single active boss rule | Second milestone (Diff 10) queued; duplicate boss not instantiated |
| Test 4 | First boss HP is exactly 1,500 | Base HP requirement | First boss (Diff 5) max HP is exactly 1500.0 |
| Test 5 | Later boss HP follows scaling formula | HP scaling: `round(1500 * (1 + 0.10 * (diff - 5)))` | Diff 10 = 2250 HP, Diff 15 = 3000 HP, Diff 20 = 3750 HP |
| Test 6 | Boss pursues at 70 px/s | Movement velocity magnitude | Velocity magnitude is exactly 70.0 px/s toward player |
| Test 7 | Charge telegraph 0.8s, dash at 400 px/s for 0.6s | Charge cycle state machine | 3.0s pursuit -> 0.8s telegraph -> 0.6s charge at 400 px/s -> resume pursuit |
| Test 8 | Charge direction locked at telegraph start | Non-homing charge rule | Charge direction locked at telegraph start; does not steer toward moved player |
| Test 9 | Radial fires 12 projectiles evenly spaced every 4s | Radial attack pattern | Exactly 12 projectiles fired in 360° ring |
| Test 10 | Radial projectiles deal 10 damage and expire | Radial projectile effect | Dealt 10 dmg to player (100 -> 90 HP); expires at max range/lifetime |
| Test 11 | Radial projectiles blocked by meteors | Obstacle collision | Projectile is consumed and freed upon impact with Layer 1 meteor |
| Test 12 | Boss contact deals 30 damage (scaled) | Contact damage scaling | Scaled per milestone difficulty: Diff 5 = 36.0 dmg, Diff 10 = 43.5 dmg |
| Test 13 | Boss HUD appears on spawn and hides on death | HUD panel visibility | `BossPanel` shows on spawn, updates on damage, hides on defeat |
| Test 14 | Difficulty remains absent from HUD during boss | Privacy invariant | Difficulty is strictly omitted from HUD during boss encounter |
| Test 15 | Boss awards 500 score and 250 XP exactly once | Kill reward bookkeeping | Boss awards 500 score and 250 XP with single-award guard |
| Test 16 | Boss drops all 4 power-ups plus one XP orb | Rewards ring | Drops 1 XP orb (250 XP) + all 4 power-up types in a 60px ring |
| Test 17 | Normal spawn interval doubles during boss | Spawn cadence gating | Spawner interval doubles from 0.816s -> 1.632s during boss; restores after |
| Test 18 | Milestone crossed during live boss is queued; 2.0s grace | Queued milestone processing | Milestone 10 queued, 2.0s grace waited on boss death, then spawned Diff 10 boss |
| Test 19 | Player death stops boss, clears projectiles, hides HUD | Death precedence | Stops boss state machine, clears all projectiles, hides Boss HUD |
| Test 20 | Level-up pause freezes boss, charge, and radial | Pause freeze | Game pause cleanly halts boss movement, charge, and radial timers |

---

## Milestone 9 Automated Test Suite (`Scenes/tests/TestM9.tscn`)

The M9 test suite validates the complete run lifecycle, main menu, pause overlay, death sequence, game over stats panel, persistence in `user://save.json`, volume/fullscreen settings, and difficulty privacy across 22 behavioral tests:

```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless Scenes/tests/TestM9.tscn
```

### Test Matrix (Milestone 9 Complete Run Lifecycle)

| Test Case | Scope | Expected Result | Pass Criteria |
|-----------|-------|-----------------|---------------|
| Test 1 | Boot lands on MAIN_MENU with no gameplay running | Startup state | `current_state == MAIN_MENU`, world idle, overlays correctly visible/hidden |
| Test 2 | Menu title is exactly SPACE-SHOOTER!! | Title & buttons | Exact title string `SPACE-SHOOTER!!`, PLAY, HIGH SCORE, SETTINGS, QUIT buttons present |
| Test 3 | PLAY starts fresh run at Difficulty 1 | Run initialization | `PLAYING` state, fresh World, Difficulty 1, no boss/queue, player level 1 |
| Test 4 | --autoplay bypasses menu into PLAYING | CLI bypass flag | `--autoplay` detection directly starts game into `PLAYING` state |
| Test 5 | ESC pauses gameplay and freezes tree | Pause trigger | `PAUSED` state, `get_tree().paused == true`, PauseOverlay visible with 5 buttons |
| Test 6 | Continue resumes with no timer jump | Pause resume | `PLAYING` state, `get_tree().paused == false`, overlay hidden, zero timer jump |
| Test 7 | Pause Restart produces clean fresh run | Pause restart | Run reset: `PLAYING` state, unpaused, score reset to 0, Diff reset to 1 |
| Test 8 | Pause Endgame returns to MAIN_MENU with full teardown | Pause endgame | `MAIN_MENU` state, world completely freed (`null`), tree unpaused |
| Test 9 | Pause Quit saves data | Clean quit path | Calls `SaveManager.save_data()` atomically to disk prior to quitting |
| Test 10 | ESC ignored while upgrade cards are open | Upgrade precedence | ESC ignored when `is_presenting_upgrade == true`; run remains playing/upgrade paused |
| Test 11 | ESC ignored after death | Death precedence | ESC ignored during `DEATH_BEAT` and `GAME_OVER_PROMPT` states |
| Test 12 | Death triggers 1.0s beat before GAME OVER prompt | Death beat sequence | 1.0s unpaused beat; transitions to `GAME_OVER_PROMPT` after 1.0s and pauses tree |
| Test 13 | Enter/click during prompt reveals stats panel | Prompt interaction | Enter/click transitions `GAME_OVER_PROMPT` -> `GAME_OVER_STATS`, shows stats panel |
| Test 14 | Stats accuracy and time formatting >99:59 | Stats accuracy | Labels match run stats; `format_time` formats mm:ss and times >99:59 (e.g. 100:50) |
| Test 15 | NEW HIGH SCORE appears only when strictly beaten | Strict tie rule | Record only triggers if `score > high_score`; ties (1000 == 1000) do NOT trigger |
| Test 16 | Records persist across Restart -> Main Menu -> new run | In-memory persistence | Records (1500, 95s, 12 kills, 450m) persist across restarts and fresh runs |
| Test 17 | Records persist across app relaunch | Disk persistence | Save data reloads accurately from `user://save.json` on app restart |
| Test 18 | Records written exactly once per run | Single-write guard | `_has_written_current_run` blocks secondary writes; high score unchanged |
| Test 19 | Corrupt/missing save falls back to defaults without crash | Corrupt safety | Corrupt JSON and deleted file both fall back safely to defaults (0, 0, 0, 0) |
| Test 20 | Settings apply immediately and Back routing | Settings & routing | Volume applies to `AudioServer` immediately; Back returns to Main Menu or paused PauseOverlay |
| Test 21 | HIGH SCORE overlay displays stored records | High Score UI | High Score overlay displays score, time, kills, distance; Back returns to menu |
| Test 22 | Difficulty remains hidden on all screens | Privacy invariant | Difficulty is strictly omitted across all overlays (menu, pause, game over, settings, high score) |

---

## Milestone 10 Automated Test Suite (`Scenes/tests/TestM10.tscn`)

The M10 test suite validates mobile controls, audio buses and volume persistence, state-driven music playback, SFX voice capping and throttling, pooled particle systems with strict faction color rules, trauma camera shake with Reduced Motion damping, and responsive touch targets across 8 comprehensive test sections (64 individual assertions):

```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless Scenes/tests/TestM10.tscn
```

### Test Matrix (Milestone 10 Mobile + Polish)

| Test Section | Focus | Scope | Key Assertions | Pass Criteria |
|--------------|-------|-------|----------------|---------------|
| **Test 1** | Virtual Joystick & Input Abstraction | Drag vector injection & release-to-zero | 8 | Vector normalized; deadzone enforced; `Player.input_override` populated; release zeroes vector and disables override |
| **Test 2** | Touch Pause Path | Touch pause button sizing & signal routing | 7 | Pause button exists and meets ≥48×48 px (`56×56 px`); pause freezes game tree and opens PauseOverlay; resume restores `PLAYING` |
| **Test 3** | Music Bus, Persistence & Migration | Audio bus routing & save migration | 7 | Music bus routed to Master; linear dB volume matches; missing `music_volume` defaults to 0.8; `reduced_motion` defaults to false; existing records preserved |
| **Test 4** | Music Theme State Switching | Crossfading track transitions | 5 | `MAIN_MENU` triggers `menu_theme.ogg`; `PLAYING` triggers `gameplay_theme.ogg`; `PAUSED`/`DEATH_BEAT` retain track without restart; menu switch crossfades back |
| **Test 5** | SFX Bus Routing & Voice Cap | Bus configuration & rate limiting | 5 | SFX bus routed to Master; voice pool capped at 16; 0.05s per-sound throttle guard prevents machine-gunning |
| **Test 6** | Particles & Faction Color Rule | 32-emitter CPUParticles2D pool & colors | 9 | VFXManager pre-allocates 32 emitters; Chaser orange-red, Swarm yellow, Shooter cyan-blue, Tank magenta; strictly non-green for all enemies |
| **Test 7** | Camera Trauma Shake & Reduced Motion | Camera-only isolation & accessibility | 8 | Offset length ≤8 px; rotation ≤0.5° (0.0087 rad); player physics position completely unaffected; `reduced_motion` dampens shake by ~50%+ |
| **Test 8** | Responsive Touch Targets & Privacy | Interactive button sizing & hidden difficulty | 15 | All buttons across all overlays meet ≥44×44 px minimum height; Difficulty is strictly absent from all UI nodes |
| **Test 9** | Upgrade Presentation Pause Guarantee | Tree freeze & world VFX freeze across queued picks | 14 | World and VFXManager pausable; level-up pauses tree; sequential choices keep tree paused until last choice; death precedence |
| **Test 10** | Weapon Overclock Card & Damage Scaling | Repeatable +5% attack card, additive formula, pool cap | 20 | "Weapon Overclock" card appears with tag `LV x/5`; stacks 1..5 additively (+5%..+25%) on all modes; leaves pool at 5/5; resets to 0 |
| **Test 11** | Focus Targeting & Meteor LOS Gating | Corner reticle, meteor blocking, retargeting, death fallback | 21 | Reticle strictly non-green; all weapons focus on selected target; meteor LOS blocks fire & dims reticle; empty click clears; target death auto-falls back to nearest |

---

## Performance Benchmark (`Scenes/tests/BenchmarkM10.tscn`)

A 90-second sustained automated gameplay benchmark was performed on the test system (Godot 4.7.2 Forward+ at 1280×720 with full spawning, combat, and VFX):

| Metric | Measured Baseline (M9) | Optimized Target (M10) | Milestone 10 Result | Margin vs Target |
|--------|------------------------|------------------------|---------------------|------------------|
| **Frame Rate** | 60.0 FPS | ≥ 60.0 FPS | **128.0 FPS** | +113% (2.1× budget) |
| **Average Frame Time** | 16.6 ms | ≤ 16.6 ms | **7.73 ms** | -53% frame time |
| **Frame Spikes > 16.6 ms** | ~10 frames | Minimal | **3 frames (0.03%)** | Optimal smoothness |
| **Frame Spikes > 33.3 ms** | ~3 frames | Minimal | **2 frames (0.02%)** | Clean rendering |
| **Active Node Count** | Variable (2200+) | Bounded | **Bounded (1232..2001)** | Emitter pooling active |
| **Static Memory Usage** | ~110 MB | ≤ 150 MB | **84.62 MB** | 43% below ceiling |

---

## Regression Test Matrix (Milestones 1–10)

| Suite | Scope | Tests / Assertions | Result |
|-------|-------|-------------------|--------|
| `TestM1.tscn` | Movement, Health, Knockback, Invulnerability | 5 sections / 21 assertions | **100% PASS** |
| `TestM2.tscn` | Procedural Infinite World, Chunks, Determinism | 6 / 6 tests | **100% PASS** |
| `TestM3.tscn` | Basic Combat Loop, Chaser Enemy, Projectiles | 10 / 10 tests | **100% PASS** |
| `TestM4.tscn` | Timed Spawner, Score, HUD, Obstacle Routing | 15 / 15 tests | **100% PASS** |
| `TestM5.tscn` | Progression, Upgrades, Line of Sight (LOS) | 20 / 20 tests | **100% PASS** |
| `TestM6.tscn` | Full Combat Roster, Attack Modes, Stacking | 23 / 23 tests | **100% PASS** |
| `TestM7.tscn` | Hidden Difficulty Scaling, Power-Ups | 20 / 20 tests | **100% PASS** |
| `TestM8.tscn` | Boss Encounter, Charge, Radial Attack, Rewards | 20 / 20 tests | **100% PASS** |
| `TestM9.tscn` | Run Lifecycle, Overlays, Save Persistence | 22 / 22 tests | **100% PASS** |
| `TestM10.tscn` | Mobile Controls, Audio, Particles, Shake, Rework R1–R3 | 11 sections / 124 assertions | **100% PASS** |

### Exit-Code and Teardown Expectations

Every suite above and every real-main run should finish with exit code `0` and **no** `ObjectDB instances were leaked at exit` / `resources still in use at exit` lines.

- `AudioManager` stops all playbacks on window close and quits two frames later (`shutdown_and_quit`), so normal desktop exits are clean.
- Headless (`--headless`) and `--quit-after` automation runs skip actual audio playback, because the Dummy audio driver never mixes and therefore can never retire started playbacks.
- If a teardown warning ever reappears, run once with `--verbose` and check the `Leaked instance:` lines to identify the offending object before changing code.


---

## Future Automated Testing Strategy

- Introduce GDUnit4 or Gut for unit/integration tests in Milestone 5+.
- Test HealthComponent in isolation (unit tests for `take_damage`, `heal`, `reset`).
- Integration tests for full damage flow via simulated body_entered signals.
- CI/headless smoke tests when export pipeline is established.

---

## Performance Considerations

- Target: steady 60 FPS at 1280×720 with 50+ enemies on screen.
- Profile in Milestone 4 when enemy spawning is active.
- No performance work required in Milestone 1.
