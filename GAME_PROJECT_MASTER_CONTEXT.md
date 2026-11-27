# GAME PROJECT MASTER CONTEXT

## Latest user steering - Milestone 10 COMPLETE (Mobile + Polish + R1–R3; User Sign-Off 2026-11-27)

Milestone 10 (Mobile + Polish) and Rework R1–R3 are fully implemented and verified per `prompt.md` §16:
- **R1 (Upgrade Presentation Pause Guarantee & VFX Freeze)**: `VFXManager` and all 32 pooled emitters set to `PROCESS_MODE_PAUSABLE`. `World` guaranteed `PROCESS_MODE_PAUSABLE`. Sequential queued level-ups keep `get_tree().paused = true` and world entities/VFX frozen until the last queued choice is selected. Death precedence strictly honored.
- **R2 (Weapon Overclock Card)**: Repeatable +5% attack damage upgrade card ("Weapon Overclock") with tag `LV x/5` offered when `attack_power_level < 5`. Stacks additively (`1.0 + 0.05 * attack_power_level`) on top of all existing tables and formulas across all modes (Basic Laser, Rapid Laser, Spread Shot, Combined mode components). Leaves upgrade pool at 5/5; resets to 0 on new run/restart.
- **R3 (Click/Tap Enemy Focus Targeting)**: Left-click and screen touch with forgiving ~40 px body radius selects an active enemy as the focus target. Display-only corner-bracket reticle (`FocusReticle.gd`, `top_level = true`, `z_index = 25`, strictly white/cyan, never green) follows target. All active weapon modes fire at focus target. Focus never bypasses meteor line of sight (holds fire and dims reticle to 0.35 alpha). Clicking empty space clears focus back to automatic nearest-target. Target death automatically falls back to nearest visible enemy. Retargeting available anytime.
- Verification: `TestM10` expanded to 11 test suites with 124/124 passing assertions (100%). Full regression suite `TestM1` through `TestM10` all passing 100% (exit code 0). Real `Main.tscn` runs verified via `--lifecycle-demo`, `--touch-demo`, and dedicated `--m10-rework-demo`. The user confirmed the build completed and tested on 2026-11-27. Milestone 10 and the planned roadmap are COMPLETE; no Milestone 11 is authorized.

Current status: Milestone 10 COMPLETE (user sign-off 2026-11-27). Milestones 0 through 10 COMPLETE.
- M10-01: Virtual joystick + input abstraction (CanvasLayer 40, base 140px, knob 60px, deadzone 0.15, Player.input_override path, release-to-zero, --touch-demo).
- M10-02: Touch pause (56×56 px button ≥48px) and touch targets (≥44px across all overlays).
- M10-03: Responsive UI, safe-area insets, aspect ratio matrix (16:9, 19.5:9, 4:3, ultrawide).
- M10-04: AudioManager + Music bus + music_volume setting & save migration (CC0 menu_theme.ogg / gameplay_theme.ogg).
- M10-05: SFX expansion (all entities mapped to SFX bus, 16-voice pool, 0.05s throttle guard).
- M10-06: Particles & hit feedback (VFXManager 32-emitter pool, faction colors strictly non-green).
- M10-07: Screen shake & hit feedback (Camera2D trauma shake ≤8px, ≤0.5°, reduced_motion toggle).
- M10-08: Neon polish (WorldEnvironment 2D glow, chunk starfield, subtle vignette, thruster trails).
- M10-09: Performance measurement & pooling (90s benchmark 128.0 FPS, 7.73 ms, 84.6 MB static memory).
- M10-10: Data-only balance tuning (validated across benchmark & demo runs; formulas unchanged).
- M10-11: Cross-platform readiness (export matrix documented in ARCHITECTURE.md; zero platform-specific APIs).
- M10-12: TestM10 (124/124, 11 suites), TestM1–M9 regressions 100%, real Main.tscn desktop, touch-demo, and rework-demo runs, docs sync.
- M9-01: Run-state machine in Main.tscn (MAIN_MENU, PLAYING, PAUSED, DEATH_BEAT, GAME_OVER_PROMPT, GAME_OVER_STATS, SETTINGS, HIGH_SCORE), input gating, autoplay bypass, full run teardown.
- M9-02: Main Menu overlay (title 'SPACE-SHOOTER!!', PLAY / HIGH SCORE / SETTINGS / QUIT, mouse + keyboard navigation, no gameplay running).
- M9-03: Pause overlay (ESC toggle, Continue / Restart / Settings / Endgame / Quit, full freeze, level-up and death precedence).
- M9-04: Death sequence (1.0s death beat, translucent frozen arena, GAME OVER prompt, Enter/click reveal).
- M9-05: Game Over stats panel (score, time mm:ss >99:59, kills, distance, NEW HIGH SCORE strict tie rule, Restart / Endgame / Quit).
- M9-06: Persistence in user://save.json (records + settings, atomic write via tmp file, corrupt-safe fallback to defaults, strict-greater rule, single-write guard).
- M9-07: Settings overlay (master/SFX volume, fullscreen, Back returns to opener) and HIGH SCORE overlay (shows all 4 records).
- M9-08: Automated TestM9 (22/22 PASS), TestM1-M8 regressions (100% PASS), real Main.tscn lifecycle demonstration via run_game.bat, docs sync.
- M9-R1..R5: M9 Balance Rework: ability tags LV x/y, Rapid 15->27, +5% stack compounding, Combined 60% component factor, Basic conversion.
- M9-R6: Stat tracks 0-based: `speed_level` and `max_health_level` initialize and reset to 0; first card reads `LV 1/4`, 4 stacks reach `LV 4/4` and leave pool.
- M9-09: User verification & milestone closure (COMPLETE).
- M8-01: BossData.tres and Boss.tscn (enemyBlack5.png at 2.2 scale, CircleShape2D radius 75.0, ContactArea radius 80.0, Layer 4).
- M8-02: BossEncounterManager (every 5 diff levels, single active boss rule, FIFO milestone queue, 2.0s grace period, new-run reset).
- M8-03: Pursuit (70 px/s) + telegraphed charge (0.8s telegraph, locked direction, 400 px/s for 0.6s).
- M8-04: Radial attack (12 projectiles, 10 dmg, 180 px/s, meteor-blocked, Layer 16 EnemyProjectiles, 40 cap).
- M8-05: Boss HUD bar (top-center, BOSS label, current/max HP, difficulty hidden).
- M8-06: Rewards (500 score, 250 XP in one orb, 4 power-ups in 60px ring, exactly-once guard, spawn interval x2 during fight).
- M8-07: Automated TestM8 (20/20 PASS), TestM1-M7 regressions (100% PASS), real Main.tscn run to Diff 5.
- M8-08: User visual playtest acceptance (COMPLETE - user sign-off 2026-11-18).
- M7-01: Hidden DifficultyManager (45s survival timer, 10% HP / 5% speed / 5% damage scaling per step, cadence floored at 0.60s, cap +5 up to 45, Swarm group size +1 per 2 diffs).
- M7-02: Spawner dynamic weights: Diff 1 (30/45/20/5), Diff 2 (25/45/22/8), Diff 3 (20/45/25/10), Diff 4 (15/45/30/10), Diff 5+ (10/45/35/10).
- M7-03: PowerUp entity on Collision Layer 6 (bitmask 32), monitoring Mask 2 (Player), 8% base drop with x1.30 enemy-type bonuses, 12s despawn, 2400px despawn, single-collection guard.
- M7-04: Shield power-up absorbs one contact or projectile hit, completely negates damage, breaks on hit, no stacking hit points, 10s timer refresh.
- M7-05: Health (+25 HP clamped), Double Score (2x kills and survival rate for 15s), Speed Boost (+30% speed for 10s), player death cleanup.
- M7-06: GameplayHUD PowerUpsPanel displaying active buff indicators/timers; Difficulty strictly hidden.
- M7-07: Automated TestM7 (20/20 PASS across 3 runs), TestM1-M6 regressions (100% PASS), and real Main.tscn sustained run (50.0s run stepping to Diff 2 at 45.0s, 75 kills, Lv8).
- M7-08: User visual playtest acceptance (COMPLETE - user sign-off 2026-11-18).
- M6-01 through M6-08: Separated player level vs ability level, ability max 7, Combined at both max with 50% attack reduction, Rapid/Spread unlock at level 5, one orb per enemy death, Swarm group sizing. User visual playtest passed 2026-11-18.
- M5-LOS-01: TargetingSystem.gd and BasicLaser.gd query PhysicsDirectSpaceState2D against Layer 1 (World obstacles) using center firing ray and lateral corridor clearance rays (6.0 px margin matching PlayerProjectile radius). Occluded candidates bypassed; recheck at firing moment; direct fire() blocked when occluded. FACE-01 idle return to UP when all targets blocked.
- M5-01: XP Orbs drop on Chaser death at death position with single-collection guard, 0 XP on non-death despawn, run-scoped progression with explicit threshold formula `20 + 10 × (level - 1)^1.25`, exact overflow preservation, multi-level jump handling.
- M5-02: Upgrade choice pool offering 3 distinct valid choices, keyboard (1/2/3) and mouse clickable, sequential presentation of queued level-ups while remaining paused, gameplay unpaused after final choice. Basic Laser Lv1-5 (Lv4 dual-shot with per-bolt LOS evaluation), player stats (move speed +30 px/s with diagonal normalization, max HP +25 with proportional heal), deterministic fallbacks (Field Repairs, Data Bounty).
- M5-03: GameplayHUD integration with level label, animated XP progress bar, XP text, responsive 3-card upgrade overlay, and death/pause precedence (no upgrade UI after death, no resume of dead run).
- M5-04: Comprehensive 20-test automated suite (TestM5.tscn) with 100% pass rate; zero regression in TestM1-M4.
- M5-05: Real main scene runtime verification via standard project launch command `run_game.bat` against `Scenes/main/Main.tscn` (30.1s sustained, 18 kills, 510 score).
- M5-06: Unused-file audit completed (manifest: "none"), documentation synchronized across all 8 project docs.
- M5-07: User playtest passed and signed off 2026-11-14.

## Historical note — Milestone 4 follow-up (2026-09-26 to 2026-10-11)
*(Preserved historical log: User subsequently confirmed "M4 playtest passed" on 2026-10-11, fully accepting M4. Milestone 5 is now the active phase).*

M4-DEATH-01 is COMPLETE: user confirmed "death fix verified" after Codex code review and passing automated regression. M4-NAV-01 (Chaser meteor detection and local obstacle routing) and M4-RATE-01 (20% faster Basic Laser firing rate, 2/3s interval = ~0.666667s, 1.50 shots/s) are IMPLEMENTED and verified via automated TestM4 suite (15/15 tests passing, 100%), regression tests (TestM1, TestM2, TestM3 all passing 100%), and sustained live Main scene runtime execution (42.7s session, 26 kills, enemy contact damage, death freeze). Preserved combat stats: Chaser HP 40, Speed 105 px/s, Contact Dmg 10; Basic Laser Dmg 20, Range 520, Speed 700. All M4 systems accepted complete.

## 1. Document Purpose

This file is the long-term authoritative development-context document for AI agents working on this Godot game repository.

Its purpose is to allow a new ChatGPT CLI, Codex CLI, Antigravity agent, or other coding agent to understand the intended game, established architecture, completed milestones, current implementation state, development conventions, and remaining work without requiring the original planning conversation.

This file was created specifically to preserve enough planning and development context for new CLI sessions working directly inside the project repository.

Future agents must follow this order:

```text
1. Read GAME_PROJECT_MASTER_CONTEXT.md
2. Inspect the actual repository
3. Read the repository's /docs files
4. Inspect project.godot
5. Inspect existing scenes/scripts/resources
6. Compare repository state against this document
7. Resolve discrepancies before modifying architecture
8. Continue from the first genuinely incomplete task
```

Important rules:

- The actual repository is the final authority on what currently exists.
- This document is the authority on the planned design unless a later intentional architecture/design change is documented.
- Never blindly recreate a system that already exists.
- Never overwrite working architecture simply because another implementation would also work.
- Preserve confirmed design decisions unless there is a clear technical reason to change them.
- Record intentional changes.
- Verify features before marking them complete.
- Update this file as meaningful milestones are completed.
- Preserve historical milestone/task IDs.

This file functions simultaneously as:

1. Game Design Specification
2. Technical Architecture Document
3. Development Roadmap
4. Progress Tracker
5. AI Agent Context File
6. Implementation Handoff Document

---

# 2. Game Overview

## 2.1 Core Identity

**CONFIRMED**

Engine:

```text
Godot 4.x
```

Genre:

```text
2D top-down endless survival / roguelite arena
```

Visual direction:

```text
Neon sci-fi / space shooter
```

Core structure:

```text
Endless looping run
```

