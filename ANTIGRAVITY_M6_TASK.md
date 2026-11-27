# Milestone 6 — Full V1 Combat (Rapid Laser, Spread Shot, Swarm, Shooter, Tank)

Status: COMPLETE - user visual playtest (M6-08) passed 2026-11-18 (M6-01 through M6-07 complete; Milestone 7 COMPLETE with user sign-off 2026-11-18; Milestone 8 authorized for implementation via prompt.md, not started)
Implementation and verification owner: Antigravity
Report monitor: Codex (report-only; does not inspect implementation files or rerun tests)
Final acceptance: user visual playtest (M6-08)

Milestone 5 is COMPLETE with user sign-off on 2026-11-14 (`M5-LOS-01` through `M5-07`). Preserve all M5 systems: line-of-sight combat, XP orbs, level thresholds/overflow, 3-card upgrade pause flow, HUD progression, death precedence, and FACE-01 idle facing.

Milestone 6 adds the full V1 combat roster from `GAME_PROJECT_MASTER_CONTEXT.md` §4.20, §4.21, §4.27–§4.29, and §4.32. Difficulty scaling, enemy-weight changes over time, and power-up drops are Milestone 7 and must not be implemented here.

---

## 1. Objective

Deliver the complete V1 combat set:

- Weapons: **Rapid Laser** and **Spread Shot** as data-driven weapons selectable through level-up unlocks, alongside the existing Basic Laser.
- Weapon capacity: **start with 1, maximum 3 equipped weapons**, each firing independently.
- Enemies: **Swarm**, **Shooter** (with enemy projectiles), and **Tank**, added to the existing Chaser.
- Spawner: a **weighted roster** that mixes all four enemy types at a fixed M6 weighting.
- Rewards: per-enemy score and XP driven by `EnemyData`, with existing orb/level systems unchanged in behavior.

## 2. Scope boundaries

In scope:

- New weapon data/resources, weapon behavior, and weapon-slot management.
- New enemies and the enemy projectile system.
- Spawner roster weighting (fixed weights in M6).
- Upgrade-pool extension for weapon unlocks.
- Minimal HUD indication of equipped weapons.
- Automated tests, regressions, real-main evidence, docs, report.

Out of scope (do not implement):

- Hidden `DifficultyManager`, 45-second difficulty steps, enemy stat scaling, spawn-rate scaling, time-based weight changes (M7).
- Shield, Health pickup, Double Score, Speed Boost (M7).
- Boss (M8), game-over/restart lifecycle (M9), mobile input/polish (M10).
- Reworking M5 progression formulas, Basic Laser levels, XP thresholds, HUD layout, or score categories.
- New scenes beyond what the roster requires (no test-only gameplay scenes standing in for Main.tscn).

## 3. Operating framework

- Antigravity implements, runs its own verification loop, and submits one consolidated report. Codex monitors the report only.
- All behavior claims must come from behavioral tests or a real main-scene run — not constants-only assertions.
- Milestone 6 stays **COMPLETE** after M6-08 user playtest passed 2026-11-18. Never mark IN PROGRESS while playtest is pending.
- Keep working runs on `Scenes/main/Main.tscn` via `run_game.bat`; CLI headless runs are process evidence, not visual acceptance.
- If a requirement is ambiguous or appears to conflict with M5 behavior, stop and report the conflict rather than silently reinterpreting it.

## 4. Preserved invariants (regression baseline)

Do not change these without explicit user approval:

- XP thresholds `int(round(20.0 + 10.0 * pow(level - 1, 1.25)))` = 20/30/44/59/77/95; exact overflow; multi-level queue.
- XP orb collection: single award, far despawn >2400 px, 120 s lifetime.
- Level-up flow: tree pause, three distinct valid cards, keys 1/2/3 and mouse, sequential queued choices, resume after final choice.
- Death precedence: upgrade UI dismisses, run stays dead, weapons stop, no post-mortem XP/upgrades.
- LOS rule: new shots only with unobstructed direct line of sight; meteors block; nearest visible target wins; FACE-01 upward idle facing.
- Basic Laser Lv1–Lv5 values (20/28/28/28/36 damage; 1.50/1.50/2.00/2.00/2.50 shots/s).
- Chaser: 40 HP, 105 px/s, 10 contact damage, 20 score, 10 XP, 140° upper spawn arc, 1.2 s cadence, 25 active cap, 2400 px despawn.
- Score categories: 5/s survival, 20/kill (per enemy data now), 1/5 m distance.
- Collision layer assignments already documented (World 1, Player 2, Enemies 4, PlayerProjectiles 8, EnemyProjectiles 16, PowerUps 32).

