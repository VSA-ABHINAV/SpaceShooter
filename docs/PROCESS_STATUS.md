# Process Status

## Active phase - Milestone 10 - COMPLETE (Mobile + Polish + R1–R3; User Sign-Off 2026-11-27)

Milestone 10's M10-01 through M10-12 and rework R1–R3 are complete and verified (TestM10 124/124 across 11 test suites, TestM1–M9 at 100%, 90s benchmark, desktop, touch demo, and `--m10-rework-demo` real Main runs). (R1) the ability-selection screen freezes gameplay and world VFX until the last queued choice; (R2) "Weapon Overclock" adds +5% attack per stack (max 5, additive, all modes); (R3) click/tap focus targeting with non-green reticle, meteor LOS gating, automatic nearest fallback after death, and retargeting anytime. The user confirmed the build completed and tested on 2026-11-27; Milestone 10 and the planned roadmap are CLOSED.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M10-01 | Virtual joystick + input abstraction | Antigravity | COMPLETE | PASSED | TouchControls.tscn on CanvasLayer 40 drives Player.input_override; release-to-zero; multi-touch tracking; --touch-demo CLI support |
| M10-02 | Touch pause and touch-safe UI | Antigravity | COMPLETE | PASSED | On-screen pause 56×56 px (≥48px); all interactive targets ≥44px; upgrade/death precedence preserved |
| M10-03 | Responsive UI, scaling, safe areas | Antigravity | COMPLETE | PASSED | 16:9, 19.5:9, 4:3, and ultrawide verified; safe-area insets via DisplayServer; world scale untouched |
| M10-04 | AudioManager, Music bus, music volume | Antigravity | COMPLETE | PASSED | Music bus (index 2); AudioManager autoload; CC0 tracks menu_theme.ogg & gameplay_theme.ogg; music_volume setting & save migration |
| M10-05 | SFX expansion | Antigravity | COMPLETE | PASSED | All entities mapped to SFX bus; 16-voice SFX pool with 0.05s per-sound throttle guard |
| M10-06 | Impact/explosion/thruster particles | Antigravity | COMPLETE | PASSED | VFXManager 32-emitter CPUParticles2D pool; strict faction colors (player emerald green, enemies non-green) |
| M10-07 | Screen shake and hit feedback | Antigravity | COMPLETE | PASSED | Camera2D trauma shake (≤8px, ≤0.5°); player colliders/UI never shaken; persisted reduced_motion dampens shake by 50%+ |
| M10-08 | Neon polish | Antigravity | COMPLETE | PASSED | WorldEnvironment 2D glow, layered starfield, subtle edge vignette, ship engine thruster trails |
| M10-09 | Performance measurement + targeted pooling | Antigravity | COMPLETE | PASSED | 90s benchmark achieves 128.0 FPS (target ≥60 FPS), 7.73 ms frame time, 0.03% spikes, 84.62 MB memory |
| M10-10 | Balance tuning (data-only) | Antigravity | COMPLETE | PASSED | Evaluated across benchmark & demo runs; optimal feel in .tres data; preserved all M6/M9 combat formulas |
| M10-11 | Cross-platform readiness | Antigravity | COMPLETE | PASSED | Zero platform-specific APIs; keyboard/mouse/touch; OGG audio; export prerequisites matrix documented in ARCHITECTURE.md |
| M10-12 | TestM10, real-main runs, docs, cleanup | Antigravity | COMPLETE | PASSED | TestM10 124/124 (100%); M1–M9 regressions 100%; real Main.tscn desktop, touch-demo, and rework-demo runs; docs synchronized |
| M10-13 | User visual playtest acceptance | User | COMPLETE | PASSED 2026-11-27 | User confirmed completed and tested; R1–R3, touch joystick, audio, and visual polish accepted |
| M10-R1 | Guarantee pause during ability selection | Antigravity | COMPLETE | PASSED | World and VFXManager pausable, tree stays paused across queued choices until final resolution, world entities/VFX frozen; TestM10 Test 9 |
| M10-R2 | Attack buff card (+5%/stack, max 5) | Antigravity | COMPLETE | PASSED | "Weapon Overclock" card; additive 1 + 0.05×stacks applied after existing formulas; all modes (Basic, Rapid, Spread, Combined); reset to 0; TestM10 Test 10 |
| M10-R3 | Click/tap enemy focus targeting | Antigravity | COMPLETE | PASSED | Focus overrides nearest; all modes; white/cyan corner brackets (never green); death → nearest; empty click clears; meteor LOS holds fire; TestM10 Test 11 |


## Milestone 9 - Complete Run Lifecycle (COMPLETE - M9-R1 through M9-R6 VERIFIED; CLOSED 2026-11-19)