The player controls a spaceship travelling through an effectively infinite environment while enemies continually threaten the player.

The player survives as long as possible, automatically attacks enemies, gains upgrades during the current run, and accumulates score.

Difficulty increases continuously as survival time increases.

There is no fixed final level in the main gameplay loop.

---

## 2.2 Player Fantasy

The player controls a fast green sci-fi spaceship moving through an endless hostile space environment.

The intended player experience emphasizes:

- movement
- positioning
- dodging
- survival
- navigating around obstacles
- automatic combat
- selecting upgrades
- reacting to increasing enemy pressure
- surviving boss encounters
- achieving higher scores

The player does not need to manually aim and fire the primary weapon system.

Combat is designed around automatic targeting so the player can focus on movement and survival.

---

## 2.3 Confirmed Visual Convention

**CONFIRMED / IMPLEMENTED where applicable**

Player:

```text
Green spaceship
```

Current implemented player asset:

```text
playerShip1_green.png
```

Current Chaser enemy:

```text
Red enemy spaceship
```

Reported asset:

```text
enemyRed1
```

General intended color convention:

```text
Player / friendly effects:
Green / cyan

Enemies:
Red / yellow / blue / purple or other clearly non-green colors

Hazards:
Brown / orange / red where appropriate
```

Gameplay readability takes priority over visual complexity.

---

## 2.4 World Structure

**CONFIRMED / VERIFIED at milestone level**

The world is effectively infinite.

It uses chunk-based procedural generation rather than one fixed arena.

Conceptually:

```text
        [Chunk][Chunk][Chunk]
        [Chunk][Player][Chunk]
        [Chunk][Chunk][Chunk]
```

As the player moves:

```text
Player travels
    ↓
Required nearby chunks calculated
    ↓
Missing chunks generated
    ↓
Distant chunks unloaded
    ↓
Player continues indefinitely
```

Planned initial chunk size:

```text
1024 × 1024 px
```

Planned active radius:

```text
approximately 2 chunks
```

Milestone 2 was explicitly reported by the user as completed and passed.

Exact repository implementation must still be inspected by a fresh CLI agent.

---

## 2.5 Combat Style

**CONFIRMED / VERIFIED for first weapon + Chaser**

Combat is primarily automatic.

The player:

```text
Moves
Dodges
Positions
Collects upgrades
```

The weapon system:

```text
Detects enemies
Selects valid target
Checks range
Fires automatically
Applies damage through projectiles
```

Initial target priority:

```text
Nearest valid enemy within weapon range
```

The currently implemented first combat loop consists of:

```text
Chaser
↓
Player Basic Laser acquires Chaser
↓
Projectile fires automatically
↓
Projectile hits Chaser
↓
Chaser loses HP
↓
Chaser dies
↓
Targeting system can acquire another enemy
```

Milestone 3 combat was reported fully passed before the later refinement request.

---

## 2.6 Game Progression

The game continues indefinitely.

Progression occurs in two different ways:

### Run Progression

Resets on death:

- player level
- XP
- weapon levels
- unlocked run weapons
- temporary effects
- run-specific statistics

### Persistent Records

Remain between runs:

- high score
- longest survival
- highest kills
- longest distance
- settings

No account/server/cloud system is required for V1.

---

## 2.7 Current High-Level Development State

According to the latest confirmed conversation state:

```text
Milestone 0 — Project Foundation              VERIFIED COMPLETE
Milestone 1 — Player Prototype                VERIFIED COMPLETE
Milestone 2 — Infinite World                  VERIFIED COMPLETE
Run/Debug Infrastructure                      IMPLEMENTED / REPORTED COMPLETE
Milestone 3 — Chaser + Basic Laser            VERIFIED COMPLETE
Milestone 3 Post-Completion Refinement         VERIFIED COMPLETE (Reconciled from repo & docs)
FACE-01 — Return Player Upward when Idle      VERIFIED COMPLETE (Codex review + user visual verification)
Milestone 4 — Enemy Spawning + Score           COMPLETE (user sign-off 2026-10-11)
Milestone 5 — XP + Upgrade System              COMPLETE (user sign-off 2026-11-14)
Milestone 6 — Full V1 Combat                   COMPLETE (user sign-off 2026-11-18)
Milestone 7 - Difficulty + Power-ups           COMPLETE (user sign-off 2026-11-18)
Milestone 8 — Boss                             COMPLETE (user sign-off 2026-11-18)
Milestone 9 - Complete Run Lifecycle           COMPLETE (M9-R1 through M9-R6 verified; user closure 2026-11-19)
Milestone 10 - Mobile + Polish                 COMPLETE (user sign-off 2026-11-27)
```

Milestone 3 post-completion refinements (M3-R01 through M3-R07) were confirmed complete based on repository artifacts (SpawnArcHelper, Chaser 0.7 scale, facing logic, TestM3 suite). On 2026-09-26, user directed task FACE-01 to return the player ship to forward facing (upward, rotation = 0) when no target exists or is in range; this has been implemented and verified.
Milestone 4 (M4-01 through M4-10 plus M4-NAV-01/M4-RATE-01) is COMPLETE with user visual sign-off confirmed on 2026-10-11. Milestone 5 (LOS prerequisite M5-LOS-01, XP orbs, levels, upgrade selection pool, pause freeze, HUD integration, 20/20 automated tests, and a real-main progression run to Lv6) is COMPLETE with user sign-off on 2026-11-14. Milestone 6 (M6-01 through M6-08) is COMPLETE - user visual playtest passed 2026-11-18. Milestone 7 (M7-01 through M7-08) is COMPLETE with user visual playtest passed 2026-11-18. Milestone 8 (M8-01 through M8-08) is COMPLETE - user visual playtest passed 2026-11-18. Milestone 9 implementation is COMPLETE per `prompt.md` with TestM9 (22/22 PASS), regressions (100% PASS), and real-main lifecycle demonstration; the 2026-11-19 user playtest raised five findings now authorized as rework M9-R1 to M9-R5.

---

# 3. Core Gameplay Loop

The intended complete gameplay loop is:

```text
Launch Game
    ↓
Main Menu
    ↓
Start Run
    ↓
Generate Infinite World
    ↓
Spawn Player
    ↓
Player Moves / Explores
    ↓
Enemies Spawn
    ↓
Automatic Weapons Attack
    ↓
Player Dodges / Positions
    ↓
Enemies Die
    ↓
Gain Score + XP
    ↓
Collect XP
    ↓
Level Up
    ↓
Choose Upgrade
    ↓
Weapons / Stats Improve
    ↓
Hidden Difficulty Increases
    ↓
Enemy Density / Strength / Variety Increase
    ↓
Boss Milestone
    ↓
Boss Encounter
    ↓
Continue Endless Loop
    ↓
Player HP Reaches 0
    ↓
Game Over
    ↓
Calculate Run Statistics
    ↓
Compare / Save High Score
    ↓
Restart or Main Menu
```

## 3.1 Exploration Stage

The player moves freely in a top-down environment using:

- WASD
- arrow keys
- future touch joystick

The infinite chunk system continuously creates world space around the player.

---

## 3.2 Combat Stage

The player does not need to manually fire the current weapon.

The weapon controller selects valid enemies and fires automatically.

The player's skill comes mainly from:

- movement
- positioning
- managing distance
- avoiding enemies
- avoiding obstacles
- upgrade choices

---

## 3.3 Progression Stage

Enemies will eventually drop XP.

The intended sequence is:

```text
Enemy dies
    ↓
XP orb appears
    ↓
Player collects XP
    ↓
XP bar increases
    ↓
XP threshold reached
    ↓
Gameplay pauses
    ↓
3 upgrade choices presented
    ↓
Player selects one
    ↓
Gameplay resumes
```

This system is IMPLEMENTED in Milestone 5, which is COMPLETE with user sign-off (2026-11-14).

---

## 3.4 Difficulty Stage

The hidden difficulty level is driven primarily by survival time rather than score.

Planned baseline:

```text
Difficulty increases every ~45 seconds
```

The difficulty number is not shown directly to the player.

Difficulty influences:

- enemy quantity
- enemy spawn frequency
- enemy HP
- enemy damage
- enemy speed
- enemy type probability
- swarm size
- obstacle density
- elite chance
- boss encounters
- potentially power-up rarity

---

# 4. Complete Feature Specification

## 4.1 Player Movement

**Purpose**

Provide responsive multidirectional spaceship movement.

**Player Experience**

The player should be able to smoothly move around the world using desktop controls and later mobile controls.

**Expected Behaviour**

Supported inputs:

```text
WASD
Arrow Keys
Future touch joystick
```

Movement should:

- normalize diagonals
- avoid diagonal speed advantage
- use physics correctly
- collide with world geometry
- remain responsive after knockback
- remain independent of ship facing direction

Initial planned speed:

```text
280 px/s
```

**Technical Design**

The architecture separates input from movement.

Conceptually:

```text
Keyboard / Arrow Keys / Future Touch
               ↓
        Input Controller
               ↓
        Movement Direction
               ↓
         Player Movement
```

**Dependencies**

- Player scene
- Godot input actions
- collision
- physics body

**Current Status**

```text
VERIFIED
```

**Verification**

Milestone 1 manual and automated verification reported movement passing.

---

## 4.2 Player Facing / Orientation

**Purpose**

Make the ship visually face the enemy that the automatic weapon is currently attacking.

**Player Experience**

The player should visually understand which enemy is currently being targeted.

**Expected Behaviour**

Requested after Milestone 3 completion:

```text
TargetingSystem selects enemy
      ↓
Player faces exact current target
      ↓
Weapon fires
```

When target changes:

```text
Player rotates toward new target
```

When no valid target exists or target is out of range (idle):

```text
Return to forward facing (screen/world UP, rotation = 0.0)
```

*(Note: On 2026-09-26, user directed task FACE-01, superseding the earlier M3-R03 behavior of keeping the last facing direction. Idle/no-target state now deterministically faces upward.)*

Movement remains independent of facing.

**Technical Design**

Reuses the existing combat target from `WeaponController.get_current_target()` rather than running a separate target search.
The player ship sprite `playerShip1_green.png` points UP at `Visual.rotation = 0.0`. Target angle adds `SPRITE_FORWARD_OFFSET = PI / 2.0`.
When no valid target exists (or target is out of range / destroyed / queued for deletion), `desired_rotation` defaults to `0.0` (upward).
Rotation policy obeys `rotation_speed`: if `0.0`, rotates immediately; if `> 0.0`, smoothly interpolates with `rotate_toward()`.
Guard against near-zero target direction when positions coincide falls back deterministically to forward facing (`0.0`).

**Current Status**

```text
VERIFIED COMPLETE (FACE-01: Codex review + user visual verification passed)
```

**Verification**

Verified through `TestM3.gd` automated test harness (100% pass) and runtime execution of configured main scene `Scenes/main/Main.tscn` via `run_game.bat`. All acceptance criteria passed.

---

## 4.3 Player Health

**Purpose**

Control survivability and death.

**Expected Behaviour**

Initial values:

```text
Max HP: 100
Starting HP: 100
```

Damage sources eventually include:

- enemies
- enemy projectiles
- obstacles
- bosses

Health must remain within:

```text
0 <= health <= max_health
```

Natural regeneration:

```text
None
```

Recovery:

```text
Health pickups
```

**Technical Design**

Reusable component:

```text
HealthComponent.gd
```

Expected API discussed:

```text
take_damage(amount)
heal(amount)
reset_health()
```

Relevant signals discussed:

```text
health_changed
damaged
healed
died
```

**Current Status**

```text
VERIFIED
```

Milestone 1 reported complete.

---

## 4.4 Damage Invulnerability

**Purpose**

Prevent contact hazards from damaging the player every physics frame.

Initial duration:

```text
~0.75 seconds
```

Expected flow:

```text
Damage
↓
Player becomes temporarily invulnerable
↓
Additional collision damage ignored
↓
Timer expires
↓
Player can take damage again
```

Visual feedback implemented during Milestone 1 refinement:

```text
hit flash
invulnerability blink
```

**Current Status**

```text
VERIFIED
```

---

## 4.5 Knockback

**Purpose**

Provide clear physical feedback and separate the player from hazards/enemies.

Expected behaviour:

- push player away from damage source
- short controlled displacement/impulse
- player regains normal movement
- no permanent input lock

**Current Status**

```text
VERIFIED
```

---

## 4.6 Player Death

The full Game Over flow is not yet implemented.

Current prototype death behaviour exists.

Requirements already verified in Milestone 1:

- health reaches zero
- one death event
- no repeated death signal spam
- no invalid negative-health behaviour
- minimal prototype death response

Full death → Game Over → statistics → restart belongs to Milestone 9.

**Current Status**

```text
PARTIALLY IMPLEMENTED
```

Prototype death is verified.

Full run lifecycle is PLANNED.