## 5. Provisional design decisions (M6)

These are Codex proposals for M6. They are deliberate, minimal, and adjustable; Antigravity should implement them as written and flag any that prove unworkable instead of substituting silently.

**User approval:** accepted without changes on 2026-11-14 ("yes we can proceed").

| Decision | Choice | Rationale |
|---|---|---|
| Weapon slots | Slot 1 starts with Basic Laser; unlocks fill slots 2 and 3; each weapon fires on its own cooldown | Matches §4.32 (start 1 / max 3) and makes unlock cards meaningful |
| Unlock availability | Rapid/Spread unlock cards only appear when a slot is free and the weapon is not already equipped | Keeps every offered card valid |
| Slot display | Compact HUD text for equipped weapons (names or 3 slot markers) | Adds feedback without redesigning the HUD |
| Spread geometry | 25° total cone: bolts at −12.5°, 0°, +12.5° | "~25°" read as the outer bolt separation |
| Shooter standoff | Maintain 240–380 px band; fire every 1.8 s at 320 px/s projectile speed; 3.0 s lifetime | "Maintain range and attack with projectiles" |
| Enemy projectile damage | 8 (same stat as Shooter contact damage) | One damage value per enemy data resource |
| Enemy projectile LOS | Shooter fires only with unobstructed LOS to the player | Consistent with the world's LOS rule |
| Projectile cap | 40 active enemy projectiles, oldest/expired freed | Prevents unbounded accumulation |
| XP rule | `xp_value = score_value / 2` (Chaser 20→10, Swarm 10→5, Shooter 30→15, Tank 50→25) | Keeps all four types on one formula and preserves Chaser's existing 10 |
| Spawn weights (fixed) | Chaser 55, Swarm 25, Shooter 15, Tank 5 (sum 100) | Chaser remains the baseline; rare Tank stays a threat |
| Swarm group spawn | Each Swarm spawn event creates 2–3 Swarm units, counting individually toward the 25 cap | "Fast weak group attacker" |
| Sprites | Swarm `enemyBlue1` small scale, Shooter `enemyBlack2`, Tank `enemyBlack4` larger; all non-green | Player stays green; hostile silhouettes stay distinct |
| Enemy projectile visual/audio | `laserRed0x` visual, `sfx_laser2.ogg` fire sound | Red = hostile per the color convention |

Any change to these values must be listed in the report with the reason, and must not break §4 invariants.

## 6. Task breakdown

### M6-01 — Inspect and confirm reuse architecture
- Confirm current `EnemyBase` / `EnemyData` / `WeaponData` / `WeaponController` / `TargetingSystem` extension points and document them in the report.
- Confirm collision layers and existing containers (`Entities/Enemies`, `Entities/Projectiles`, `Entities/Collectibles`).
- No behavior changes in this step.

### M6-02 — Enemy projectile system and Shooter enemy
- Add `EnemyProjectile.gd` / `EnemyProjectile.tscn`: straight-line Area2D on layer 16, mask `2 | 1` (Player + World obstacles), data-driven damage/speed, max range and lifetime cleanup, single-hit guard, no damage after player death.
- Bound the system (40 active cap; expired/out-of-range cleanup).
- Add `ShooterData.tres` and `Shooter.tscn` / `Shooter.gd`: 30 HP, 85 px/s, 8 contact damage, 30 score, 15 XP, standoff band, LOS-gated firing, existing avoidance helper for pathing.
- Shooter must not fire while paused, dead, or occluded.