User approved Milestone 9 requirements on 2026-11-18 and authorized implementation via `prompt.md`. Milestone 8 is **COMPLETE** with full user visual sign-off (`M8-01` through `M8-08`). Milestone 9 turns the build into a complete run loop inside the canonical `Scenes/main/Main.tscn`: `SPACE-SHOOTER!!` main menu (PLAY / HIGH SCORE / SETTINGS / QUIT), translucent pause overlay (Continue / Restart / Settings / Endgame / Quit), 1.0s death beat → translucent `GAME OVER` prompt → Enter/click stats reveal (score, time, kills, distance, NEW HIGH SCORE) with Restart / Endgame / Quit, local record + settings persistence in `user://save.json`, master/SFX volume + fullscreen settings, and `--autoplay` skipping the menu. Difficulty remains hidden on every screen. M9-01 through M9-08 are implemented and verified with TestM9 (22/22 PASS across 3 repetitions), TestM1-M8 regressions (100% PASS), and real Main.tscn lifecycle demonstration runs via `run_game.bat`. The 2026-11-19 playtest produced five findings, which were implemented as M9-R1 through M9-R5 (TestM6 23/23). A follow-up review of the first upgrade screen found that stat tracks still read `LV 2/4` before any pick because `speed_level`/`max_health_level` initialized to 1 while the card displays `current + 1`. M9-R6 rebased both tracks to 0-based, verified with TestM5 (20/20), TestM6 (23/23), full M1-M9 regressions, and a real `Main.tscn` first-upgrade-screen check; the user officially closed Milestone 9 on 2026-11-19.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M9-01 | Run-state machine in Main.tscn | Antigravity | COMPLETE | PASSED | Menu / playing / paused / death beat / game-over prompt / stats / settings / high score; input gating; autoplay bypass; full teardown |
| M9-02 | Main Menu overlay | Antigravity | COMPLETE | PASSED | Exact title `SPACE-SHOOTER!!`; PLAY / HIGH SCORE / SETTINGS / QUIT; mouse + keyboard; no gameplay running |
| M9-03 | Pause overlay | Antigravity | COMPLETE | PASSED | ESC toggle; Continue / Restart / Settings / Endgame / Quit; full freeze; level-up and death precedence |
| M9-04 | Death sequence | Antigravity | COMPLETE | PASSED | 1.0s death beat, translucent frozen arena, `GAME OVER` prompt, Enter/click reveal |
| M9-05 | Game Over stats panel | Antigravity | COMPLETE | PASSED | Score, time (mm:ss, >99:59), kills, distance, NEW HIGH SCORE strictly-greater rule, Restart / Endgame / Quit |
| M9-06 | Persistence (records + settings) | Antigravity | COMPLETE | PASSED | `user://save.json` single slot; high_score / longest_survival / highest_kills / longest_distance / master_volume / sfx_volume / fullscreen; atomic write; corrupt-save fallback |
| M9-07 | Settings and HIGH SCORE overlays | Antigravity | COMPLETE | PASSED | Master + SFX volume, fullscreen (no music); Settings reachable from Main Menu and Pause, Back returns to opener; HIGH SCORE shows all four records |
| M9-08 | Automated TestM9, M1-M8 regressions, real-main lifecycle run, docs | Antigravity | COMPLETE | PASSED | 22 behavioral tests (100% across 3 repetitions); M1-M8 100%; real launch menu→play→death→stats→restart→pause→endgame; save file captured |
| M9-09 | User visual playtest acceptance | User | COMPLETE | PASSED 2026-11-19 | Findings (R1–R6) implemented and verified; user officially closed Milestone 9 |
| M9-R1 | Upgrade card shows ability level only | Antigravity | COMPLETE | PASSED | Weapon cards correct (`LV 1/7`); player level only in HUD |
| M9-R2 | Rapid Laser damage rebased to start at 15 | Antigravity | COMPLETE | PASSED | Lv1 15.0 → Lv7 27.0, +2/level; interval/range/speed unchanged |
| M9-R3 | +5% damage per ability stack | Antigravity | COMPLETE | PASSED | ×1.05^(ability_level−1) on top of table values and player-level 2.5% scaling; weapon damage only |
| M9-R4 | Combined damage factor 0.6 | Antigravity | COMPLETE | PASSED | Both Rapid and Spread components ×0.6 in Combined mode |
| M9-R5 | Basic Laser conversion wording/behavior | Antigravity | COMPLETE | PASSED | Basic converts into chosen ability for the rest of the run; Tab cycling and Combined unchanged |
| M9-R6 | Stat tracks 0-based (first card 1/4) | Antigravity | COMPLETE | PASSED | `speed_level`/`max_health_level` init and reset to 0; first offer `LV 1/4`; four stacks reach `4/4` (+120 px/s, +100 HP) |

## Completed Milestones (Historical)

### Milestone 8 - Boss (COMPLETE - User Sign-Off 2026-11-18)

User approved Milestone 8 requirements on 2026-11-18 and authorized implementation via `prompt.md`. Milestone 8 implemented one boss encounter every 5 hidden difficulty levels (first at Diff 5 / 3:00 / 180s), pursuit (70 px/s) + telegraphed charge (0.8s telegraph, 400 px/s for 0.6s) behavior, a 12-projectile radial attack blocked by meteors, a dedicated boss HP bar in the HUD (difficulty strictly hidden), 500 score / 250 XP in one orb / all four power-ups dropped in a 60px ring, queued milestones while a boss is alive with a 2.0s grace period, and normal spawn interval doubled during the encounter. Tasks M8-01 through M8-07 were implemented and verified with TestM8 (20/20 PASS), TestM1-M7 regressions (100% PASS), and real Main.tscn sustained runtime verification to Diff 5. User visual playtest passed 2026-11-18.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M8-01 | BossData resource, Boss.tscn, Boss.gd skeleton | Antigravity | COMPLETE | PASSED | `enemyBlack5.png` at 2.2 scale, Layer 4, reuses EnemyBase health/death wiring |
| M8-02 | Boss encounter manager: milestones, single-boss rule, queue | Antigravity | COMPLETE | PASSED | Every 5 difficulty levels (first Diff 5 at 3:00); queue + 2.0s grace; HP from milestone difficulty; new-run reset |
| M8-03 | Pursuit + charge behavior | Antigravity | COMPLETE | PASSED | 70 px/s pursuit, 0.8s telegraph then 400 px/s for 0.6s, ~4s cycle, locked charge direction, no meteor phasing |
| M8-04 | Radial projectile attack | Antigravity | COMPLETE | PASSED | 12 projectiles / 10 dmg / 180 px/s every 4s, Layer 16 reuse, meteor blocking, 40-projectile cap |
| M8-05 | Boss HUD bar | Antigravity | COMPLETE | PASSED | Top-center `BOSS` label + current/max HP; visible only during encounter; difficulty stays hidden |
| M8-06 | Rewards and boss-time spawn gating | Antigravity | COMPLETE | PASSED | 500 score, 250 XP one orb, all four power-ups in a 60px ring, exactly-once guard, spawn interval x2 during boss |
| M8-07 | Automated TestM8, M1-M7 regressions, real-main run, documentation sync | Antigravity | COMPLETE | PASSED | TestM8 20/20 behavioral tests (100% across 3 repetitions); TestM1-M7 regressions (100%); real Main.tscn run to Diff 5; docs synchronized |
| M8-08 | User visual playtest acceptance | User | COMPLETE | USER SIGN-OFF 2026-11-18 | User playtest passed; M8 complete |

### Milestone 7 - Difficulty + Power-ups (COMPLETE - User Sign-Off 2026-11-18)