---

## 4.7 Camera

The Camera2D follows the player.

Requirements:

- stable player tracking
- works in infinite world
- no fixed-map boundary assumption

**Current Status**

```text
VERIFIED
```

---

## 4.8 Infinite World

**Purpose**

Allow the player to travel indefinitely.

**Expected Behaviour**

- chunks load around player
- chunks unload when distant
- active world remains bounded
- negative coordinates function correctly
- player never sees empty space due to late loading
- obstacle generation occurs per chunk
- world can regenerate chunks deterministically if using documented seed strategy

Planned chunk size:

```text
1024 × 1024 px
```

Planned active radius:

```text
2 chunks
```

Potential retention/unload radius:

```text
3 chunks
```

This was suggested but actual repository configuration must be verified.

**Technical Design**

Expected components:

```text
WorldManager
ChunkManager
Reusable Chunk scene
Environment generation
Obstacle generation
Distance tracking
```

**Current Status**

```text
VERIFIED AT MILESTONE LEVEL
```

User explicitly reported Milestone 2 completed and passed.

Exact repository implementation details are not present in the conversation and must be inspected.

---

## 4.9 Procedural Obstacles

Planned obstacle density:

```text
approximately 4–7 obstacles per chunk
```

Intended asset sources:

```text
SpaceShooterRedux meteors / asteroids / debris
```

Known asset used in earlier milestone:

```text
meteorBrown_big1.png
```

Placement validation should avoid:

- spawning directly on player
- excessive overlap
- fully trapping player
- impossible start area

**Current Status**

```text
IMPLEMENTED as part of Milestone 2, exact implementation UNKNOWN from conversation
```

Repository inspection required.

---

## 4.10 Distance Tracking

Distance must track cumulative travel, not displacement from spawn.

Correct concept:

```text
previous_position
↓
current_position
↓
movement_delta
↓
total_distance += delta_distance
```

Example:

```text
500 m east + 500 m west = 1000 m travelled
```

not zero.

Distance will later contribute to score.

**Current Status**

```text
VERIFIED AT MILESTONE LEVEL
```

Exact pixel-to-meter conversion should be verified in repository.

---

## 4.11 Enemy Foundation

**Purpose**

Provide reusable architecture for all enemy types.

Known implemented files:

```text
EnemyBase.gd
EnemyData.gd
EnemyBase.tscn
```

Expected shared concerns:

- health
- collision
- common enemy identity
- death
- signals
- shared configuration/data

The architecture must avoid duplicating common enemy logic in every enemy.

**Current Status**

```text
VERIFIED
```

---

## 4.12 Chaser Enemy

Known implemented files:

```text
Chaser.gd
Chaser.tscn
```

Implemented visual:

```text
enemyRed1 sprite
```

Implemented values:

```text
Health: 40
Speed: 105 px/s
Contact Damage: 10
```

Behaviour:

```text
Find player
↓
Move toward player
↓
Continue pursuit
```

No advanced pathfinding was required for Milestone 3.

**Current Status**

```text
VERIFIED
```

### Requested Post-Milestone Refinement

After Milestone 3 passed, the user requested:

1. Chasers/enemies should originate primarily from the top within an approximately **140° arc**.
2. Player must face the exact enemy currently being shot.
3. Chaser enemy visual/collision size should be reduced by approximately **30%**.

Historically, these requests were initially logged as unconfirmed in this document. However, `docs/PROCESS_STATUS.md` records them as completed and passed under tasks M3-R01 through M3-R07 on 2026-09-24. Repository inspection confirmed that the implementation artifacts exist (`SpawnArcHelper.gd`, `Chaser.tscn` 0.7 scale, `TestM3.gd`), and fresh automated test runs (TestM3.tscn) verify all three refinements pass 100%. On 2026-09-26, follow-up task FACE-01 updated player facing to return forward (upward) when idle.

Therefore:

```text
REFINEMENT STATUS: VERIFIED COMPLETE
```

---

## 4.13 Enemy Size Refinement

Requested new scale:

```text
70% of current size
```

Equivalent:

```text
~30% reduction
```

Both visual sprite and collision footprint were resized to remain aligned.

Enemy stats remain:

```text
HP: 40
Speed: 105 px/s
Contact Damage: 10
```

**Current Status**

```text
VERIFIED COMPLETE (Historical M3-R04; verified in TestM3 Test 10)
```

---

## 4.14 Enemy Spawn Direction Preference

Requested after Milestone 3:

```text
Enemies should come primarily from the top
within a total ~140° arc
```

Interpretation established:

```text
Center: visually above player (-PI/2)
Width: approximately 140°
Equivalent to approximately ±70° around straight up
```

Implemented via `SpawnArcHelper.gd` and applied in `World.gd`. This refinement should later be reused by the full EnemySpawnManager in Milestone 4.

**Current Status**

```text
VERIFIED COMPLETE (Historical M3-R02; verified in TestM3 Test 8)
```

---

## 4.15 Enemy Spawning System

Full enemy spawning is not yet implemented as a production system.

Milestone 3 used controlled/test Chasers.

Milestone 4 will introduce:

```text
EnemySpawnManager
Timed spawning
Spawn positions outside/around camera
Spawn direction policy
Future difficulty integration
```

Early design target:

```text
~1 enemy every 1.2 seconds
```

Late practical minimum:

```text
~0.25–0.35 seconds
```

before group spawning becomes preferable.

**Current Status**

```text
PLANNED
```

---

## 4.16 Automatic Targeting

Known implemented file:

```text
TargetingSystem.gd
```

Policy:

```text
Nearest valid enemy within range
```

Target validity includes:

- exists
- alive
- enemy category/group
- within range

When target dies or leaves range:

```text
clear target
↓
acquire next valid target
```

Milestone 3 verified nearest-target selection.

**Current Status**

```text
VERIFIED
```

---

## 4.17 Weapon Controller

The player owns a weapon system intended to support:

- current Basic Laser
- future Rapid Laser
- future Spread Shot
- multiple weapon levels
- independent cooldowns
- upgrades

The architecture should not be hard-coded around one weapon.

Milestone 3 report states:

```text
Player WeaponController integrated
```

Exact filename was not explicitly provided in the conversation.

**Current Status**

```text
IMPLEMENTED / VERIFIED
```

Repository inspection required for exact file name and structure.

---

## 4.18 Basic Laser

Known files:

```text
BasicLaser.gd
BasicLaser.tscn
```

Implemented/configured values:

```text
Damage: 20
Fire Interval: 0.8 seconds
Range: 520 px
Projectile Speed: 700 px/s
Projectile Count: 1
```

Behaviour:

```text
Cooldown ready
↓
Find nearest valid target
↓
If target in range
↓
Fire projectile
↓
Restart cooldown
```

No target:

```text
Do not fire
```

**Current Status**

```text
VERIFIED
```

---

## 4.19 Basic Laser Upgrade Direction

Future intended Basic Laser levels:

```text
Lv1 — Base weapon
Lv2 — Damage increase
Lv3 — Faster fire rate
Lv4 — Additional projectile
Lv5 — Higher damage + faster fire rate
```

Exact numerical level values were not finalized.

**Current Status**

```text
PLANNED
```

---

## 4.20 Rapid Laser

Planned initial values:

```text
Damage: 10
Fire Interval: 0.25 sec
Range: 470 px
Projectile Speed: 800 px/s
Projectile Count: 1
```

Role:

```text
High fire-rate continuous damage
```

**Current Status**

```text
IMPLEMENTED — Milestone 6 (Attack mode, unlockable at player level 5+)
```

---

## 4.21 Spread Shot

Planned initial values:

```text
Damage: 14
Fire Interval: 0.90 sec
Range: 450 px
Projectile Count: 3
Spread Angle: ~25°
```

Role:

```text
Group / swarm control
```

Potential upgrades:

- projectile count
- damage
- spread
- fire rate

**Current Status**

```text
IMPLEMENTED — Milestone 6 (Attack mode, unlockable at player level 5+)
```

---

## 4.22 Weapon Data

Combat architecture uses configurable weapon data rather than scattering balance numbers through weapon scripts.

A data structure/resource referred to as:

```text
WeaponData
```

was reported as part of Milestone 3.

Expected fields:

```text
damage
fire_interval
range
projectile_speed
projectile_count
```

Exact filename/path:

```text
Not explicitly confirmed in conversation — verify repository.
```

**Current Status**

```text
IMPLEMENTED
```

---

## 4.23 Projectile System

Known files:

```text
PlayerProjectile.gd
PlayerProjectile.tscn
```

Implemented behaviour:

```text
Straight-moving projectile
Speed: 700 px/s for Basic Laser
Capsule collider
Max-range cleanup
```

Expected responsibilities:

- receive direction
- move
- collide with enemy
- apply damage
- remove itself on hit/range/lifetime condition

Milestone 3 explicitly reports max-range cleanup.

**Current Status**

```text
VERIFIED
```

---

## 4.24 Enemy Damage

Known Chaser damage sequence:

```text
40 HP
↓ Basic Laser hit
20 HP
↓ Basic Laser hit
0 HP
↓
Death
```

Milestone 3 explicitly verified:

```text
40 → 20 → 0
```

**Current Status**

```text
VERIFIED
```

---

## 4.25 Enemy Death

Milestone 3 implementation reportedly includes:

```text
single guarded enemy_died emission
deferred cleanup
```

Expected future consumers of the enemy death event:

- score
- XP
- statistics
- drops

These consumers are not yet implemented.

**Current Status**

```text
VERIFIED
```

---

## 4.26 Enemy Contact Damage

Current Chaser:

```text
Contact Damage: 10
```

Uses the existing player damage/invulnerability system.

The enemy should not create separate player-health logic.

**Current Status**

```text
VERIFIED as part of Milestone 3
```

---

## 4.27 Swarm Enemy

Planned baseline:

```text
HP: 15
Speed: 150
Damage: 5
Score: 10
Behaviour: fast weak group attacker (3 at start, +1 per 5 levels, cap 10, overlap guard)
```

Planned unlock:

```text
Difficulty 2 (fixed M6 spawn weight: 25%)
```

**Current Status**

```text
IMPLEMENTED — Milestone 6 (SwarmData.tres, Swarm.gd, Swarm.tscn)
```

---

## 4.28 Shooter Enemy

Planned baseline:

```text
HP: 30
Speed: 85
Damage: 8
Score: 30
Behaviour: maintain range and attack with projectiles (standoff 240-380 px, LOS-gated)
```

Planned unlock:

```text
Difficulty 3 (fixed M6 spawn weight: 15%)
```

**Current Status**

```text
IMPLEMENTED — Milestone 6 (ShooterData.tres, Shooter.gd, Shooter.tscn, EnemyProjectile)
```

---

## 4.29 Tank Enemy

Planned baseline:

```text
HP: 160
Speed: 55
Damage: 20
Score: 50
Behaviour: slow, durable, high-contact/high-threat enemy
```

Planned unlock:

```text
Difficulty 4 (fixed M6 spawn weight: 5%)
```

**Current Status**

```text
IMPLEMENTED — Milestone 6 (TankData.tres, Tank.gd, Tank.tscn)
```

---

## 4.30 XP System

Enemies will eventually drop XP energy orbs.

Expected loop:

```text
Enemy dies
↓
XP orb drops
↓
Player collects orb
↓
XP increases
↓
Level threshold reached
↓
Level up
```

Suggested XP requirement:

```text
Required XP =
20 + 10 × (PlayerLevel - 1)^1.25
```

This was a design recommendation and should remain configurable.

**Current Status**

```text
IMPLEMENTED — Milestone 5 COMPLETE (user sign-off 2026-11-14)
```

---

## 4.31 Level-Up Choice System

On level up:

```text
Gameplay pauses
↓
Three valid random upgrade choices appear
↓
Player chooses one
↓
Upgrade applies
↓
Gameplay resumes
```

Example choices:

```text
Basic Laser Lv3
Rapid Laser unlock
Movement speed increase
Max health increase
```

If a weapon is already owned:

```text
offer next weapon level
```

instead of duplicate unlock.

**Current Status**

```text
IMPLEMENTED — Milestone 5 COMPLETE (user sign-off 2026-11-14)
```

---

## 4.32 Weapon Capacity / Attack-Mode System

Rework design (Milestone 6 rework):

```text
Model: Mode-based primary attack system
Starting mode: Basic Laser (only mode at run start)
Unlock timing: Rapid Laser and Spread Shot unlock cards appear at player level 5+
Basic removal: Equipping Rapid Laser or Spread Shot removes Basic Laser permanently
Cycling: <Tab> cycles Rapid → Spread → Rapid between unlocked modes
Combined mode: Unlocks when both Rapid Laser and Spread Shot reach max level;
               once activated, only Combined mode is visible/usable and separate modes are removed
```

Player begins with:

```text
Basic Laser
```

**Current Status**

```text
IMPLEMENTED — Milestone 6 rework (WeaponController.gd attack modes, ProgressionManager.gd level 5+ gating, GameplayHUD.gd mode display)
```

---

## 4.33 Hidden Difficulty

Difficulty is internal and not directly shown to the player.

Planned timing:

```text
Every ~45 seconds
```

Example:

```text
00:00 → Difficulty 1
00:45 → Difficulty 2
01:30 → Difficulty 3
02:15 → Difficulty 4
03:00 → Difficulty 5
...
```

**Current Status**

```text
PLANNED — Milestone 7
```

---

## 4.34 Difficulty Scaling

Initial proposed scaling per level:

```text
Enemy HP: approximately +8%
Enemy Damage: approximately +5%
Enemy Speed: approximately +2.5%
```

Speed should eventually have a practical cap.

Difficulty should come primarily from:

- more enemies
- harder combinations
- swarm pressure
- projectiles
- obstacles
- elites
- bosses

rather than extreme HP inflation.

**Current Status**

```text
PLANNED
```

---

## 4.35 Difficulty Enemy Unlocks

Initial planned enemy availability:

```text
Difficulty 1:
Chaser

Difficulty 2:
Chaser + Swarm

Difficulty 3:
Chaser + Swarm + Shooter

Difficulty 4:
All normal V1 enemies

Difficulty 5:
First Boss
```

After all types unlock, spawn weights change rather than simply adding new enemy classes each level.

**Current Status**

```text
PLANNED
```

---

## 4.36 Power-Ups

Planned V1 power-ups:

### Shield

```text
Prevent damage for ~6 seconds
```

### Health

```text
Restore 30 HP
Cannot exceed max HP
```

### Double Score

```text
×2 score for 10 seconds
```

### Speed Boost

```text
+35% movement speed for 7 seconds
```

Temporary effects should refresh duration rather than stack indefinitely.

Example:

```text
Speed Boost active
↓
Collect another Speed Boost
↓
Timer resets/refreshes
```

not:

```text
+35% +35% +35%
```

Sources:

```text
World spawn
Enemy drops
```

Proposed enemy-drop baseline:

```text
~2–3%
```

**Current Status**

```text
PLANNED — Milestone 7
```

---

## 4.37 Score System

Score has three main sources:

```text
Survival
Kills
Distance
```

Initial planned values:

```text
Survival: 5 points / sec

Swarm: 10
Chaser: 20
Shooter: 30
Tank: 50
Boss: 500

Distance:
1 point per approximately 5 m
```

Double Score applies a multiplier to score gain.

Normal:

```text
Multiplier = 1
```

Power-up:

```text
Multiplier = 2
```

**Current Status**

```text
IMPLEMENTED, CODE REVIEW / VISUAL ACCEPTANCE PENDING
```

---

## 4.38 Score HUD

During gameplay the planned HUD includes:

- health
- score
- survival time
- XP bar
- weapon icons/levels
- active power-up indicators
- boss health bar when needed
- mobile pause control later

Kills and distance do not need to remain permanently visible.

**Current Status**

```text
PLANNED
```

Existing TestUI is debug-oriented and not final HUD.

---

## 4.39 Boss System

Boss milestones:

```text
Every 5 hidden difficulty levels
```

Examples:

```text
Difficulty 5
Difficulty 10
Difficulty 15
Difficulty 20
...
```

V1 needs one boss type initially.

Planned first boss behaviour:

```text
Pursuit / charge
+
Radial projectile attack
```

During boss encounter:

```text
Normal enemy spawning may drop to ~50%
```

rather than stop entirely.

**Current Status**

```text
COMPLETE - user sign-off 2026-11-18 (Milestone 8)
```

Approved values (2026-11-18): base HP 1,500 at Diff 5 with `1500 x (1 + 0.10 x (milestone_difficulty - 5))`; pursuit 70 px/s; charge 400 px/s for 0.6s after a 0.8s telegraph on a ~4s cycle with direction locked at telegraph start; radial 12 projectiles / 10 damage / 180 px/s every 4s, blocked by meteors; contact damage 30 (scaled per difficulty); 500 score, 250 XP in one orb, all four power-ups dropped in a ring; one boss active at a time with missed milestones queued (2.0s grace, HP from the queued milestone); normal spawn interval doubled during the fight; boss HUD bar visible only during the encounter with difficulty still hidden; `enemyBlack5.png` at 2.2 scale.

---

## 4.40 Pause System

Desktop:

```text
ESC
```

Mobile:

```text
Pause button
```

Planned menu (approved 2026-11-18):

```text
PAUSED

Continue
Restart
Settings
Endgame
Quit
```

Translucent overlay over the frozen arena. ESC is ignored while upgrade cards are open and after death. Settings returns to the pause overlay with the run still paused, and is also reachable from the Main Menu. Gameplay systems stop while paused.

**Current Status**

```text
IMPLEMENTED AND ACCEPTED (Milestone 9 COMPLETE)
```

---

## 4.41 Main Menu

Planned initial menu:

```text
GAME TITLE

PLAY

HIGH SCORE

SETTINGS

QUIT
```

Quit may be hidden on platforms where inappropriate.

**Current Status**

```text
IMPLEMENTED AND ACCEPTED (Milestone 9 COMPLETE)
```

Approved title: `SPACE-SHOOTER!!`. Buttons: PLAY / HIGH SCORE / SETTINGS / QUIT with mouse + keyboard navigation.

Game title itself:

```text
SPACE-SHOOTER!!
```

Approved by the user on 2026-11-18.

---

## 4.42 Game Over Screen

Planned layout:

```text
GAME OVER

SCORE
18,450

NEW HIGH SCORE!

Survival Time
08:42

Enemies Killed
174

Distance Travelled
2,840 m

RESTART

MAIN MENU
```

**Current Status**

```text
IMPLEMENTED AND ACCEPTED (Milestone 9 COMPLETE)
```

Approved flow: 1.0s death beat → translucent frozen arena with `GAME OVER` prompt; Enter or mouse click reveals the stats panel (score, survival time, kills, distance, NEW HIGH SCORE) with Restart / Endgame / Quit.

---

## 4.43 Save System

V1 is offline/local.

No V1 requirement for:

- account
- login
- server
- cloud requirement
- online leaderboard

Persistent values:

```text
high_score
longest_survival
highest_kills
longest_distance
settings
```

Settings planned:

```text
master_volume
music_volume
sfx_volume
fullscreen
touch_preferences
```

**Current Status**

```text
IMPLEMENTED AND ACCEPTED (Milestone 9 COMPLETE)
```

Milestone 9 scope: `user://save.json` single slot with `high_score`, `longest_survival`, `highest_kills`, `longest_distance`, `master_volume`, `sfx_volume`, `fullscreen`; atomic write; corrupt-save fallback; music volume deferred to Milestone 10.

---

## 4.44 Mobile Controls

Future mobile input:

```text
Left-side virtual joystick
Pause control
```

Automatic combat intentionally reduces mobile complexity.

Architecture requirement:

```text
Desktop input ─┐
               ├─→ InputController → Player Movement
Touch input ───┘
```

Mobile must not require a duplicate player movement implementation.

**Current Status**

```text
PLANNED — Milestone 10
```

---

## 4.45 Audio

Known Milestone 1 audio integration:

```text
sfx_shieldDown.ogg
```

used for damage feedback.

```text
sfx_lose.ogg
```

used for death feedback.

These were integrated via:

```text
AudioStreamPlayer2D
```

Full game audio:

```text
Music
Weapon sounds
Enemy death
Boss audio
Additional effects
```

belongs to later polish.

**Current Status**

```text
PARTIALLY IMPLEMENTED
```

---

## 4.46 Visual Effects

Current lightweight feedback includes:

- hit flash
- invulnerability blink
- existing spaceship/meteor visuals

Future planned polish:

- particles
- projectile impacts
- screen shake
- neon effects
- explosion effects

**Current Status**

```text
PARTIAL
```

---

## 4.47 Debug/Test UI

Milestone 1 introduced:

```text
TestUI CanvasLayer
```

with:

- live HP
- status
- controls
- visual testing information

Milestone 2 design allowed debug additions:

- player world position
- current chunk
- active chunk count
- total distance

Milestone 3 design allowed debug information:

- enemies alive
- current target
- weapon
- cooldown
- target distance
- Chaser HP

The exact current debug UI must be inspected.

**Current Status**

```text
IMPLEMENTED in some form
```

It must not be confused with final production HUD.

---

# 5. Player System

## 5.1 Known Player Scene

Known file:

```text
Player.tscn
```

Known implementation script:

```text
Player.gd
```

Conceptual architecture established during development:

```text
Player
├── Visual
├── CollisionShape2D
├── Camera2D
├── HealthComponent
├── InputController / movement logic
└── WeaponController
```

Exact current node hierarchy:

```text
Verify repository.
```

---

## 5.2 Player Physics

The player root was intended to use:

```text
CharacterBody2D
```

or equivalent appropriate Godot physics node.

The actual scene should be inspected to confirm.

---

## 5.3 Player Movement

Baseline:

```text
~280 px/s
```

Movement requirements:

- WASD
- arrows
- normalized diagonals
- collision-aware
- physics-based
- mobile-compatible architecture

Status:

```text
VERIFIED
```

---

## 5.4 Player Visual

Current confirmed asset:

```text
playerShip1_green.png
```

Color:

```text
Green
```

This is an explicit project visual rule.

---

## 5.5 Player Collision

Player collision works with:

- world obstacles
- Chaser contact
- test hazard

Exact numeric layer assignments were not provided in conversation.

```text
Not explicitly defined in conversation — verify in repository.
```

---

## 5.6 Player Health

Known reusable component:

```text
HealthComponent.gd
```

Starting:

```text
100 / 100 HP
```

Milestone 1 verification example:

```text
100 → 85
```

from a 15-damage obstacle hit.

---

## 5.7 Player Damage Feedback

Implemented:

- hit flash
- invulnerability blink
- damage sound
- knockback

---

## 5.8 Player Combat Interaction

Player currently owns:

```text
WeaponController
```

with:

```text
Basic Laser
```

Automatic targeting uses `TargetingSystem.gd`.

Facing behaviour:

```text
Player visual rotates to face current combat target during active combat.
When idle (no target or out of range), returns to forward facing (upward, rotation = 0.0).
```

Target-facing was originally implemented under M3-R03 (`docs/PROCESS_STATUS.md`). On 2026-09-26, follow-up task FACE-01 updated the idle state to face forward/upward, verified in `TestM3.gd` and main scene runtime.

---

## 5.9 Player Death State

Prototype death exists.

Final Game Over transition is not yet implemented.

---

## 5.10 Player Upgrades

Planned but not implemented.

Potential upgrade categories discussed:

- Basic Laser levels
- unlock Rapid Laser
- unlock Spread Shot
- movement increase
- max-health increase

---

# 6. Enemy Architecture

## 6.1 Purpose

Enemy architecture exists to allow multiple enemy behaviours without duplicating common functionality.

Known implementation:

```text
EnemyBase.gd
EnemyData.gd
EnemyBase.tscn
```

---

## 6.2 Intended Responsibility Split

### EnemyBase

Shared runtime enemy behaviour/identity.

Expected shared responsibilities:

- health connection
- collision
- alive/dead state
- common death flow
- signals
- common data access

### EnemyData

Data-driven configuration.

Known/expected values include:

- max health
- speed
- contact damage
- future score value
- future XP value

### Specific Enemy Scene

Example:

```text
Chaser.tscn
```

Adds enemy-specific behaviour.

---

## 6.3 Future Enemies

Planned:

```text
Chaser
Swarm
Shooter
Tank
Boss
```

All should reuse shared architecture instead of reimplementing health/death/collision.

---

## 6.4 Enemy Death Flow

Implemented Milestone 3 behaviour:

```text
HP reaches 0
↓
single guarded enemy_died event
↓
collision/damage ceases
↓
deferred cleanup
```

Future systems listening to enemy death:

```text
Score
XP drops
Statistics
Power-up drops
```

must be added without moving those responsibilities into EnemyBase.

---

# 7. Chaser Enemy

## 7.1 Current Implementation

Known files:

```text
Chaser.gd
Chaser.tscn
```

Reported visual:

```text
enemyRed1
```

Reported base values:

```text
HP: 40
Speed: 105 px/s
Contact Damage: 10
```

---

## 7.2 Behaviour

Core behaviour:

```text
Acquire/find player
↓
Calculate direction toward player
↓
Move toward player
↓
Continue pursuit
```

The Chaser is intended to be slower than the player.

No advanced navigation/pathfinding was required.

---

## 7.3 Combat Interaction

Basic Laser:

```text
20 damage per hit
```

Therefore:

```text
Hit 1: 40 → 20
Hit 2: 20 → 0
```

Milestone 3 explicitly verified this.

---

## 7.4 Contact Interaction

On player contact:

```text
10 damage
```

Player's existing invulnerability controls repeated damage.

---

## 7.5 Current Requested Refinements

Reconciled and verified complete (M3-R01..M3-R07; verified in `TestM3.gd` and `Main.tscn`):

### Spawn Direction

Primarily within:

```text
140° upper arc
```

centered visually above the player.

### Size

Reduce approximately:

```text
30%
```

to:

```text
70% of previous size
```

Resize both visual and collision footprint.

### Player Facing

Player should face whichever Chaser/current enemy Basic Laser is targeting.

---

## 7.6 Verification Requirements

After refinement:

- enemies originate predominantly above player
- variation exists within 140° arc
- player faces exact current target
- target switching rotates player to new target
- no-target / idle state returns player to upward facing (0.0 rad; supersedes previous keep-facing behavior per FACE-01)
- enemy sprite/collider reduced approximately 30%
- projectile collisions remain reliable
- contact damage remains reliable

---

# 8. Weapon and Combat Architecture

## 8.1 Ownership

Player owns weapon functionality.

Conceptually:

```text
Player
└── WeaponController
    └── Basic Laser
```

Future:

```text
WeaponController
├── Basic Laser
├── Rapid Laser
└── Spread Shot
```

---

## 8.2 Targeting

Known implementation:

```text
TargetingSystem.gd
```

Policy:

```text
Nearest valid enemy within weapon range
```

Requirements:

- ignore dead enemies
- ignore invalid/freed references
- respect range
- acquire next valid target after death

---

## 8.3 Basic Laser

Known implementation:

```text
BasicLaser.gd
BasicLaser.tscn
```

Values:

```text
Damage: 20
Fire interval: 0.8 s
Range: 520 px
Projectile speed: 700 px/s
Projectile count: 1
```

---

## 8.4 Projectile Architecture

Known:

```text
PlayerProjectile.gd
PlayerProjectile.tscn
```

Reported:

```text
700 px/s
straight projectile
capsule collider
max range cleanup
```

---

## 8.5 Damage Processing

Desired responsibility boundary:

```text
Weapon
↓
Projectile
↓
Enemy collision
↓
Enemy HealthComponent
↓
Enemy death
```

Weapon code should not directly contain Chaser-specific health logic.

---

## 8.6 Extensibility

Generic architecture must support:

- weapon levels
- multiple weapons
- different projectile counts
- different fire intervals
- spread patterns
- future upgrades
- pooling later if needed

---

# 9. Collision and Physics Architecture

Exact numeric collision layer values were not included in the conversation.

```text
Not explicitly defined in conversation — verify in repository.
```

However, the architecture planned distinct categories for:

```text
Player
World
Enemy
Player Projectile
Enemy Projectile
Hazards
Power-ups
```

## 9.1 Player

Player uses a physics body suitable for controlled top-down movement.

Collision must interact with:

- world obstacles
- Chaser contact
- hazards

---

## 9.2 Enemy

Chaser must:

- interact appropriately with player
- be hittable by player projectile
- not be damaged by inappropriate layers

---

## 9.3 Player Projectile

Must:

- hit enemies
- not hit player
- clean itself up

A design recommendation suggested projectiles could collide with world obstacles, but the final Milestone 3 report did not explicitly confirm that choice.

```text
Verify repository.
```

---

## 9.4 Obstacle Colliders

Use simple shapes where possible:

- CircleShape2D
- RectangleShape2D

Avoid unnecessary complex polygons when many objects may exist.

---

# 10. Scene Architecture

## 10.1 Known Main Runtime Scene

Known main scene from Milestone 3 report:

```text
Main.tscn
```

This is the canonical runtime/integration entry point.

---

## 10.2 Known World Scene

Known:

```text
World.tscn
```

Milestone 3 report states it contains containers equivalent to:

```text
World
└── Entities
    ├── Enemies
    └── Projectiles
```

Exact current hierarchy must be inspected.

---

## 10.3 Known Player Scene

```text
Player.tscn
```

---

## 10.4 Known Enemy Scenes

```text
EnemyBase.tscn
Chaser.tscn
```

---

## 10.5 Known Weapon Scene

```text
BasicLaser.tscn
```

---

## 10.6 Known Projectile Scene

```text
PlayerProjectile.tscn
```

---

## 10.7 Known Test/Prototype Scenes

```text
TestObstacle.tscn
PlaceholderWorld.tscn
```

Testing references:

```text
TestM1
TestM2
TestM3
```

Exact extensions/paths for `TestM2` and `TestM3` were not explicitly confirmed.

`TestM1.tscn` was explicitly referred to earlier.

Verify repository.

---

## 10.8 Planned Full Runtime Concept

Original conceptual structure:

```text
Game
├── World
│   ├── ChunkManager
│   ├── Environment
│   └── Obstacles
├── Entities
│   ├── Player
│   ├── Enemies
│   ├── Projectiles
│   └── PowerUps
├── Managers
│   ├── RunManager
│   ├── ScoreManager
│   ├── DifficultyManager
│   ├── EnemySpawnManager
│   └── PowerUpSpawnManager
├── Camera
└── UI
    ├── HUD
    ├── PauseMenu
    └── GameOver
```

This was architectural planning, not a claim that all nodes currently exist.

---

# 11. Script and Resource Architecture

| File / Resource | Type | Responsibility | Depends On | Current Status | Notes |
|---|---|---|---|---|---|
| `project.godot` | Godot project config | Main project configuration, input, main scene, autoloads | Godot | IMPLEMENTED | Corrected during M1 pre-flight |
| `HealthComponent.gd` | Script/component | Generic health/damage/healing/death | Signals / owning entity | VERIFIED | Created M1 |
| `Player.gd` | Script | Player movement, damage integration, invulnerability, death prototype | HealthComponent, input | VERIFIED | Created M1 |
| `Player.tscn` | Scene | Reusable player | Player.gd, player visual/collider/camera | VERIFIED | Uses green ship asset |
| `TestObstacle.tscn` | Scene | Milestone 1 hazard/testing | Player collision/damage | VERIFIED | Used for obstacle testing |
| `PlaceholderWorld.tscn` | Scene | Early prototype world | Player/TestObstacle | VERIFIED historically | May no longer be primary runtime scene |
| `TestM1.tscn` | Test scene | Automated Milestone 1 tests | Player systems | VERIFIED | Explicitly referenced |
| `EnemyBase.gd` | Script | Shared enemy architecture | HealthComponent, EnemyData | VERIFIED | Created M3 |
| `EnemyData.gd` | Resource/script | Enemy configuration data | None/config | VERIFIED | Created M3 |
| `EnemyBase.tscn` | Scene | Shared enemy scene | EnemyBase.gd | VERIFIED | Created M3 |
| `Chaser.gd` | Script | Chaser movement/behaviour | EnemyBase/player | VERIFIED | Created M3 |
| `Chaser.tscn` | Scene | Chaser enemy | Chaser.gd, enemyRed1 | VERIFIED | M3 |
| `TargetingSystem.gd` | Script | Nearest-valid-target selection | Enemy registry/group | VERIFIED | M3 |
| `BasicLaser.gd` | Script | Basic Laser firing behaviour | Targeting, WeaponData, projectile | VERIFIED | M3 |
| `BasicLaser.tscn` | Scene | Basic Laser | BasicLaser.gd | VERIFIED | M3 |
| `WeaponData` | Resource/data | Weapon configurable values | Combat | IMPLEMENTED | Exact filename/path not confirmed |
| `PlayerProjectile.gd` | Script | Projectile movement/hit/cleanup | Enemy collision | VERIFIED | M3 |
| `PlayerProjectile.tscn` | Scene | Player projectile | PlayerProjectile.gd | VERIFIED | Capsule collider |
| `World.tscn` | Scene | Current world/entities integration | Player/world/combat | VERIFIED | Contains enemies/projectiles containers per M3 report |
| `Main.tscn` | Scene | Canonical game runtime entry point | World and project systems | VERIFIED | Used through Run Main Game |
| `TestM2` | Test utility | Infinite-world regression suite | World systems | VERIFIED at suite level | Exact filename/path not specified |
| `TestM3` | Test utility | Combat tests | Targeting/combat | VERIFIED | Exact filename/path not specified |
| `run_game.bat` | Windows script | Launch actual main game from project | Godot executable/project | VERIFIED | Explicitly used in M3 runtime verification |
| `GAME_DESIGN.md` | Documentation | Game design source | Project decisions | IMPLEMENTED | Kept synchronized |
| `ARCHITECTURE.md` | Documentation | Technical architecture | Repository | IMPLEMENTED | Updated each milestone |
| `DEVELOPMENT_PLAN.md` | Documentation | Milestone plan | Design | IMPLEMENTED | Created foundation |
| `PROJECT_STATUS.md` | Documentation | Project-level status | Milestones | IMPLEMENTED | Updated each milestone |
| `PROCESS_STATUS.md` | Documentation | Task/process tracking | Milestone work | IMPLEMENTED | Mandatory live tracker |
| `TESTING.md` | Documentation | Runtime/test procedures | Project | IMPLEMENTED | Updated each milestone |
| `CHANGELOG.md` | Documentation | Version/milestone history | Milestones | IMPLEMENTED | Updated each milestone |

---

# 12. Project Directory Expectations

## 12.1 Confirmed Files/Folders

Confirmed through conversation:

```text
project.godot
docs/
    GAME_DESIGN.md
    ARCHITECTURE.md
    DEVELOPMENT_PLAN.md
    PROJECT_STATUS.md
    PROCESS_STATUS.md
    TESTING.md
    CHANGELOG.md

Player.gd
Player.tscn
HealthComponent.gd
TestObstacle.tscn
PlaceholderWorld.tscn
EnemyBase.gd
EnemyData.gd
EnemyBase.tscn
Chaser.gd
Chaser.tscn
TargetingSystem.gd
BasicLaser.gd
BasicLaser.tscn
PlayerProjectile.gd
PlayerProjectile.tscn
World.tscn
Main.tscn
run_game.bat
```

Exact directories for many files:

```text
Verify repository.
```

---

## 12.2 Expected Architecture Organization

The original planned logical structure was:

```text
res://
├── scenes/
│   ├── main/
│   ├── player/
│   ├── enemies/
│   ├── weapons/
│   ├── projectiles/
│   ├── world/
│   │   └── obstacles/
│   ├── powerups/
│   ├── bosses/
│   └── ui/
├── scripts/
│   ├── managers/
│   ├── components/
│   ├── player/
│   ├── enemies/
│   ├── weapons/
│   ├── world/
│   ├── progression/
│   └── ui/
├── resources/
│   ├── enemies/
│   ├── weapons/
│   ├── difficulty/
│   └── powerups/
├── assets/
│   ├── sprites/
│   ├── effects/
│   ├── audio/
│   └── fonts/
├── docs/
└── data/
```

This was a recommended architecture.

It must not be treated as proof that every directory currently exists.

---

## 12.3 Asset Source Folder

The project uses assets from:

```text
SpaceShooterRedux
```

Current known selections include:

```text
playerShip1_green.png
meteorBrown_big1.png
enemyRed1
darkPurple background asset (exact filename not provided)
sfx_shieldDown.ogg
sfx_lose.ogg
```

Do not replace these with random unrelated assets without explicit design approval.

---

# 13. Milestone Roadmap

# Milestone 0 — Project Foundation

## Objective

Establish valid Godot project infrastructure.

Planned contents:

- project structure
- input actions
- minimal startup scene
- documentation
- initial architecture
- limited justified autoloads
- data-driven patterns
- testing setup

## Status

```text
VERIFIED COMPLETE
```

User explicitly reported:

```text
MILESTONE 0: COMPLETE
```

Later M1 pre-flight found broken files from M0 and corrected them.

This historical issue must be preserved:

```text
M1-00 — Pre-flight: Fix M0 broken files
```

Therefore Milestone 0 ultimately reached a working state after correction.

---

# Milestone 1 — Player Prototype

## Objective

Implement:

- player
- movement
- camera
- health
- collision
- damage
- knockback
- invulnerability
- prototype death

Later expanded with proper `SpaceShooterRedux` assets/audio/readability.

## Final Reported Tasks