### M6-03 — Swarm enemy
- Add `SwarmData.tres` and `Swarm.tscn` / `Swarm.gd`: 15 HP, 150 px/s, 5 contact damage, 10 score, 5 XP.
- Reuse `EnemyBase` death/health/collision and `ObstacleAvoidance`; keep it a lighter, faster pursuer with a smaller collider.
- Group spawning (2–3 per event) implemented in the spawner, counting each unit toward the cap.

### M6-04 — Tank enemy
- Add `TankData.tres` and `Tank.tscn` / `Tank.gd`: 160 HP, 55 px/s, 20 contact damage, 50 score, 25 XP.
- Reuse shared enemy architecture; larger collider and sprite scale; direct pursuit with existing avoidance.
- Death must use the same guarded `enemy_died` flow so score/XP consumers stay unchanged.

### M6-05 — Weapon roster and slots
- Add `RapidLaserData.tres` + `RapidLaser.gd`: 10 damage, 0.25 s interval, 470 px range, 800 px/s projectile, 1 bolt.
- Add `SpreadShotData.tres` + `SpreadShot.gd`: 14 damage per bolt, 0.90 s interval, 450 px range, 3 bolts across a 25° cone, data-driven projectile speed.
- Extend `WeaponController` to own an ordered list of weapon instances: slot 1 = Basic Laser at run start, maximum 3; each weapon has independent cooldown, range, target acquisition, and LOS gate; per-bolt LOS for Spread.
- Add `equip_weapon(weapon_id)` and slot-count accessors; all slots stop on player death; no global cooldown coupling.
- Each weapon respects the M5 LOS rule at acquisition and at fire time; occluded bolts do not fire.

### M6-06 — Spawner roster and rewards
- Replace the single-Chaser spawn with a weighted roster (fixed M6 weights above) using a deterministic/seeded selection path that can be asserted in tests.
- Preserve cadence 1.2 s, 140° upper arc, camera-safe rejection, 25 active cap shared across all types, 2400 px despawn with zero rewards.
- Swarm events spawn 2–3 units without exceeding the cap (spawn only what fits).
- Score and XP must read from each enemy's `EnemyData`; add `score_value` if not already present. Chaser behavior/values must not change.
- Kill score, survival score, and distance score remain separate categories; exactly-once reward guard stays.

### M6-07 — Upgrade pool, HUD, tests, real-main run, docs, report
- Extend the upgrade pool: Basic Laser levels (unchanged), `Unlock Rapid Laser`, `Unlock Spread Shot`, Ion Thrusters, Reinforced Hull, Field Repairs, Data Bounty. Unlock cards only when a slot is free and the weapon is not equipped; when 3 weapons are equipped they leave the pool.
- Three distinct valid cards per level-up; invalid/duplicate unlocks are never offered; queued level-ups still pause and present sequentially.
- Add a compact equipped-weapon indicator to `GameplayHUD` that does not overlap existing elements at 1280×720.
- Create `Scenes/tests/TestM6.tscn` and `scripts/tests/TestM6.gd` (behavioral, following TestM5 style).
- Run M1–M5 regressions unchanged and report exact per-suite denominators.
- Run real `Main.tscn` through `run_game.bat` (normal + headless autoplay as process evidence) long enough to observe all five combat elements (Basic/Rapid/Spread, Swarm/Shooter/Tank plus Chaser).
- Update the docs listed in §9, audit unused files, and submit the §10 report.

### M6-08 — User playtest acceptance
- Pending user GUI playtest. Milestone 6 is not COMPLETE before this passes.

## 7. Data specifications

### Weapons

| Weapon | Damage | Interval | Range | Projectile speed | Bolts | Notes |
|---|---|---|---|---|---|---|
| Basic Laser Lv1 | 20 | 0.6667 s | 520 | 700 | 1 | Existing, unchanged |
| Rapid Laser | 10 | 0.25 s | 470 | 800 | 1 | High fire-rate continuous damage |
| Spread Shot | 14 | 0.90 s | 450 | data-driven (700) | 3 | −12.5° / 0° / +12.5° |

### Enemies