User authorized Milestone 7 implementation on 2026-11-18 per `prompt.md`. Milestone 6 is **COMPLETE** with full user visual sign-off (`M6-01` through `M6-08`). Milestone 7 implemented hidden difficulty scaling every 45s, dynamic enemy weights, power-up entities (Shield, Health, Double Score, Speed Boost) on Collision Layer 6 (PowerUps), and buff HUD indicators while strictly omitting difficulty from the UI. Implementation, automated tests (TestM7 20/20, M1-M6 regressions 100%), and real Main.tscn sustained runtime verification (50.0s run stepping to Diff 2) completed. User visual playtest passed 2026-11-18.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M7-01 | Hidden DifficultyManager & stats scaling | Antigravity | COMPLETE | PASSED | 45s steps, HP +10%/step, Speed +5%/step, Damage +5%/step, Cadence floor 0.60s, Cap +5/step (max 45), Swarm bonus +1 per 2 diffs |
| M7-02 | Spawner dynamic weights | Antigravity | COMPLETE | PASSED | Diff 1 (30/45/20/5), Diff 2 (25/45/22/8), Diff 3 (20/45/25/10), Diff 4 (15/45/30/10), Diff 5+ (10/45/35/10) |
| M7-03 | Power-up entity & drop mechanics | Antigravity | COMPLETE | PASSED | Layer 6 (PowerUps, bitmask 32), Mask 2 (Player); 8% base drop, bonus type roll x1.30 (Tank Health, Chaser/Shooter Speed, Swarm Shield); 12s despawn, 2400px despawn, single collection guard |
| M7-04 | Shield power-up & absorption mechanic | Antigravity | COMPLETE | PASSED | Absorbs 1 contact or projectile hit, completely negates damage, breaks on hit, no stacking hit points, 10s timer refresh |
| M7-05 | Health, Double Score & Speed Boost power-ups | Antigravity | COMPLETE | PASSED | Health +25 HP clamped; Double Score 2x kills + survival for 15s; Speed Boost +30% move speed for 10s; death cleans up buffs |
| M7-06 | GameplayHUD power-up indicators | Antigravity | COMPLETE | PASSED | Active buff indicators for Shield, Speed, Double Score; Difficulty strictly hidden from HUD |
| M7-07 | Automated TestM7, regressions & real-main run | Antigravity | COMPLETE | PASSED | TestM7 20/20 passed 100% across 3 repetitions; TestM1-M6 regressions 100% passed; real Main.tscn 50.0s run verified Diff 2 step & powerups |
| M7-08 | User visual playtest acceptance | User | COMPLETE | USER SIGN-OFF 2026-11-18 | User playtest passed; M7 complete |

### Milestone 6 - Full V1 Combat (COMPLETE - User Sign-Off 2026-11-18)

User authorized Milestone 6 implementation on 2026-11-14 ("yes we can proceed"). Milestone 5 is **COMPLETE** with full user visual sign-off (`M5-LOS-01` through `M5-07`). Milestone 6 rework per updated M6-08 playtest findings tracked in `prompt.md`: separated player level vs ability level, ability max 7, Combined mode at both max with 50% attack reduction, Rapid/Spread unlock at player level 5, one orb per enemy death, Swarm group scaling. User visual playtest passed 2026-11-18.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M6-01 | Inspect and confirm reuse architecture | Antigravity | COMPLETE | PASSED | Re-confirmed after separated leveling + mode-based change |
| M6-02 | Enemy projectile system & Shooter enemy | Antigravity | COMPLETE | PASSED | Layer 16 EnemyProjectiles, 40-cap, 8 dmg, 320 px/s; Shooter 30 HP, 85 px/s, standoff 240-380 px, LOS-gated |
| M6-03 | Swarm enemy & group scaling | Antigravity | COMPLETE | PASSED | Group of 3 at start, +1 per 5 levels, cap 10, overlap guard; prompt.md |
| M6-04 | Tank enemy | Antigravity | COMPLETE | PASSED | Tank 160 HP, 55 px/s, 20 contact dmg, 50 score, 25 XP |
| M6-05 | Separated leveling & attack-mode system | Antigravity | COMPLETE | PASSED | Player-level 2.5% compounding base stats; ability levels 1-7; Basic no ability level; Rapid/Spread unlock at level 5; Combined when both max with 50% reduction; Tab cycle |
| M6-06 | Spawner roster (weighted) & rewards | Antigravity | COMPLETE | PASSED | Chaser 55 / Swarm 25 / Shooter 15 / Tank 5; score/XP per EnemyData; Swarm group spawn respects new sizing |
| M6-07 | Upgrade pool, HUD, tests & real-main verification | Antigravity | COMPLETE | PASSED | Unlock cards at level 5+; Combined card when both max; HUD mode indicator + Tab display; TestM6 (rework); real Main run per prompt.md |
| M6-08 | User playtest acceptance | User | COMPLETE | USER SIGN-OFF 2026-11-18 | User confirmed "Play test passed nad verified" |

## Completed Milestones (Historical)

### Milestone 5 — XP, Levels, Upgrades, and LOS (COMPLETE — User Sign-Off 2026-11-14)

User confirmed **"M4 playtest passed"**. Milestone 4 (including M4-NAV-01 meteor avoidance, M4-RATE-01 20% faster Basic Laser, and M4-DEATH-01 post-mortem shutdown) is **COMPLETE** with final user sign-off.

Milestone 5 (M5-LOS-01 through M5-06) is fully implemented and verified, including the 120s orb-lifetime check in Test 11 and recorded exit teardown warnings. User playtest passed and M5-07 signed off on 2026-11-14. Milestone 6 rework per M6-08 playtest findings is complete and verified per `prompt.md`; M6-08 user visual playtest passed 2026-11-18.
- `M5-LOS-01` (Line-of-Sight combat rule) is COMPLETE and PASSED (10/10 in TestM5).
- `M5-01` (XP orbs, collection, level thresholds and overflow) is COMPLETE and PASSED (Tests 11-13 in TestM5; canonical 10 XP orb drop, >2400px far-despawn, and >=120s lifetime bound verified).
- `M5-02` (Three valid upgrade choices, pause freeze, and upgrade application) is COMPLETE and PASSED (Tests 14-17 in TestM5; exact intervals and percentages reconciled).
- `M5-03` (GameplayHUD level/XP progress & 3-card upgrade selection panel) is COMPLETE and PASSED (Tests 18-19; user playtest passed 2026-11-14).
- `M5-04` (Automated M5 suite 20/20 passed across 3 repetitions; M1–M4 regressions 100% passed) is COMPLETE and PASSED.
- `M5-05` (Real Main.tscn sustained runtime verification via run_game.bat) is COMPLETE and PASSED (35.0s run: 26 kills, 200.5m dist, 5 level-ups reaching Lv6, 5 upgrades chosen and applied with exact effects logged; user playtest passed 2026-11-14).
- `M5-06` (Documentation, unused-file audit/cleanup, final evidence report) is COMPLETE and PASSED (all review items resolved, manifest: "none", docs synchronized).
- `M5-07` (User playtest acceptance) is COMPLETE — user confirmed "M5 playtest passed" on 2026-11-14.