| ID | Process / Task | Owner | Status | Dependencies | Verification | Blocker | Notes |
|---|---|---|---|---|---|---|---|
| M1-00 | Pre-flight: Fix M0 broken files | Main | COMPLETE | M0 | PASSED | None | `project.godot`, scenes fixed |
| M1-01 | Inspect current project | Main | COMPLETE | M0 | PASSED | None | Defects found and fixed |
| M1-02 | Architecture review (player) | `@arch` | COMPLETE | M1-01 | PASSED | None | Node hierarchy, collision layers, signals approved |
| M1-03 | Create `HealthComponent.gd` | `@player` | COMPLETE | M1-02 | PASSED | None | Implementation and manual verification complete |
| M1-04 | Create `Player.gd` | `@player` | COMPLETE | M1-03 | PASSED | None | Movement, damage, invulnerability, death verified |
| M1-05 | Create `Player.tscn` | `@player` | COMPLETE | M1-04 | PASSED | None | Scene runtime verified |
| M1-06 | Create `TestObstacle.tscn` | `@player` | COMPLETE | M1-02 | PASSED | None | Test obstacle verified |
| M1-07 | Update `PlaceholderWorld.tscn` | Main | COMPLETE | M1-05, M1-06 | PASSED | None | Runtime verified |
| M1-08 | Fix/finalize `project.godot` | Main | COMPLETE | M1-00 | PASSED | None | Input map, startup scene, autoloads correct |
| M1-09 | Runtime verification | Main | COMPLETE | M1-07, M1-08 | PASSED | None | Automated + user manual verification |
| M1-10 | QA review | `@qa` | COMPLETE | M1-09 | PASSED | None | Signed off |
| M1-11 | Update documentation | Main | COMPLETE | M1-10 | PASSED | None | Docs synchronized |
| M1-12 | Inspect SpaceShooterRedux assets | Main/`@arch` | COMPLETE | M1-11 | PASSED | None | Selected player, meteor, bg, audio |
| M1-13 | Replace player placeholder with green ship | `@player` | COMPLETE | M1-12 | PASSED | None | `playerShip1_green.png` |
| M1-14 | Replace obstacle placeholder | `@player` | COMPLETE | M1-12 | PASSED | None | `meteorBrown_big1.png` |
| M1-15 | Add minimal audio feedback | Main/`@player` | COMPLETE | M1-12 | PASSED | None | `sfx_shieldDown.ogg`, `sfx_lose.ogg` |
| M1-16 | Improve visual feedback/readability | `@player` | COMPLETE | M1-13, M1-14 | PASSED | None | TestUI, HP, hit flash, invuln blink |
| M1-17 | Runtime verification after assets | Main | COMPLETE | M1-13..M1-16 | PASSED | None | Test harness 100%, D3D12 and Compatibility verified |
| M1-18 | QA review for clarity/assets | `@qa` | COMPLETE | M1-17 | PASSED | None | 0 defects reported |
| M1-19 | Final documentation sync | Main | COMPLETE | M1-18 | PASSED | None | All major docs updated |

## Status

```text
VERIFIED COMPLETE
```

---

# Milestone 2 — Infinite World

## Objective

Implement:

- chunk-based infinite world
- chunk loading
- chunk unloading
- procedural environment
- obstacle placement
- cumulative distance tracking
- bounded active chunk count
- negative coordinate handling

## Planned Task IDs

The development prompt established:

| ID | Planned Task |
|---|---|
| M2-01 | Inspect current world architecture |
| M2-02 | Infinite-world architecture review |
| M2-03 | Implement ChunkManager |
| M2-04 | Implement reusable Chunk scene |
| M2-05 | Implement deterministic chunk coordinates |
| M2-06 | Implement chunk loading |
| M2-07 | Implement chunk unloading |
| M2-08 | Implement environment generation |
| M2-09 | Implement obstacle placement |
| M2-10 | Implement distance tracking |
| M2-11 | Long-distance runtime test |
| M2-12 | Performance/memory test |
| M2-13 | QA architecture/runtime review |
| M2-14 | Documentation sync |

The exact final per-task table was not pasted into the conversation.

## Status

The user explicitly stated:

```text
milestone 2 is completed and passed
```

Therefore:

```text
MILESTONE STATUS: VERIFIED COMPLETE
INDIVIDUAL TASK FINAL STATES: NOT PRESENT IN AVAILABLE CONVERSATION
```

Repository and `PROCESS_STATUS.md` should be used to recover exact M2 task details.

---

# Run/Debug Infrastructure Setup

This was completed between Milestones 2 and 3.

## Objective

Allow game testing directly from Antigravity without manually opening Godot.

Desired launch configurations included:

```text
Run Main Game
Debug Main Game
Debug Main Game + Collisions
```

Canonical launch target:

```text
Main scene
```

Milestone 3 later confirmed usage of:

```text
run_game.bat
Antigravity Run Main Game
Main.tscn
```

## Status

User reported:

```text
setup is completed
```

Therefore:

```text
IMPLEMENTED
```

Exact Antigravity configuration files and workspace rule paths should be verified in repository.

---

# Milestone 3 — Chaser + Basic Laser

## Objective

Create first true combat loop.

## Final Reported Tasks

| ID | Process / Task | Owner | Status | Dependencies | Verification | Blocker | Notes |
|---|---|---|---|---|---|---|---|
| M3-01 | Inspect combat dependencies | Main | COMPLETE | M2, INF | PASSED | None | M1/M2 baseline verified |
| M3-02 | Combat architecture review | `@arch` | COMPLETE | M3-01 | PASSED | None | EnemyBase, targeting, weapons, collisions approved |
| M3-03 | Create EnemyBase architecture | `@enemy` | COMPLETE | M3-02 | PASSED | None | `EnemyBase.gd`, `EnemyData.gd`, `EnemyBase.tscn` |
| M3-04 | Create Chaser enemy | `@enemy` | COMPLETE | M3-03 | PASSED | None | `Chaser.gd`, `Chaser.tscn`, enemyRed1, 105 speed, 10 contact damage |
| M3-05 | Create targeting system | `@combat` | COMPLETE | M3-02 | PASSED | None | `TargetingSystem.gd`, nearest valid target |
| M3-06 | Create Basic Laser | `@combat` | COMPLETE | M3-05 | PASSED | None | `BasicLaser.gd`, `BasicLaser.tscn`, configurable WeaponData |
| M3-07 | Create projectile system | `@combat` | COMPLETE | M3-06 | PASSED | None | `PlayerProjectile.*`, 700 px/s, capsule, max range cleanup |
| M3-08 | Damage / enemy death | `@enemy/@combat` | COMPLETE | M3-03, M3-07 | PASSED | None | 40→20→0, single `enemy_died`, deferred cleanup |
| M3-09 | Integrate combat into main scene | Main | COMPLETE | M3-04..M3-08 | PASSED | None | `World.tscn`, enemy/projectile containers, 3 test Chasers, Player WeaponController |
| M3-10 | Runtime combat verification | Main | COMPLETE | M3-09 | PASSED | None | Real `Main.tscn`, `run_game.bat`, Antigravity |
| M3-11 | Regression testing | Main/`@qa` | COMPLETE | M3-10 | PASSED | None | TestM1 and TestM2 at 100% |
| M3-12 | QA review | `@qa` | COMPLETE | M3-11 | PASSED | None | 0 Critical/High defects |
| M3-13 | Documentation sync | Main | COMPLETE | M3-12 | PASSED | None | Docs synchronized |

## Status

```text
VERIFIED COMPLETE
```

---

# Milestone 3 Refinement — Requested After Completion

## Requested Changes

### M3-R01

Review spawn/facing/scale changes.

### M3-R02

Implement:

```text
140° preferred upper spawn arc
```

### M3-R03

Implement:

```text
Player faces active weapon target
```

### M3-R04

Reduce Chaser visual/collision size:

```text
~30%
```

### M3-R05

Runtime verification.

### M3-R06

QA/regression review.

### M3-R07

Documentation sync.

These IDs were introduced in the refinement plan.

## Status

Reconciled complete based on repository code inspection (`SpawnArcHelper.gd`, `Chaser.tscn`, `TestM3.gd`) and `docs/PROCESS_STATUS.md`.

| ID | Status | Notes |
|---|---|---|
| M3-R01 | VERIFIED COMPLETE | Spawn arc, facing, and scale design reviewed |
| M3-R02 | VERIFIED COMPLETE | 140° upper spawn arc implemented in SpawnArcHelper.gd |
| M3-R03 | VERIFIED COMPLETE | Target facing implemented; superseding follow-up FACE-01 applied |
| M3-R04 | VERIFIED COMPLETE | Chaser scale reduced to 0.7, colliders to 22.4 / 23.8 px |
| M3-R05 | VERIFIED COMPLETE | Runtime verification passed in TestM3 and Main.tscn |
| M3-R06 | VERIFIED COMPLETE | QA regression suite (TestM1, TestM2, TestM3) passed 100% |
| M3-R07 | VERIFIED COMPLETE | Documentation synchronized |
| FACE-01 | VERIFIED COMPLETE | Return player ship to upward facing (0.0 rad) when idle / out of range. Codex review and independent TestM3 passed; user confirmed main-scene visual behavior on 2026-09-26. Antigravity reported M1/M2 regression passes. |

---

# Milestone 4 — Enemy Spawning + Score

## Objective

Replace controlled test enemies with a real gameplay spawning system and introduce scoring.

Planned systems:

```text
EnemySpawnManager
Timed spawning
Spawn placement around/outside camera
Spawn arc behaviour
Kill score
Survival score
Distance score integration
Gameplay score HUD
```

The requested upper 140° spawn preference should be considered when implementing the production EnemySpawnManager unless later design changes override it.

## Status

```text
IMPLEMENTED, CODE REVIEW / VISUAL ACCEPTANCE PENDING
```

---

# Milestone 5 — XP + Upgrade System

Implemented:

- XP drops
- XP collection
- XP thresholds
- player level
- level-up pause
- three-option upgrade UI
- Basic Laser upgrades
- basic stat upgrades
- line-of-sight targeting rule (M5-LOS-01)

Status:

```text
IMPLEMENTED / COMPLETE (user sign-off 2026-11-14)
```

---

# Milestone 6 — Full V1 Combat

Planned:

Weapons:

```text
Rapid Laser
Spread Shot
```

Enemies:

```text
Swarm
Shooter
Tank
```

Status:

```text
COMPLETE (M6-01 through M6-08 verified per prompt.md; user sign-off 2026-11-18)
```

---

# Milestone 7 — Difficulty + Power-Ups

Planned:

- hidden DifficultyManager
- 45-second progression
- enemy scaling
- spawn scaling
- enemy-weight changes
- Shield
- Health pickup
- Double Score
- Speed Boost

Status:

```text
NOT STARTED
```

---

# Milestone 8 — Boss

Planned:

- first boss
- pursuit/charge behaviour
- radial projectile attack
- boss HP
- boss HUD
- boss score
- boss interval

Status:

```text
COMPLETE — user visual playtest passed 2026-11-18
```

---

# Milestone 9 — Complete Run Lifecycle

Planned:

- Main Menu
- Play
- Pause
- Player death → game over
- statistics
- restart
- main menu return
- high-score persistence
- settings

Status:

```text
IMPLEMENTATION COMPLETE - R1 to R6 VERIFIED 2026-11-19 (Milestone 9 CLOSED)
```

Approved scope details are in §4.40–4.43 and `prompt.md`.

---

# Milestone 10 — Mobile + Polish

Planned:

- touch joystick
- mobile pause
- responsive UI
- screen scaling
- particles
- hit effects
- screen shake
- neon polish
- music
- SFX expansion
- object pooling where justified
- balance tuning
- optimization

Status:

```text
NOT STARTED
```

---

# 14. Current Development Progress

## Fully Completed

### Foundation

```text
Milestone 0
```

### Player

```text
Milestone 1
```

Including:

- movement
- health
- damage
- collision
- camera
- knockback
- invulnerability
- prototype death
- proper SpaceShooterRedux assets
- damage/death audio
- TestUI/readability

### Infinite World

```text
Milestone 2
```

User explicitly reports completed/passed.

### Run/Debug Workflow

Reported completed.

Main game can be run from Antigravity.

Known:

```text
run_game.bat
Run Main Game
Main.tscn
```

### First Combat Loop

```text
Milestone 3
```

Includes:

- EnemyBase
- EnemyData
- Chaser
- targeting
- Basic Laser
- projectile
- enemy damage
- enemy death
- real main-scene integration
- regression tests

### Combat Refinements & FACE-01 Follow-up

```text
Milestone 3 Refinements (M3-R01..M3-R07) + FACE-01
```

Includes:
- 140° upper spawn arc (`SpawnArcHelper.gd`, `World.gd`)
- Chaser 30% scale/collider reduction (`Chaser.tscn`)
- Target-facing during active combat (`Player.gd`, `WeaponController.gd`)
- FACE-01: Return to forward facing (upward, rotation = 0.0) when idle or out of range (`Player.gd`)
- Historical verification recorded in `docs/PROCESS_STATUS.md`; fresh verification confirmed via `TestM3.tscn` (100% pass) and `Main.tscn` runtime execution.

---

## Implemented but Needs Verification