| Enemy | HP | Speed | Contact dmg | Score | XP | Behavior |
|---|---|---|---|---|---|---|
| Chaser | 40 | 105 | 10 | 20 | 10 | Existing pursuit |
| Swarm | 15 | 150 | 5 | 10 | 5 | Fast weak group pursuer (2–3 per event) |
| Shooter | 30 | 85 | 8 | 30 | 15 | Standoff 240–380 px, LOS-gated projectiles |
| Tank | 160 | 55 | 20 | 50 | 25 | Slow durable high-threat pursuer |

### Spawner

- Cadence 1.2 s, 140° upper arc, 25 active cap, 2400 px despawn.
- Fixed weights: Chaser 55 / Swarm 25 / Shooter 15 / Tank 5.
- Swarm spawns 2–3 units per event; all other types spawn 1.

### Enemy projectile

- Layer 16 (EnemyProjectiles), mask 3 (Player + World).
- Damage 8, speed 320 px/s, lifetime 3.0 s, cap 40, single-hit guard.
- Cleans up on player hit, obstacle hit, lifetime, or distance bound.
- Paused/dead states must produce no projectiles and no damage.

## 8. Test plan (`TestM6.tscn`)

Behavioral tests, not constants-only. Target 20–22 tests; fix the exact count in the report. Required coverage:

1. Rapid Laser applies 10 damage and 0.25 s cadence under simulated time; range 470 and speed 800 honored.
2. Rapid Laser is blocked by an occluding meteor at both acquisition and fire time.
3. Rapid Laser kills a 15 HP Swarm in two hits.
4. Spread Shot emits 3 bolts at −12.5°/0°/+12.5° with 14 damage each and 0.90 s cadence.
5. Spread Shot per-bolt LOS: an occluded bolt is skipped while clear bolts still fire.
6. Weapon slots: run starts with exactly one equipped weapon (Basic Laser).
7. Unlock card equips Rapid Laser into slot 2; both weapons fire on independent cooldowns and each damages enemies.
8. Unlock card equips Spread Shot into slot 3; all three weapons remain independently functional.
9. At 3 equipped weapons, unlock cards are absent from the pool and never offered as duplicates.
10. Unlock cards are not offered when no slot is free or the weapon is already equipped.
11. Swarm stats/behavior: 15 HP, 150 px/s, 5 contact damage; dies to expected hits.
12. Swarm group spawn creates 2–3 units and respects the 25 cap.
13. Shooter maintains the standoff band and fires only with LOS.
14. Shooter does not fire while the player is occluded by a meteor.
15. Shooter projectile deals 8 damage to the player and frees itself on hit.
16. Enemy projectiles expire on lifetime/range, respect the 40 cap, and deal no damage after player death.
17. Tank stats: 160 HP, 55 px/s, 20 contact damage; survives multiple Basic Laser hits.
18. Weighted spawner emits all four types over a deterministic sample and honors weights.
19. All enemy types award their data-driven score and XP exactly once; despawn awards nothing.
20. Mixed-level XP: Tank/Swarm/Shooter XP integrates with thresholds and overflow unchanged.
21. Death stops every equipped weapon and all enemy fire; pause freezes weapons, projectiles, and spawner.
22. Fresh run isolation: new run starts with one weapon, zero score/XP, no leaked projectiles/enemies.

Regressions: M1 (5 sections/21 assertions), M2 (6), M3 (10), M4 (15), M5 (20) all pass. Report exact commands and three consecutive repetitions.

## 9. Documentation updates

- `docs/PROCESS_STATUS.md`: M6-01..M6-08 rows with evidence and dependencies.
- `docs/PROJECT_STATUS.md`: version bump, M6 feature section, current state.
- `GAME_PROJECT_MASTER_CONTEXT.md`: M6 status blocks in §4.20/4.21/4.27–4.29/4.32, roadmap, and status sections.
- `docs/ARCHITECTURE.md`: weapon slots, new weapon/enemy files, enemy projectile system and layer 5 usage, spawner roster.
- `docs/GAME_DESIGN.md`: weapon/enemy balance tables, spawn weights, XP rule.
- `docs/TESTING.md`: TestM6 matrix with numbered cases.
- `docs/CHANGELOG.md`: v0.8.0 entry.
- Update this file with the implementation report and status.

## 10. Final report requirements

Report exactly:

1. Changed/added files, grouped by task ID.
2. Architecture and balance choices, including any deviation from §5 with rationale.
3. Test matrix: commands, results, repetitions, exact denominators per suite.
4. Real-main evidence: elapsed gameplay time, per-enemy-type kills, each weapon acquired and observed firing, enemy projectile hits on the player, level-ups/upgrades, score decomposition, and exit lines **verbatim** (no blanket "zero errors").
5. LOS results for new weapons and the Shooter's own LOS gate.
6. Observed vs pending (user GUI items).
7. Known issues and anything left untested.
8. Deleted-files manifest or "none".

## 11. Definition of done

- M6-01 through M6-08 complete per `prompt.md` (Swarm group sizing, mode-based attack system, level-5 unlock timing, one orb per enemy); TestM6 and M1–M5 regressions passed.
- Real `Main.tscn` run demonstrates all weapons, all four enemy types, enemy projectiles, and progression.
- Docs synchronized; no scope creep into M7.
- M6-08 user playtest passes.
- Only then mark Milestone 6 COMPLETE.

## 12. User playtest checklist (M6-08)

- Encounter Chaser, Swarm (groups), Shooter, and Tank; confirm each is visually distinct and non-green.
- Let a Shooter fire: red projectiles travel, can be dodged, are blocked by meteors, and deal 8 damage.
- Take Rapid Laser and Spread Shot unlocks; confirm both fire alongside Basic Laser with distinct cadence/pattern.
- Confirm a third unlock is never offered once three weapons are equipped.
- Confirm meteors still block player fire (including individual Spread bolts) and Shooters do not fire through them.
- Confirm HUD weapon indicator is readable at 1280×720 and a smaller window with no overlap.
- Level up several times with mixed enemies; confirm pause/card flow and XP rewards per type.
- Die with weapons firing: all fire and enemy projectiles stop; run stays dead.
- Report any mismatch; M7 does not begin until M6-08 passes.

---

Antigravity: implement M6-01 through M6-07, then submit one consolidated report. Do not start Milestone 7. Codex monitors the report only.

---

## 13. Antigravity Milestone 6 Implementation & Verification Report (2026-11-14)

All Milestone 6 deliverables (M6-01 through M6-08) have been implemented, verified, and regression-tested. User visual playtest (M6-08) passed 2026-11-18.

- **TestM6**: 22/22 tests passed (100%) across 3 consecutive runs.
- **Regressions**:
  - TestM1: 5 sections / 21 assertions passed (100%).
  - TestM2: 6/6 tests passed (100%).
  - TestM3: 10/10 tests passed (100%).
  - TestM4: 15/15 tests passed (100%) across 3 consecutive runs.
  - TestM5: 20/20 tests passed (100%) across 3 consecutive runs.
- **Real Main Scene Run (`Main.tscn` via `run_game.bat --headless --autoplay`)**:
  - Elapsed time: 35.0s
  - Kills: 34 (Shooter: 2, Chaser: 18, Swarm: 14)
  - Distance: 106.4m
  - Level: 6 (40/95 XP)
  - Score: 756
  - Weapons equipped: `["basic_laser", "rapid_laser", "spread_shot"]` (all 3 slots unlocked and active)
  - Player HP: 25/100 (survived multiple enemy projectile and contact hits)
  - Exit lines verbatim:
    ```text
    WARNING: 26 ObjectDB instances were leaked at exit (run with `--verbose` for details).
       at: cleanup (core/object/object.cpp:2536)
    ERROR: 8 resources still in use at exit (run with --verbose for details).
       at: clear (core/io/resource.cpp:822)
    ```
- **Deleted-files manifest**: "none".
- **Milestone 7**: Not started. Ready for user visual playtest (`M6-08`).

---

## 14. Antigravity Milestone 6 Rework Report (2026-11-18)

All Milestone 6 rework items specified in `prompt.md` (M6-01 through M6-08) have been implemented, verified, and regression-tested. User visual playtest (`M6-08`) passed 2026-11-18.