| ID | Task | Owner | Status | Verification | Notes |
|---|---|---|---|---|---|
| M5-LOS-01 | Add world-obstacle line-of-sight rule to auto-targeting and firing | Antigravity | COMPLETE | PASSED (Automated TestM5 10/10 passed 100%; real Main.tscn sustained run verified) | Blocked enemy: no new shots; clear farther enemy targeted; edge clearance corridor (6.0px); recheck at fire moment |
| M5-01 | XP orbs, collection, level thresholds, overflow & lifecycle | Antigravity | COMPLETE | PASSED (TestM5 Tests 11-13 passed 100%) | Run-scoped progression; green glowing orbs; canonical 10 XP; single collection; uncollected distant orb (>2400px) and aged orb (>=120s) despawn lifecycle verified |
| M5-02 | Three valid upgrade choices and pause/application flow | Antigravity | COMPLETE | PASSED (TestM5 Tests 14-17 passed 100%) | Basic Laser Lv2-5 (exact rates: 1.50, 2.00, 2.50 shots/s; dual-bolt LOS verified), move speed (+30), max HP (+25); pause freeze; sequential queued choices |
| M5-03 | GameplayHUD XP/level/upgrade integration | Antigravity | COMPLETE | PASSED (TestM5 Tests 18-19 passed 100%; user playtest passed 2026-11-14) | Level label, XP bar, 3-card upgrade selection cards (keys 1/2/3 and click) wired via signals; layout reviewed in user playtest |
| M5-04 | Automated M5 tests and M1–M4 regressions | Antigravity | COMPLETE | PASSED (TestM5 20/20 passed 100% across 3 repetitions; TestM1-M4 100% passed) | Full automated behavior coverage across all milestones |
| M5-05 | Real Main.tscn runtime and visual verification | Antigravity; user visual check | COMPLETE | PASSED (run_game.bat 35.0s run: 26 kills, 200.5m dist, 5 level-ups to Lv6, 5 upgrades chosen and applied; user playtest passed 2026-11-14) | Real Main.tscn execution verified spawning, combat, score, XP pickup, level-ups, upgrade selection, and stat/weapon scaling |
| M5-06 | Documentation, unused-file audit/cleanup, final evidence report | Antigravity | COMPLETE (docs normalized by Codex monitoring pass) | PASSED (All 7 review items resolved; manifest: none) | PROCESS_STATUS, MASTER_CONTEXT, ARCHITECTURE, GAME_DESIGN, PROJECT_STATUS, TESTING, CHANGELOG, ANTIGRAVITY_M5_TASK |
| M5-07 | User acceptance | User | COMPLETE | USER SIGN-OFF 2026-11-14 | User confirmed "M5 playtest passed" |

## Completed Milestones (Historical)

### Milestone 4 — Enemy Spawning + Score (COMPLETE — User Sign-Off Confirmed)
User confirmed "M4 playtest passed". All M4 deliverables, including M4-NAV-01 (meteor obstacle avoidance) and M4-RATE-01 (20% faster Basic Laser), are accepted and complete. Automated regression tests (TestM4 15/15) pass 100%.

| ID | Task | Owner | Status | Dependencies | Verification | Blocker | Notes |
|---|---|---|---|---|---|---|---|
| M4-01 | Inspect dependencies and confirm run architecture | Antigravity | COMPLETE | FACE-01 | PASSED | None | Confirmed run architecture, camera smoothing, chunk integration, collision layers |
| M4-02 | Configure Chaser score and spawning/scoring values | Antigravity | COMPLETE | M4-01 | PASSED | None | Created ChaserData.tres (score 20, HP 40, spd 105, dmg 10), wired in Chaser.gd and Chaser.tscn |
| M4-03 | Implement timed camera-safe upper-sector spawner | Antigravity | COMPLETE | M4-02 | PASSED | None | EnemySpawnManager (1.2s cadence, upper 140° arc, safe rect exit, collision test, unverifiable safety rejection) |
| M4-04 | Bound enemy population and handle death/despawn tracking | Antigravity | COMPLETE | M4-03 | PASSED | None | 25 max active cap, despawn at 2400px with no score/rewards, clean external removal tracking |
| M4-05 | Implement survival, kill, and cumulative distance score | Antigravity | COMPLETE | M4-02 | PASSED | None | ScoreManager (5 pts/s survival, 20 pts/kill, 1 pt/5m distance, fractional math, bounded bookkeeping via tree_exited) |
| M4-06 | Wire production World, death/pause freeze, gameplay HUD | Antigravity | COMPLETE | M4-04, M4-05 | PASSED | None | World.tscn & World.gd wired to managers; death freeze & pause freeze verified; preset test Chasers removed |
| M4-07 | Focused automated checks and M1/M2/M3 regressions | Antigravity | COMPLETE | M4-06 | PASSED | None | TestM4 (13/13 checks passed: real cadence, cap, bounded retries, arc, negative coords, L1/L2/L3 collisions, bookkeeping, HUD, death weapon shutdown); M1-M3 100% passed |
| M4-08 | Real main-scene runtime and visual verification | Antigravity; user visual check | COMPLETE (Superseded by user "M4 playtest passed" sign-off 2026-10-11) | M4-07 | PASSED (headless 2400 frames: 15.0s survival, 175 score, 5 kills, 7 enemies; user playtest confirmed complete) | None | Main-scene continuous procedural spawning and auto-combat kills verified; user confirmed "M4 playtest passed" on 2026-10-11. |
| M4-09 | Synchronize docs and submit implementation report | Antigravity | COMPLETE | M4-08 | PASSED | None | PROCESS_STATUS, MASTER_CONTEXT, CHANGELOG, TESTING, ARCHITECTURE, GAME_DESIGN updated |
| M4-10 | Codex review and milestone acceptance | Codex | COMPLETE (Superseded: user confirmed "M4 playtest passed" 2026-10-11) | M4-09 | TESTM4 PASSED (15/15); USER ACCEPTANCE SIGNED OFF | None | M4 accepted complete following user visual playtest sign-off on 2026-10-11. Milestone 5 is now the active phase. |

## Current follow-up handoff (2026-09-26)

| ID | Process / Task | Owner | Status | Dependencies | Verification | Blocker | Notes / Next Action |
|---|---|---|---|---|---|---|---|
| FACE-01 | Return player Visual to upward facing when no valid combat target exists | Antigravity; Codex review | COMPLETE | M3-R03 | PASSED — code review, automated checks, user visual verification | None | All 10 updated TestM3 checks passed independently. Main startup passed. User confirmed main-scene visual behavior on 2026-09-26. Exit cleanup warnings/errors remain a separate unresolved observation; cause unconfirmed. |

The milestone history below is preserved. FACE-01 is complete as of 2026-09-26, with Codex review, automated checks, and user-confirmed main-scene visual verification. See ANTIGRAVITY_TASK.md acceptance closure.

Last Updated: 2026-11-27T00:00:00+05:30
Current Milestone: Milestone 10 COMPLETE (user sign-off 2026-11-27). Milestones 0 through 10 COMPLETE; no Milestone 11 authorized.
Main Agent: Main Development Agent

## Milestone 0 – Project Foundation