- None. Milestone 5 is COMPLETE with user sign-off (2026-11-14).

---

## In Progress / Requested but Unconfirmed

- Milestone 6 COMPLETE (M6-01 through M6-08; user sign-off 2026-11-18).

---

## Not Started

```text
Milestone 7
Milestone 8
Milestone 9
Milestone 10
```

---

## Blocked

No current Critical/High blocker explicitly reported.

---

## Status Unknown

None. Repository reconciliation is complete:
- M3 refinements (M3-R01..M3-R07) and M2 implementation details are reconciled from repository artifacts and `docs/PROCESS_STATUS.md`.
- Run/Debug configuration confirmed via `run_game.bat`, `debug_game.bat`, `project.godot`.
- Collision layer matrix verified (Layer 1 World, Layer 2 Player, Layer 3 Enemies, Layer 4 Projectiles).

---

# 15. Development Dependency Map

```text
Project Foundation
        ↓
Player Prototype
        ↓
Infinite World
        ↓
Combat Foundation
        ↓
EnemyBase + Chaser
        ↓
Targeting + Basic Laser + Projectile
        ↓
M3 Refinement
(spawn preference / facing / enemy size)
        ↓
EnemySpawnManager
        ↓
Score
        ↓
XP / Player Levels
        ↓
Upgrade Choices
        ↓
Additional Weapons
        ↓
Additional Enemy Types
        ↓
Difficulty Scaling
        ↓
Power-Ups
        ↓
Boss System
        ↓
Complete Run Lifecycle
        ↓
Mobile Controls
        ↓
Polish / Optimization
```

## Important Dependencies

### Enemy Spawning depends on:

- working enemy scene
- working player position
- world coordinate system
- camera/world integration

### Score depends on:

- enemy death events
- cumulative distance
- survival timer

### XP depends on:

- enemy death
- drop/collection mechanics

### Upgrades depend on:

- XP/level system
- configurable WeaponData/player stats

### Difficulty depends on:

- spawn manager
- enemy data
- run timer

### Boss depends on:

- enemy architecture
- projectile architecture
- spawning/difficulty infrastructure

### Final game flow depends on:

- death
- statistics
- save system
- menus
- score

---

# 16. Development Priority Order

## Immediate

1. Repository reconciliation — COMPLETE.
2. Determine M3 refinement state — COMPLETE (M3-R01..M3-R07 reconciled from repo & docs).
3. FACE-01 follow-up — IMPLEMENTED & VERIFIED (Player returns upward when idle).
4. FACE-01 Codex review and user visual sign-off — COMPLETE.

---

## Next

### Milestone 4

Implement:

- production EnemySpawnManager
- directional spawn logic
- survival score
- kill score
- distance score
- score HUD

---

## Later

### Milestone 5

XP + upgrades.

### Milestone 6

Full normal enemy/weapon roster.

### Milestone 7

Difficulty + power-ups.

### Milestone 8

Boss.

### Milestone 9

Menus/save/run lifecycle.

---

## Polish

### Milestone 10

- mobile
- audio expansion
- VFX
- optimization
- pooling
- balancing

---

# 17. Architecture Principles

## 17.1 Modular Responsibilities

Scripts should remain focused.

Avoid:

```text
One giant script controlling the entire game
```

Examples of separated responsibilities:

```text
HealthComponent → health only
TargetingSystem → target selection
Weapon → firing behaviour
Projectile → projectile movement/hit
EnemyBase → common enemy lifecycle
ChunkManager → chunk lifecycle
ScoreManager → scoring
DifficultyManager → difficulty
```

---

## 17.2 Data-Driven Design

Balance values should not be scattered as magic numbers.

Use Resources/configuration objects.

Examples:

```text
EnemyData
WeaponData
DifficultyConfig
```

---

## 17.3 Composition Over Deep Inheritance

Reusable behaviours such as health should be components where practical.

Avoid complicated inheritance trees.

---

## 17.4 Signals / Events

Use signals for cross-system communication.

Examples:

```text
health_changed
died
enemy_died
```

This enables future:

- HUD
- score
- XP
- statistics

without tightly coupling systems.

---

## 17.5 Limited Autoloads

Only genuinely global systems should become Autoloads.

Originally suggested global candidates:

```text
GameManager
SaveManager
AudioManager
SettingsManager (possibly)
```

Run-specific systems should not automatically become singletons:

```text
ScoreManager
DifficultyManager
EnemySpawnManager
```

---

## 17.6 Preserve Existing Working Architecture

Future agents must inspect before rewriting.

A working system is not to be replaced merely because the agent prefers a different pattern.

---

## 17.7 Main Scene Is Canonical Integration Target

The actual game main scene must be used for final runtime verification.

Known current main scene:

```text
Main.tscn
```

Dedicated test scenes can supplement testing but cannot replace main-scene integration testing.

---

# 18. AI Agent Development Workflow

## 18.1 Main Agent

Responsibilities:

- inspect repository
- understand milestone
- update process tracker
- delegate specialist work
- review changes
- integrate
- run project
- coordinate QA
- fix integration defects
- synchronize documentation
- determine milestone completion

The Main Agent is responsible for milestone acceptance.

---

## 18.2 `@arch`

Architecture specialist.

Responsibilities:

- scene structure
- dependency review
- manager/component responsibilities
- Resource design
- signal/event design
- Autoload usage
- future extensibility

Must identify coupling or architecture risks.

---

## 18.3 `@player`

Used in Milestone 1.

Responsibilities:

- Player scene
- movement
- health integration
- damage
- knockback
- invulnerability
- player visuals

---

## 18.4 `@world`

Planned/used for Milestone 2 workflow.

Responsibilities:

- chunks
- world generation
- obstacle generation
- loading/unloading
- distance tracking

---

## 18.5 `@enemy`

Used in Milestone 3.

Responsibilities:

- EnemyBase
- EnemyData
- Chaser
- enemy movement
- health/death integration
- future enemy variants

---

## 18.6 `@combat`

Used in Milestone 3.

Responsibilities:

- targeting
- Basic Laser
- projectiles
- WeaponData
- future weapons

---

## 18.7 `@progression`

Planned.

Responsibilities:

- XP
- level
- upgrade choices
- score
- difficulty
- run statistics
- power-ups

---

## 18.8 `@ui`

Planned.

Responsibilities:

- HUD
- menus
- level-up screen
- pause
- game over
- settings

UI should not own gameplay logic.

---

## 18.9 `@save`

Planned.

Responsibilities:

- high score
- run records
- settings persistence
- save validation

---

## 18.10 `@mobile`

Planned for later.

Responsibilities:

- touch joystick
- responsive UI
- mobile-specific presentation

Must feed existing InputController rather than duplicate movement.

---

## 18.11 `@qa`

Used throughout.

Purpose:

```text
Find defects, not merely approve work.
```

QA should inspect:

- runtime errors
- scene failures
- signals
- collisions
- regressions
- stale references
- architecture violations
- process-status inaccuracies
- performance risks

---

# 19. Implementation Rules for Future CLI Agents

1. Read this master context first.
2. Inspect the actual repository before editing.
3. Read the current `/docs` files.
4. Inspect `project.godot`.
5. Confirm current main scene.
6. Find existing implementations before creating new files.
7. Preserve functioning systems.
8. Never duplicate an existing manager/component without justification.
9. Check dependencies before architectural changes.
10. Prefer small testable changes.
11. Use current project conventions.
12. Use `SpaceShooterRedux` assets rather than random unrelated assets.
13. Player remains green unless intentionally redesigned.
14. Keep enemy visuals clearly distinct from player.
15. Use data-driven configuration.
16. Avoid scattered magic numbers.
17. Prefer signals/events for cross-system communication.
18. Do not turn every manager into an Autoload.
19. Use actual main scene for milestone integration verification.
20. Use dedicated test scenes only as supplemental verification.
21. Run available tests after changes.
22. Use Antigravity Run/Debug configuration when available.
23. Report changed files.
24. Report unresolved issues.
25. Update `PROCESS_STATUS.md` while working.
26. Never mark implementation COMPLETE solely because code was written.
27. Verification must pass before `COMPLETE`.
28. Critical/High defects must be fixed before milestone completion.
29. Update architecture/documentation after meaningful changes.
30. Preserve historical milestone IDs.

---

# 20. Testing and Verification Strategy

## 20.1 Startup Validation

Verify:

- `project.godot` loads
- main scene exists
- main scene runs
- no missing resources
- no parser errors
- no invalid autoload
- no broken paths

---

## 20.2 Player Tests

Verify:

- WASD
- arrows
- diagonal normalization
- collision
- camera
- damage
- invulnerability
- knockback
- prototype death

---

## 20.3 World Tests

Verify:

- initial chunks
- four-direction travel
- negative coordinates
- chunk boundary crossing
- long straight travel
- bounded active chunk count
- unload behaviour
- return journey
- obstacle collision
- distance accumulation

---

## 20.4 Combat Tests

Verify:

- Chaser pursuit
- nearest-target selection
- range check
- automatic fire
- projectile movement
- projectile collision
- damage
- death
- target switching
- multiple enemies
- player contact damage
- chunk-boundary combat

---

## 20.5 M3 Refinement Tests

If refinement is implemented:

### Spawn Arc

Verify enemies originate mainly within:

```text
140° upper arc
```

### Player Facing

Verify ship faces exact current target.

### Target Switching

Verify orientation follows target change after enemy death.

### No Target / Idle Facing

Ship returns to forward facing (screen/world UP, rotation = 0.0); does not continuously spin. (Updated per FACE-01).

### Chaser Size

Verify sprite/collider approximately 30% smaller.

---

## 20.6 Regression Testing

Every milestone should recheck relevant earlier systems.

Example:

```text
M3 must not break M1/M2
M4 must not break M1/M2/M3
```

---

# 21. Definition of Done

A task may be marked:

```text
COMPLETE
```

only when:

1. Implementation exists.
2. Dependencies are satisfied.
3. Project launches without new blocking errors.
4. Feature behaves as specified.
5. Required runtime tests pass.
6. Relevant edge cases are checked.
7. Existing functionality is not broken.
8. QA has reviewed when required.
9. No unresolved Critical/High milestone defects remain.
10. Documentation/status tracking is updated.

Invalid state:

```text
Status = COMPLETE
Verification = PENDING
```

Use instead:

```text
Status = IMPLEMENTED
Verification = PENDING
```

until testing succeeds.

---

# 22. Known Problems / Technical Debt

## 22.1 Milestone 3 Refinement State (Resolved)

**Affected Systems**

- Chaser spawn (`SpawnArcHelper.gd`)
- player facing (`Player.gd`, `_update_facing`)
- Chaser size (`Chaser.tscn` 0.7 scale)

**Status**

```text
RESOLVED / VERIFIED COMPLETE
```

**Resolution**

Reconciled from repository code and `docs/PROCESS_STATUS.md` (tasks M3-R01..M3-R07 passed on 2026-09-24). Verified via automated `TestM3.tscn` (100% pass) and `Main.tscn` runtime. Follow-up FACE-01 implemented to return player upward when idle.

---

## 22.2 Chaser Obstacle Navigation

Advanced pathfinding was intentionally excluded from Milestone 3.

Potential behaviour:

```text
Chaser may collide with procedural obstacles.
```

Whether this is currently an actual problem is unknown.

Do not add navigation unless gameplay testing shows the need.

---

## 22.3 M2 Implementation Details (Resolved)

Reconciled from repository (`scripts/world/WorldConfig.gd`, `scripts/world/ChunkManager.gd`, `Scenes/world/Chunk.tscn`) and `docs/PROCESS_STATUS.md` (tasks M2-01..M2-14 passed). Load radius is 2 chunks, unload hysteresis radius is 3 chunks, deterministic hashing uses chunk coordinates. Verified via `TestM2.tscn` (100% pass).
- distance conversion

---

## 22.4 Run/Debug Config File Paths Unknown

Run/Debug setup was reported complete.

Known working path:

```text
run_game.bat
Antigravity Run Main Game
```

Exact IDE config/rule files are not included in conversation.

Verify repository.

---

## 22.5 Full Game Systems Not Yet Implemented

Still outstanding:

- production enemy spawner
- score
- XP
- level-ups
- full weapon roster
- full enemy roster
- difficulty
- power-ups
- boss
- menus
- high score/run lifecycle
- mobile
- polish

These are planned, not defects.

---

# 23. Open Decisions

## 23.1 Game Title

```text
Not specified in available conversation history.
```

---

## 23.2 Exact XP Balance

Formula proposed, but long-term tuning remains open.

---

## 23.3 Exact Weapon Level Values

Level direction defined.

Exact per-level numbers remain open.

---

## 23.4 Exact Boss Visual / Stats

Behaviour direction defined.