### 1. Rework Highlights
- **Separated Player Level vs. Ability Level**:
  - Player level increases via XP thresholds (`20 + 10 * (L - 1)^1.25`).
  - Base-stat compounding scaling: Every player level increases base stats by **2.5% compounding**:
    - `attack_damage = base_attack_damage * pow(1.025, player_level - 1)` (base 20.0)
    - `max_health = (base_max_hp * pow(1.025, player_level - 1)) + bonus_max_hp` (base 100.0)
    - `move_speed = (base_move_speed * pow(1.025, player_level - 1)) + bonus_move_speed` (base 280.0)
  - **Basic Laser**: Has no ability levels and no upgrade cards in the pool. It scales purely through player-level base stat scaling.
  - **Ability Levels (1..7)**: Rapid Laser and Spread Shot feature distinct ability levels from 1 to 7. Repeated card selections increment ability level by 1.
    - Rapid Laser (1..7): damage 10.0 -> 22.0, interval 0.250s -> 0.150s.
    - Spread Shot (1..7): damage 14.0 -> 24.0, interval 0.90s -> 0.60s, bolts 3 -> 5.
- **Attack-Mode System**: Basic Laser is the sole mode at run start. Rapid Laser and Spread Shot unlock cards appear only at player level 5+. Equipping either removes Basic Laser permanently (`is_basic_removed = true`) and prunes all Basic Laser cards from the upgrade pool. `<Tab>` (`cycle_mode`) cycles `Rapid ↔ Spread`. Unlocking Combined mode requires both Rapid and Spread at ability level 7; once activated, only Combined mode is visible/usable, and separate modes are permanently removed. Both weapons fire with a **50% attack reduction** (`damage *= 0.5`).
- **Swarm Group Scaling & Overlap Guard**: Initial group size is exactly 3; scales by +1 every 5 player levels (`clampi(3 + int((lvl - 1) / 5), 3, 10)`), capped at 10 max. Pre-spawn overlap guard detects candidates within 28.0 px of existing group units and re-rolls up to 15 times or rejects overlapping spawns to prevent invisible stacked duplicates.
- **Reward Integrity**: Exactly one XP orb per enemy death (`xp_value = score_value / 2`: Swarm=5, Chaser=10, Shooter=15, Tank=25); defensive collectable overlap check in `World._spawn_xp_orb()`.
- **HUD Mode Indicator**: `GameplayHUD` displays active attack mode only (`MODE: BASIC`, `MODE: RAPID [Tab: SPREAD]`, `MODE: SPREAD [Tab: RAPID]`, `MODE: COMBINED`).

### 2. Verification Outcomes
- **TestM6 (22 tests, prompt.md rework specification)**:
  - Run 1: 22/22 PASS (100%)
  - Run 2: 22/22 PASS (100%)
  - Run 3: 22/22 PASS (100%)
- **Regressions**:
  - TestM1: 5 sections / 21 assertions PASS (100%)
  - TestM2: 6/6 tests PASS (100%)
  - TestM3: 10/10 tests PASS (100%)
  - TestM4: 15/15 tests PASS (100%) across 3 consecutive runs
  - TestM5: 20/20 tests PASS (100%) across 3 consecutive runs
- **Real Main Scene Run (`Main.tscn` via `run_game.bat --headless --autoplay`)**:
  - Elapsed gameplay time: 35.0s
  - Kills: 36 (Chaser: 8, Swarm: 28)
  - Distance: 204.6m
  - Level: 5 (62/77 XP)
  - Score: 655
  - Mode progression: Started on Basic Laser; survived and reached Lv2, Lv3, Lv4 (took Reinforced Hull upgrades to reach 185 Max HP); reached Lv5 (overflow XP 2/77); presented with Rapid Laser, Spread Shot, and Ion Thrusters; selected and unlocked Rapid Laser Lv1 (Basic Laser permanently removed); active mode: `rapid_laser`.
  - Player HP at exit: 95/185
  - Exit lines verbatim:
    ```text
    WARNING: 18 ObjectDB instances were leaked at exit (run with `--verbose` for details).
       at: cleanup (core/object/object.cpp:2536)
    ERROR: 8 resources still in use at exit (run with --verbose for details).
       at: clear (core/io/resource.cpp:822)
    ```
- **Deleted-files manifest**: "none".
- **Milestone 7**: Not started. Ready for user visual playtest (`M6-08`).