| ID    | Process / Task                              | Owner         | Status   | Dependencies | Verification | Blocker | Notes                                                   |
|-------|---------------------------------------------|---------------|----------|--------------|--------------|---------|----------------------------------------------------------|
| M0-01 | Inspect repository                          | Main          | COMPLETE | None         | PASSED       | None    | Empty Scenes/, SpaceShooterRedux assets present          |
| M0-02 | Architecture specialist review              | @architecture | COMPLETE | M0-01        | PASSED       | None    | Component/signal pattern approved                        |
| M0-03 | Create folder structure                     | Main          | COMPLETE | M0-02        | PASSED       | None    | docs/, scripts/managers/, Scenes/main/, Scenes/world/    |
| M0-04 | Create documentation files                  | Main          | COMPLETE | M0-03        | PASSED       | None    | GAME_DESIGN, ARCHITECTURE, DEVELOPMENT_PLAN created      |
| M0-05 | Configure project.godot (inputs, autoloads) | Main          | COMPLETE | M0-04        | FAILED       | None    | Input syntax wrong; duplicate rendering line — fixed M1  |
| M0-06 | Create GameManager & SaveManager scripts    | Main          | COMPLETE | M0-05        | PASSED       | None    | Minimal stubs working                                    |
| M0-07 | Create minimal startup scenes               | Main          | COMPLETE | M0-06        | FAILED       | None    | Scenes have format/reference issues — fixed in M1 pre-flight |
| M0-08 | Verification (run project)                  | QA            | COMPLETE | M0-07        | FAILED       | None    | project.godot corrupt; scenes broken — fixed M1          |
| M0-09 | QA Review                                   | QA            | COMPLETE | M0-08        | PASSED       | None    | Defects logged, fixed in M1 pre-flight                   |
| M0-10 | Update PROJECT_STATUS and CHANGELOG         | Main          | COMPLETE | M0-09        | PASSED       | None    | Done                                                     |

## Milestone 1 – Player Prototype

| ID    | Process / Task                                     | Owner   | Status      | Dependencies     | Verification | Blocker | Notes                                                  |
|-------|----------------------------------------------------|---------|-------------|------------------|--------------|---------|--------------------------------------------------------|
| M1-00 | Pre-flight: Fix M0 broken files                    | Main    | COMPLETE    | M0               | PASSED       | None    | project.godot, scenes fixed                            |
| M1-01 | Inspect current project                            | Main    | COMPLETE    | M0               | PASSED       | None    | Defects found and all fixed                            |
| M1-02 | Architecture review (player)                       | @arch   | COMPLETE    | M1-01            | PASSED       | None    | Node hierarchy, collision layers, signals approved     |
| M1-03 | Create HealthComponent.gd                          | @player | COMPLETE    | M1-02            | PASSED       | None    | Implementation and manual runtime verification complete  |
| M1-04 | Create Player.gd (movement, damage, invuln, death) | @player | COMPLETE    | M1-03            | PASSED       | None    | Movement, damage, invulnerability, and death verified in runtime |
| M1-05 | Create Player.tscn                                 | @player | COMPLETE    | M1-04            | PASSED       | None    | Player scene verified in runtime                         |
| M1-06 | Create TestObstacle.tscn                           | @player | COMPLETE    | M1-02            | PASSED       | None    | Test obstacle verified in runtime                        |
| M1-07 | Update PlaceholderWorld.tscn                       | Main    | COMPLETE    | M1-05, M1-06     | PASSED       | None    | Placeholder world verified in runtime                    |
| M1-08 | Fix and finalize project.godot                     | Main    | COMPLETE    | M1-00            | PASSED       | None    | Input map, startup scene, autoloads correct            |
| M1-09 | Runtime verification                               | Main    | COMPLETE    | M1-07, M1-08     | PASSED       | None    | Automated harness PASSED; user manual testing completed and confirmed working |
| M1-10 | QA review                                         | @qa     | COMPLETE    | M1-09            | PASSED       | None    | QA review completed and signed off following user verification |
| M1-11 | Update all documentation                           | Main    | COMPLETE    | M1-10            | PASSED       | None    | Synchronized docs (ARCHITECTURE, TESTING, CHANGELOG, PROJECT_STATUS) |
| M1-12 | Inspect SpaceShooterRedux assets                   | Main/@arch   | COMPLETE    | M1-11            | PASSED       | None    | Selected playerShip1_green, meteorBrown_big1, darkPurple bg, sfx_shieldDown, sfx_lose |
| M1-13 | Replace player placeholder with green ship         | @player      | COMPLETE    | M1-12            | PASSED       | None    | Integrated playerShip1_green.png sprite & fitted circle collision shape |
| M1-14 | Replace obstacle placeholder visual                | @player      | COMPLETE    | M1-12            | PASSED       | None    | Integrated meteorBrown_big1.png sprite & matching circle collision shape |
| M1-15 | Add minimal audio feedback                         | Main/@player | COMPLETE    | M1-12            | PASSED       | None    | Integrated sfx_shieldDown.ogg (damage) and sfx_lose.ogg (death) via AudioStreamPlayer2D |
| M1-16 | Improve visual feedback/readability                | @player      | COMPLETE    | M1-13, M1-14     | PASSED       | None    | Added on-screen TestUI CanvasLayer (live HP, status, controls), hit flash, invuln blink |
| M1-17 | Runtime verification after asset integration       | Main         | COMPLETE    | M1-13..M1-16     | PASSED       | None    | Automated test harness (TestM1.tscn) PASSED 100%; D3D12 and GL Compatibility launch verified |
| M1-18 | QA review for clarity and asset usage              | @qa          | COMPLETE    | M1-17            | PASSED       | None    | QA confirmed: proper assets used, green ship, clear contrast, audio works, 0 defects |
| M1-19 | Final documentation sync                           | Main         | COMPLETE    | M1-18            | PASSED       | None    | ARCHITECTURE, TESTING, CHANGELOG, PROJECT_STATUS, PROCESS_STATUS all updated |

## Milestone 2 – Infinite World