Values finalized for Milestone 8 (approved 2026-11-18): base HP 1,500 at Diff 5 with `1500 x (1 + 0.10 x (milestone_difficulty - 5))`; pursuit 70 px/s; charge 400 px/s for 0.6s after a 0.8s telegraph on a ~4s cycle; radial 12 projectiles / 10 damage / 180 px/s every 4s; contact damage 30; 500 score; 250 XP; sprite `enemyBlack5.png` at 2.2 scale.

---

## 23.5 Final UI Style/Layout

General neon sci-fi direction and information requirements are defined.

Final layout is not finalized.

---

## 23.6 Exact Pixel-to-Meter Conversion

A configurable conversion was required.

Actual M2 value is not present in conversation.

Verify repository.

---

## 23.7 Exact Difficulty Caps

Speed should eventually be capped, but exact cap is not defined.

---

## 23.8 Chaser Spawn Arc Long-Term Behaviour

Current request:

```text
primarily top / 140°
```

It has not yet been decided whether very high difficulty should expand spawning to more directions.

The earlier discussion suggested this could be considered later.

Treat current upper-sector preference as the active design unless changed.

---

# 24. Future Features

## 24.1 EnemySpawnManager

**Confirmed planned**

Depends on:

- Chaser
- world
- camera/player position

Milestone:

```text
4
```

---

## 24.2 ScoreManager

**Confirmed planned**

Inputs:

- survival time
- enemy death
- distance

Milestone:

```text
4
```

---

## 24.3 XP / Levels

**Confirmed planned**

Milestone:

```text
5
```

---

## 24.4 Upgrade Selection

**Confirmed planned**

Three random valid choices.

Milestone:

```text
5
```

---

## 24.5 Rapid Laser

**Confirmed planned**

Milestone:

```text
6
```

---

## 24.6 Spread Shot

**Confirmed planned**

Milestone:

```text
6
```

---

## 24.7 Swarm / Shooter / Tank

**Confirmed planned**

Milestone:

```text
6
```

---

## 24.8 DifficultyManager

**Confirmed planned**

Milestone:

```text
7
```

---

## 24.9 Power-Ups

**Confirmed planned**

Shield / Health / Double Score / Speed Boost.

Milestone:

```text
7
```

---

## 24.10 Boss

**Confirmed planned**

Milestone:

```text
8
```

---

## 24.11 Complete Menu / Save / Run Lifecycle

**Confirmed planned**

Milestone:

```text
9
```

---

## 24.12 Mobile Controls

**Confirmed planned**

Milestone:

```text
10
```

---

## 24.13 Online Leaderboard

Mentioned as a possible future expansion.

Not part of V1.

```text
FUTURE / OPTIONAL
```

---

## 24.14 Permanent Meta Progression

Possible later expansion.

Not part of initial V1 scope.

```text
FUTURE / OPTIONAL
```

---

## 24.15 Additional Biomes / Chunk Types

Architecture should not block them.

Not required for current V1.

```text
FUTURE / OPTIONAL
```

---

## 24.16 Object Pooling

The game may eventually involve:

```text
100+ enemies
hundreds of projectiles
effects
drops
```

Pooling should be introduced where profiling justifies it.

Do not prematurely complicate current architecture.

---

# 25. Final Target Game State

The completed planned V1 should behave approximately as follows:

```text
Launch
↓
Main Menu
↓
Play
↓
Green Player Spaceship Enters Infinite Space World
↓
Player Moves with WASD / Arrows / Touch
↓
Enemies Spawn Around/Primarily Ahead of Player
↓
Player Automatically Faces/Targets Current Enemy
↓
Weapons Auto-Fire
↓
Player Dodges Enemies / Projectiles / Obstacles
↓
Enemies Die
↓
Score + XP Increase
↓
Player Collects XP
↓
Level Up
↓
Choose 1 of 3 Upgrades
↓
Unlock / Upgrade Weapons
↓
Difficulty Increases Every ~45 Seconds
↓
Enemy Variety / Density / Strength Increase
↓
Power-Ups Appear
↓
Boss Every ~5 Difficulty Levels
↓
Continue Endless Survival
↓
Player HP = 0
↓
Game Over
↓
Display Score / Time / Kills / Distance
↓
Compare High Score
↓
Save Local Records
↓
Restart / Main Menu
```

The final game should remain:

- modular
- expandable
- performant
- readable
- data-driven
- compatible with desktop and mobile
- easy to balance without rewriting systems

---

# 26. Immediate Next Actions

## Action 1 — Repository Reconciliation (Complete)

Repository reconciliation has been performed and documented across this file and `docs/PROCESS_STATUS.md`.

---

## Action 2 — Check M3 Refinement Status (Complete)

M3 refinements M3-R01 through M3-R07 were confirmed complete based on repository artifacts (`SpawnArcHelper.gd`, `Chaser.tscn` 0.7 scale, `TestM3.gd`) and `docs/PROCESS_STATUS.md`. Follow-up task FACE-01 was requested by user on 2026-09-26 to return player to forward facing when idle.

---

## Action 3 — Verify M3 Refinement & FACE-01 (Complete)

Verified via automated test suites `TestM1.tscn` (100%), `TestM2.tscn` (100%), `TestM3.tscn` (100%), and real main scene `Scenes/main/Main.tscn` launched via `run_game.bat`. All criteria passed.

---

## Action 4 — Milestone 4 Review and Verification

Current immediate step:
1. Milestone 4 is IMPLEMENTED, CODE REVIEW / VISUAL ACCEPTANCE PENDING (M4-01..M4-09 verified in code/tests; user visual sign-off pending).

Next milestone:
### Milestone 4
```text
Enemy Spawning + Score
```

### Milestone 4

```text
Enemy Spawning + Score
```

Primary objectives:

1. Production EnemySpawnManager.
2. Replace controlled test Chasers.
3. Integrate upper-sector spawn preference.
4. Timed spawning.
5. Safe spawn placement.
6. Survival score.
7. Kill score.
8. Distance score.
9. Score display/debug HUD.
10. Regression/QA.

---

# 27. Repository Reconciliation Procedure

A new CLI agent must perform:

```text
1. Read GAME_PROJECT_MASTER_CONTEXT.md
2. Inspect project.godot and repository structure
3. Read docs/GAME_DESIGN.md
4. Read docs/ARCHITECTURE.md
5. Read docs/PROJECT_STATUS.md
6. Read docs/PROCESS_STATUS.md
7. Read docs/TESTING.md
8. Read docs/CHANGELOG.md
9. Identify all relevant scenes/scripts/resources
10. Confirm Main.tscn is current canonical runtime scene
11. Compare implemented files against documented milestones
12. Determine M3 refinement state
13. Identify discrepancies
14. Do NOT immediately rewrite mismatching systems
15. Determine whether repository or this document contains the newer state
16. Produce a short reconciliation report
17. Update this context if repository evidence proves progress has advanced
18. Continue from the first genuinely incomplete task
```

If repository evidence conflicts with this document:

### Case A — Repository is newer

Update this document.

### Case B — Document describes intentionally planned architecture but repository is behind

Continue implementation according to the document.

### Case C — Difference is ambiguous

Do not rewrite.

Report discrepancy and inspect version history/docs/process tracker.

---

# 28. Context Update Protocol

This file should evolve with the project.

After meaningful work, update at minimum:

```text
Milestone Roadmap
Current Development Progress
Completed Tasks
Verification Results
Known Problems
Architecture Decisions
Immediate Next Actions
```

Do not erase historical milestone IDs.

When a milestone completes:

1. update milestone status
2. preserve task IDs
3. record verification
4. add important files
5. update dependency map if required
6. update current progress
7. update immediate next actions

When architecture intentionally changes, record:

```text
Previous Design
New Design
Reason
Affected Systems
Migration / Compatibility Impact
Verification Performed
```

When balance values change, distinguish between:

```text
architecture change
```

and:

```text
balance/tuning change
```

Do not treat ordinary balancing as an architecture rewrite.

---

# APPENDIX A — Core Balance Baseline

These are initial design values and should remain configurable.

## Player

```text
HP: 100
Move Speed: ~280 px/s
Invulnerability: ~0.75 s
Obstacle Damage: ~15
```

---

## Basic Laser

```text
Damage: 20
Fire Interval: 0.80 s
Range: 520 px
Projectile Speed: 700 px/s
Projectile Count: 1
```

---

## Rapid Laser

```text
Damage: 10
Fire Interval: 0.25 s
Range: 470 px
Projectile Speed: 800 px/s
Projectile Count: 1
```

---

## Spread Shot

```text
Damage: 14
Fire Interval: 0.90 s
Range: 450 px
Projectile Count: 3
Spread Angle: ~25°
```

---

## Enemies

| Enemy | HP | Speed | Damage | Score |
|---|---:|---:|---:|---:|
| Swarm | 15 | 150 | 5 | 10 |
| Chaser | 40 | 105 | 10 | 20 |
| Shooter | 30 | 85 | 8 | 30 |
| Tank | 160 | 55 | 20 | 50 |

Boss score baseline:

```text
500
```

---

## Difficulty

```text
Interval: ~45 seconds

HP scaling:
~+8% / difficulty

Damage scaling:
~+5% / difficulty

Speed scaling:
~+2.5% / difficulty
```

---

## Power-Ups

```text
Shield:
6 sec

Health:
+30 HP

Double Score:
×2 for 10 sec

Speed Boost:
+35% for 7 sec
```

---

## Score

```text
Survival:
5 points/sec

Distance:
~1 point / 5 m

Swarm:
10

Chaser:
20

Shooter:
30

Tank:
50

Boss:
500
```

---

## World

```text
Chunk size target:
1024 × 1024 px

Active radius target:
~2 chunks

Obstacle density target:
~4–7 / chunk
```

Actual Milestone 2 values must be reconciled from repository.

---

# APPENDIX B — Canonical Development Sequence

```text
v0.1 — Foundation
v0.2 — Player
v0.3 — Infinite World
v0.4 — First Combat Loop
v0.5 — Progression
v0.6 — Full Enemy Set
v0.7 — Difficulty
v0.8 — Boss
v0.9 — Complete Loop
v1.0 — First Playable Release
```

The exact version labels may already exist in `CHANGELOG.md`; repository documentation should be treated as current.

---

# APPENDIX C — Scope Exclusions for Initial V1

Do not expand scope prematurely with:

- multiplayer
- accounts
- mandatory cloud services
- online leaderboard
- skins
- large character roster
- quests
- shop economy
- permanent currency
- achievements
- large meta skill tree
- many worlds/biomes
- complex narrative system

These may be considered after a polished core V1 exists.

The first priority remains:

```text
Move
↓
Explore Infinite World
↓
Enemies Spawn
↓
Auto-Combat
↓
Enemies Die
↓
XP / Upgrades
↓
Difficulty Rises
↓
Boss
↓
Player Dies
↓
Score Saves
↓
Restart
```

---

# APPENDIX D — Current Handoff Summary

A fresh AI coding agent should assume the following until repository reconciliation proves otherwise:

```text
Godot project foundation works.
Player prototype works.
SpaceShooterRedux player/hazard/audio integration works.
Infinite chunk world works.
Antigravity direct Run/Debug workflow works.
EnemyBase works.
Chaser works.
Automatic targeting works.
Basic Laser works.
Player projectile works.
Enemy damage/death works.
Milestone 3 combat works in Main.tscn.
Milestone 3 refinements (M3-R01..M3-R07) are verified complete (SpawnArcHelper, Chaser 0.7 scale, facing).
FACE-01 follow-up (upward idle facing) is implemented and verified.
Milestone 4 is complete with user sign-off (2026-10-11). Milestone 5 is COMPLETE with user sign-off (2026-11-14).
```

The current handoff status:

```text
M3 refinements, FACE-01, Milestone 4, Milestone 5, and Milestone 6 are complete with user sign-off.
Milestone 7 is COMPLETE with user sign-off (2026-11-18).
Milestone 8 is COMPLETE with user sign-off (2026-11-18).
Milestone 9 (Complete Run Lifecycle & M9 Balance Rework) is COMPLETE with M9-R1 through M9-R6 verified: 22/22 TestM9 tests, 23/23 TestM6 tests, 20/20 TestM5 tests, full M1-M8 regressions, and real-main run_game.bat verification (including the first-ever upgrade screen showing `LV 1/4`).
Milestone 10 (Mobile + Polish) is COMPLETE with user sign-off (2026-11-27): M10-01..M10-12 and Rework R1-R3 (pause/world-VFX freeze during ability selection, "Weapon Overclock" attack card, click/tap focus targeting) verified with TestM10 124/124 across 11 suites, full M1-M10 regressions at 100%, and real Main.tscn desktop, touch-demo, and rework-demo runs.
```

Then continue with:

```text
Milestones 0 through 10 COMPLETE. The planned milestone roadmap is closed. No Milestone 11 is authorized.
```