| ID    | Process / Task                              | Owner     | Status   | Dependencies          | Verification | Blocker | Notes                                                    |
|-------|---------------------------------------------|-----------|----------|-----------------------|--------------|---------|----------------------------------------------------------|
| M2-01 | Inspect current world architecture          | Main      | COMPLETE | M1                    | PASSED       | None    | Inspected project, confirmed M1 player foundation & TestM1 pass |
| M2-02 | Infinite-world architecture review          | @arch     | COMPLETE | M2-01                 | PASSED       | None    | ChunkManager, isolated Chunk hierarchy, seed hashing approved |
| M2-03 | Implement ChunkManager                      | @world    | COMPLETE | M2-02                 | PASSED       | None    | Implemented scripts/world/ChunkManager.gd with dictionary tracking |
| M2-04 | Implement reusable Chunk scene              | @world    | COMPLETE | M2-02                 | PASSED       | None    | Implemented Scenes/world/Chunk.tscn & Chunk.gd           |
| M2-05 | Implement deterministic chunk coordinates   | @world    | COMPLETE | M2-03                 | PASSED       | None    | WorldConfig.gd floori negative math mathematically exact |
| M2-06 | Implement chunk loading                     | @world    | COMPLETE | M2-03, M2-04          | PASSED       | None    | 5x5 (25 chunks) load radius around target                |
| M2-07 | Implement chunk unloading                   | @world    | COMPLETE | M2-06                 | PASSED       | None    | Hysteresis radius 3 (>3 chunks away queue_free cleanly)   |
| M2-08 | Implement environment generation            | @world    | COMPLETE | M2-04                 | PASSED       | None    | Seamless darkPurple.png tiling + Vector3i hash determinism |
| M2-09 | Implement obstacle placement & validation   | @world    | COMPLETE | M2-08                 | PASSED       | None    | 6 meteor variants, safe 250px player zone, min spacing   |
| M2-10 | Implement distance tracking                 | @world    | COMPLETE | M2-03                 | PASSED       | None    | Cumulative delta distance, 50 px/m, signal + API exposed |
| M2-11 | Long-distance runtime test                  | Main      | COMPLETE | M2-06..M2-10          | PASSED       | None    | 50 chunk transitions verified in TestM2 (deep negative + return) |
| M2-12 | Performance/memory test                     | Main/@qa  | COMPLETE | M2-11                 | PASSED       | None    | Active chunk count strictly bounded in [25..49]          |
| M2-13 | QA architecture/runtime review              | @qa       | COMPLETE | M2-12                 | PASSED       | None    | 0 Critical/High defects; M1 regression suite 100% passed |
| M2-14 | Documentation sync                          | Main      | COMPLETE | M2-13                 | PASSED       | None    | ARCHITECTURE, TESTING, CHANGELOG, PROJECT_STATUS, PROCESS_STATUS synced |

## Infrastructure – Antigravity Run & Debug Integration

| ID     | Process / Task                              | Owner | Status   | Dependencies   | Verification | Blocker | Notes                                                    |
|--------|---------------------------------------------|-------|----------|----------------|--------------|---------|----------------------------------------------------------|
| INF-01 | Inspect Antigravity IDE & Godot environment | Main  | COMPLETE | M2             | PASSED       | None    | Discovered console/GUI binaries & Main scene entry point |
| INF-02 | Verify and confirm project main scene       | Main  | COMPLETE | INF-01         | PASSED       | None    | Confirmed res://Scenes/main/Main.tscn in project.godot   |
| INF-03 | Configure .vscode/tasks.json & launch.json  | Main  | COMPLETE | INF-02         | PASSED       | None    | Configured Run, Debug, Debug+Collisions, Compatibility   |
| INF-04 | Create root launch scripts (.bat)           | Main  | COMPLETE | INF-02         | PASSED       | None    | run_game, debug_game, debug_game_collisions, etc.        |
| INF-05 | Create workspace Agent verification rule    | Main  | COMPLETE | INF-03         | PASSED       | None    | .agents/rules/runtime_verification.md & AGENTS.md        |
| INF-06 | Create workspace run-game skill             | Main  | COMPLETE | INF-05         | PASSED       | None    | .agents/skills/run-game/SKILL.md created                 |
| INF-07 | Runtime verification of all launch profiles | Main  | COMPLETE | INF-03..INF-06 | PASSED       | None    | All 4 launch modes verified running real Main scene      |
| INF-08 | Documentation sync (TESTING, ARCHITECTURE)  | Main  | COMPLETE | INF-07         | PASSED       | None    | TESTING.md, ARCHITECTURE.md, PROCESS_STATUS updated      |
 
## Milestone 3 – Chaser + Basic Laser

| ID    | Process / Task                   | Owner          | Status   | Dependencies | Verification | Blocker | Notes / Next Action                         |
|-------|----------------------------------|----------------|----------|--------------|--------------|---------|---------------------------------------------|
| M3-01 | Inspect combat dependencies      | Main           | COMPLETE | M2, INF      | PASSED       | None    | Inspected project, verified M1/M2 baseline, launch scripts working |
| M3-02 | Combat architecture review       | @arch          | COMPLETE | M3-01        | PASSED       | None    | EnemyBase, targeting, weapons, collision layers reviewed & approved |
| M3-03 | Create EnemyBase architecture    | @enemy         | COMPLETE | M3-02        | PASSED       | None    | Implemented EnemyBase.gd, EnemyData.gd, EnemyBase.tscn |
| M3-04 | Create Chaser enemy              | @enemy         | COMPLETE | M3-03        | PASSED       | None    | Implemented Chaser.gd and Chaser.tscn (enemyRed1 sprite, 105 px/s, 10 contact damage) |
| M3-05 | Create targeting system          | @combat        | COMPLETE | M3-02        | PASSED       | None    | Implemented TargetingSystem.gd; verified nearest target selection within range in TestM3 |
| M3-06 | Create Basic Laser weapon        | @combat        | COMPLETE | M3-05        | PASSED       | None    | Implemented BasicLaser.gd & BasicLaser.tscn; configurable WeaponData, 0.8s interval, 520px range |
| M3-07 | Create projectile system         | @combat        | COMPLETE | M3-06        | PASSED       | None    | Implemented PlayerProjectile.tscn & PlayerProjectile.gd; 700 px/s straight, capsule collider, max range cleanup |
| M3-08 | Integrate damage / enemy death   | @enemy/@combat | COMPLETE | M3-03, M3-07 | PASSED       | None    | Two-hit damage (40->20->0 HP), single guarded enemy_died emission, deferred cleanup |
| M3-09 | Integrate combat into main scene | Main           | COMPLETE | M3-04..M3-08 | PASSED       | None    | World.tscn Entities/Enemies & Projectiles containers, 3 controlled test Chasers, Player WeaponController |
| M3-10 | Runtime combat verification      | Main           | COMPLETE | M3-09        | PASSED       | None    | Real Main.tscn launched via run_game.bat & Antigravity Run Main Game; combat loop fully verified |
| M3-11 | Regression testing               | Main/@qa       | COMPLETE | M3-10        | PASSED       | None    | TestM1 (Player) and TestM2 (Infinite World) suites re-verified at 100% pass rate |
| M3-12 | QA review                        | @qa            | COMPLETE | M3-11        | PASSED       | None    | All criteria met; 0 Critical/High defects; decoupled architecture, clean signal flows |
| M3-13 | Documentation sync               | Main           | COMPLETE | M3-12        | PASSED       | None    | ARCHITECTURE, TESTING, CHANGELOG, PROJECT_STATUS, PROCESS_STATUS all updated |

## Milestone 3 Refinement – Combat Polish (Spawn Arc, Facing, Scale)

| ID     | Process / Task                          | Owner    | Status      | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|-------------|--------------|--------------|---------|---------------------------------------------------------------|
| M3-R01 | Review spawn/facing/scale changes       | @arch    | COMPLETE | M3-13        | PASSED       | None    | 140° top arc (-PI/2), visual +PI/2 offset, 0.7 scale reviewed |
| M3-R02 | Implement 140° top spawn arc            | @combat  | COMPLETE | M3-R01       | PASSED       | None    | Implemented SpawnArcHelper.gd and World.gd; verified in TestM3 |
| M3-R03 | Implement player target-facing          | @combat  | COMPLETE | M3-R01       | PASSED       | None    | Rotated Player.visual (+PI/2 offset) toward weapon target; verified in TestM3 |
| M3-R04 | Reduce Chaser visual/collision size     | @enemy   | COMPLETE | M3-R01       | PASSED       | None    | Scaled Visual to 0.7, colliders to 22.4/23.8 px; verified in TestM3 |
| M3-R05 | Runtime verification                    | Main     | COMPLETE | M3-R02..R04  | PASSED       | None    | Verified main scene runtime: top pursuit, facing, 70% scale, damage |
| M3-R06 | QA/regression review                    | @qa      | COMPLETE | M3-R05       | PASSED       | None    | TestM1, TestM2, TestM3 all passing 100%; 0 regressions        |
| M3-R07 | Documentation sync                      | Main     | COMPLETE | M3-R06       | PASSED       | None    | ARCHITECTURE, TESTING, CHANGELOG, PROCESS_STATUS all synced   |

## Milestone 4 – Enemy Spawner & Scoring Loop

| ID     | Process / Task                          | Owner    | Status   | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|----------|--------------|--------------|---------|---------------------------------------------------------------|
| M4-01  | Enemy Spawner implementation            | Main     | COMPLETE | M3           | PASSED       | None    | 1.2s cadence, 3-enemy cap, 140° arc, safe spawn selection     |
| M4-02  | Score Manager & Distance integration    | Main     | COMPLETE | M4-01        | PASSED       | None    | 20 pts/kill, 1 pt/5m, strictly non-negative, pause frozen     |
| M4-03  | Gameplay HUD integration                | Main     | COMPLETE | M4-02        | PASSED       | None    | Live score, distance, kills, run time display                 |
| M4-04  | M4-NAV-01 Chaser obstacle routing       | Main     | COMPLETE | M4-01        | PASSED       | None    | Raycast whiskers + tangential obstacle avoidance              |
| M4-05  | M4-RATE-01 Basic Laser cadence          | Main     | COMPLETE | M3-06        | PASSED       | None    | 1.50 shots/s (0.667s interval), +20% cadence increase         |
| M4-06  | Automated test harness (TestM4.tscn)    | Main     | COMPLETE | M4-01..M4-05 | PASSED       | None    | 15/15 tests passing 100%                                      |

## Milestone 5 – Line of Sight & Upgrades

| ID     | Process / Task                          | Owner    | Status   | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|----------|--------------|--------------|---------|---------------------------------------------------------------|
| M5-LOS | M5-LOS-01 Obstacle raycast occlusion    | Main     | COMPLETE | M4           | PASSED       | None    | Layer 1 raycast occlusion check; blocks fire behind meteors   |
| M5-01  | XP Drop & Collection Loop               | Main     | COMPLETE | M5-LOS       | PASSED       | None    | XPOrb.tscn, 10 XP per Chaser, single-collection guard         |
| M5-02  | ProgressionManager & Stat Upgrades      | Main     | COMPLETE | M5-01        | PASSED       | None    | Threshold formula 20+10*(L-1)^1.25, overflow preserved        |
| M5-03  | Pause Precedence & Death Priority       | Main     | COMPLETE | M5-02        | PASSED       | None    | Tree pause on level-up; player death unpauses & dismisses UI  |
| M5-04  | GameplayHUD Level & XP Synchronization  | Main     | COMPLETE | M5-03        | PASSED       | None    | Dynamic level badge, animated XP bar, 3-card modal UI         |
| M5-05  | Automated test harness (TestM5.tscn)    | Main     | COMPLETE | M5-01..M5-04 | PASSED       | None    | 20/20 tests passing 100%                                      |
| M5-06  | Documentation sync                      | Main     | COMPLETE | M5-05        | PASSED       | None    | All status docs synchronized                                  |

## Milestone 6 – Full V1 Combat (Separated Levels Rework)

| ID     | Process / Task                          | Owner    | Status      | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|-------------|--------------|--------------|---------|---------------------------------------------------------------|
| M6-01  | New Enemy Types (Swarm, Tank, Shooter)  | Main     | COMPLETE    | M5           | PASSED       | None    | Swarm (15 HP), Tank (160 HP), Shooter (50 HP, ranged bolt)    |
| M6-02  | Swarm Group Scaling & Overlap Guard     | Main     | COMPLETE    | M6-01        | PASSED       | None    | Group size 3 + floor((L-1)/5), capped at 10; 28px min spacing |
| M6-03  | Separated Levels & 2.5% Compounding     | Main     | COMPLETE    | M5-02        | PASSED       | None    | Attack, HP, Speed scale by (1.025)^(L-1); Basic has no cards  |
| M6-04  | Mode-Based Weapons (Rapid, Spread, Tab) | Main     | COMPLETE    | M6-03        | PASSED       | None    | Rapid & Spread unlock at Lv5+ (1..7); <Tab> cycles; Basic rm  |
| M6-05  | Combined Mode with 50% Attack Reduction | Main     | COMPLETE    | M6-04        | PASSED       | None    | Unlocks when both Rapid & Spread at Lv7; 50% dmg reduction    |
| M6-06  | One XP Orb Per Enemy Death & Scoring    | Main     | COMPLETE    | M6-01        | PASSED       | None    | Drops 1 orb on death: Swarm 5, Chaser 10, Shooter 15, Tank 25 |
| M6-07  | Automated test harness (TestM6.tscn)    | Main     | COMPLETE    | M6-01..M6-06 | PASSED       | None    | 23/23 tests passing 100% across runs (including Test 23 M9 Rework) |
| M6-08  | User Visual & Interactive Playtest      | User     | COMPLETE    | M6-07        | PASSED       | None    | User sign-off 2026-11-18 |

## Milestone 7 – Dynamic Difficulty & Power-Ups

| ID     | Process / Task                          | Owner    | Status      | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|-------------|--------------|--------------|---------|---------------------------------------------------------------|
| M7-01  | DifficultyManager & 45s Stepping        | Main     | COMPLETE    | M6           | PASSED       | None    | Steps every 45s; enemy HP +10%, speed +5%, contact dmg +5%     |
| M7-02  | Spawn Cadence Flooring & Dynamic Weights| Main     | COMPLETE    | M7-01        | PASSED       | None    | Cadence scales to 0.60s floor; cap +5 per step (max 45); weights table |
| M7-03  | Power-Up Entity & Collectibles          | Main     | COMPLETE    | M7-01        | PASSED       | None    | Shield, Health, Double Score, Speed Boost (Layer 6, Mask 2)   |
| M7-04  | Shield Contact & Projectile Absorption  | Main     | COMPLETE    | M7-03        | PASSED       | None    | Absorbs 1 hit (contact or projectile) then breaks; refreshes  |
| M7-05  | Health, Double Score & Speed Boost      | Main     | COMPLETE    | M7-03        | PASSED       | None    | Health +25 HP; Double Score 2x for 15s; Speed Boost +30% 10s   |
| M7-06  | Power-Up Despawn & Drop Roll Integration| Main     | COMPLETE    | M7-03        | PASSED       | None    | 12s uncollected / >2400px despawn; 8% base drop + type bonus   |
| M7-07  | Automated test harness (TestM7.tscn)    | Main     | COMPLETE    | M7-01..M7-06 | PASSED       | None    | 20/20 tests passing 100% across 3 consecutive runs            |
| M7-08  | User Visual & Interactive Playtest      | User     | COMPLETE    | M7-07        | PASSED       | None    | User sign-off 2026-11-18                                      |

## Milestone 8 – Boss Encounter System

| ID     | Process / Task                          | Owner    | Status      | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|-------------|--------------|--------------|---------|---------------------------------------------------------------|
| M8-01  | Boss Entity & Behavior State Machine    | Main     | COMPLETE    | M7           | PASSED       | None    | 1500 base HP, 70 pursuit, 0.8s telegraph, 400 charge (0.6s)   |
| M8-02  | Boss Radial Attack & Meteor Occlusion   | Main     | COMPLETE    | M8-01        | PASSED       | None    | 12 projectiles every 4.0s (10 dmg, 180 px/s), blocked by Layer 1 |
| M8-03  | Boss Encounter Manager & Milestone Diff | Main     | COMPLETE    | M8-01        | PASSED       | None    | Spawns at Diff 5 (180s), Diff 10, etc.; single active boss rule|
| M8-04  | Milestone Queuing & 2.0s Grace Period   | Main     | COMPLETE    | M8-03        | PASSED       | None    | Queues milestones during fight; spawns after 2.0s post-defeat  |
| M8-05  | Boss HUD & Difficulty Concealment       | Main     | COMPLETE    | M8-03        | PASSED       | None    | Top-center red Boss HP bar; difficulty strictly hidden        |
| M8-06  | Boss Rewards (500 pts, 250 XP, 4 PU Ring)| Main    | COMPLETE    | M8-01        | PASSED       | None    | Drops 250 XP orb + ring of 4 power-up types around death pos  |
| M8-07  | Automated test harness (TestM8.tscn)    | Main     | COMPLETE    | M8-01..M8-06 | PASSED       | None    | 20/20 tests passing 100% across 3 consecutive runs            |
| M8-08  | User Visual & Interactive Playtest      | User     | COMPLETE    | M8-07        | PASSED       | None    | User sign-off 2026-11-18                                      |

## Milestone 9 – Complete Run Lifecycle & Balance Rework

| ID     | Process / Task                          | Owner    | Status      | Dependencies | Verification | Blocker | Notes / Next Action                                           |
|--------|-----------------------------------------|----------|-------------|--------------|--------------|---------|---------------------------------------------------------------|
| M9-01  | Canonical Main Scene & Lifecycle State  | Main     | COMPLETE    | M8           | PASSED       | None    | Main.tscn hosts MainMenu, Pause, GameOver, Settings, HighScore |
| M9-02  | Main Menu Overlay & SPACE-SHOOTER!!     | Main     | COMPLETE    | M9-01        | PASSED       | None    | Exact title SPACE-SHOOTER!!; Play, High Score, Settings, Quit |
| M9-03  | Translucent Pause Overlay               | Main     | COMPLETE    | M9-01        | PASSED       | None    | ESC triggers pause; Continue, Restart, Settings, Endgame, Quit |
| M9-04  | Death Beat & Game Over Stats Panel      | Main     | COMPLETE    | M9-01        | PASSED       | None    | 1.0s beat; prompt -> stats (score, time, kills, distance, star)|
| M9-05  | SaveManager & Atomic Persistence        | Main     | COMPLETE    | M9-01        | PASSED       | None    | user://save.json atomic write, corrupt safe, tie rule, reload |
| M9-06  | Settings & High Score Overlays          | Main     | COMPLETE    | M9-05        | PASSED       | None    | Volume sliders, fullscreen toggle, persistent high score view |
| M9-07  | Automated test harness (TestM9.tscn)    | Main     | COMPLETE    | M9-01..M9-06 | PASSED       | None    | 22/22 tests passing 100% across 3 consecutive runs            |
| M9-08  | Real Main-Scene Lifecycle Verification  | Main     | COMPLETE    | M9-07        | PASSED       | None    | run_game.bat --lifecycle-demo and --relaunch-demo passed 100% |
| M9-R1  | Upgrade Cards Ability Level Only (LV x/y)| Main    | COMPLETE    | M9-08        | PASSED       | None    | Cards show `LV x/y` or `SPECIAL`; player level isolated to HUD|
| M9-R2  | Rapid Laser Rebase (15.0..27.0)         | Main     | COMPLETE    | M9-08        | PASSED       | None    | Rapid starts at 15.0 dmg (+2/lvl to 27.0); data file updated  |
| M9-R3  | +5% Ability Stack Compounding           | Main     | COMPLETE    | M9-R2        | PASSED       | None    | 1.05^(ability_lvl - 1) compounded on top of table damage      |
| M9-R4  | Combined Mode 60% Component Factor      | Main     | COMPLETE    | M9-R3        | PASSED       | None    | Component factor changed from 0.50 to 0.60 (40% reduction)   |
| M9-R5  | Basic Laser Permanent Conversion        | Main     | COMPLETE    | M9-R1..R4    | PASSED       | None    | Basic explicitly converted into chosen ability for the run    |
| M9-R6  | Stat Tracks 0-Based (First Card LV 1/4) | Main     | COMPLETE    | M9-R5        | PASSED       | None    | speed_level & max_health_level init/reset to 0; first card LV 1/4, 4 stacks reach LV 4/4 and leave pool |
| M9-09  | Consolidated Verification & Completion  | Main     | COMPLETE    | M9-R1..M9-R6 | PASSED       | None    | R1–R6 verified (TestM1-M9 100%, run_game.bat rework demo); Milestone 9 COMPLETE |
