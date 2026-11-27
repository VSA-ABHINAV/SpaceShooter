# M8 Prompt — Antigravity Implementation (Boss)

Project root: `D:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter`
Authoritative spec: This `prompt.md` overrides all previous M8 drafts.

Status: COMPLETE - user visual playtest (M8-08) passed 2026-11-18 (M8-01 through M8-07 complete; Milestone 9 AUTHORIZED FOR IMPLEMENTATION - handoff issued in prompt.md; not started)
Implementation and verification owner: Antigravity
Report monitor: Codex (report-only; does not inspect implementation files or rerun tests)
Final acceptance: user visual playtest (M8-08)

Milestone 7 is COMPLETE with user sign-off (2026-11-18). Preserve all M7, M6, and M5 systems unchanged.

---

## 1. Preserved invariants (do not change)

- Player level and ability level are separate; player level via XP, ability level via cards (max 7).
- Base stats scale 2.5% compounding per player level (attack, max HP, move speed).
- Basic Laser has no ability level; removed permanently once Rapid/Spread chosen.
- Rapid/Spread unlock at player level 5+; Combined at both ability level 7 with 50% attack reduction.
- XP thresholds 20/30/44/59/77/95 with overflow and multi-level queue.
- One XP orb per enemy death, single-collection guard, far despawn >2400 px, 120 s lifetime.
- LOS combat rule and FACE-01 idle facing.
- Death precedence: all fire/projectiles stop, run stays dead, no post-mortem XP/upgrades/rewards.
- Collision layers: World 1, Player 2, Enemies 4, PlayerProjectiles 8, EnemyProjectiles 16, PowerUps 32.
- Hidden difficulty: 45 s steps, HP +10%/step, speed +5%/step, damage +5%/step, cadence floor 0.60 s, cap +5/step (max 45), weights Diff1 30/45/20/5 → Diff5+ 10/45/35/10. **Difficulty stays hidden from the HUD.**
- Power-up rules: 8% base drop, ×1.30 type bonuses, 12 s despawn, one of each type active at a time, Shield blocks one contact or projectile hit.
- Spawner cadence 1.2 s baseline, 140° upper arc, 2400 px despawn.
- M7 TestM7 (20/20) and M1–M6 remain the regression baseline.

---

## 2. Boss cadence and encounter state

| Item | Requirement |
|------|-------------|
| Milestones | Every 5 hidden difficulty levels: Diff 5, 10, 15, 20, … |
| First boss | Difficulty 5 = **3:00** survival (180 s) |
| Later bosses | Diff 10 = 6:45, Diff 15 = 10:30, Diff 20 = 14:15 |
| Trigger | Difficulty step crossing a multiple of 5 |
| Concurrency | **Only one boss active at a time** |
| Missed milestone | If a boss milestone is crossed while a boss is alive, **queue it** — do not skip, do not stack two bosses |
| Queue processing | On boss death, start a **2.0 s grace period**, then spawn the next queued boss; process the queue one at a time, in milestone order |
| Boss HP basis | HP is computed from the difficulty of the **milestone that queued it**, not the current difficulty at spawn time |
| Pause | Boss, charge timers, radial timers, and boss projectiles freeze during level-up selection and game pause |
| Reset | New run clears boss, queue, and encounter state |

Example: player reaches Diff 5 at 3:00, kills the boss at 3:30 → no queue. Player reaches Diff 10 at 6:45 during that same fight but kills the boss at 7:10 → a Diff 10 boss spawns at 7:12 (HP computed with difficulty 10).

---

## 3. Boss data and stats

| Stat | Requirement |
|------|-------------|
| Base HP | 1,500 at Diff 5 |
| HP scaling | `round(1500 × (1 + 0.10 × (milestone_difficulty − 5)))` → 2,250 at Diff 10, 3,000 at Diff 15, 3,750 at Diff 20 |
| Pursuit speed | 70 px/s |
| Contact damage | 30 (scaled by the M7 contact-damage multiplier for its milestone difficulty) |
| Charge speed | 400 px/s |
| Charge duration | 0.6 s |
| Charge telegraph | 0.8 s (visible cue before the dash) |
| Attack cycle | ~4.0 s: 3.0 s pursuit → 0.8 s telegraph → 0.6 s charge (charge direction locked at telegraph start) |
| Scale | Sprite `enemyBlack5.png` at **2.2** scale; collider scaled to match |
| Sprite path | `res://SpaceShooterRedux/PNG/Enemies/enemyBlack5.png` |
| Color rule | Boss is an enemy — must remain non-green, visually distinct from the green player ship |
| Despawn | Never despawns; pursues until killed or the player dies |

Boss scaling uses the same DifficultyManager multipliers as other enemies (HP/speed/damage), with the base values above as the Diff 5 reference. Do not double-apply scaling.

---

## 4. Behavior

- **Entry:** spawns above the camera ~900 px from the player, moves into view at pursuit speed, then engages normally. Entry is not a damage window (no contact damage until fully on-screen).
- **Pursuit:** continuously steers toward the player at 70 px/s (strafing corrections allowed).
- **Charge:** at the start of each cycle, telegraph 0.8 s with a clear visual cue (flash / scale pulse / color tint — pick one and keep it consistent), then dash 400 px/s for 0.6 s in the locked direction, then resume pursuit.
- **Charge does not track** after it starts — the player can dodge.
- **World bounds:** boss stays inside the playfield; obstacle avoidance may be light (it is large), but it must not phase through meteors while pursuing.
- **Radial attack:** independent of the charge cycle — fires every 4.0 s while alive and on-screen.
- **Level-up / pause:** all boss behavior and timers freeze.

---

## 5. Radial projectile attack

| Item | Requirement |
|------|-------------|
| Count | **12 projectiles** evenly spaced, full 360° ring |
| Damage | 10 per projectile |
| Speed | 180 px/s |
| Cadence | Every 4.0 s |
| Lifetime | Standard `EnemyProjectile` lifetime / range rules |
| Collision | Reuse `EnemyProjectile` — Layer 16 (EnemyProjectiles), mask 3 |
| Meteor interaction | **Blocked by meteors**, consistent with Shooter projectiles |
| Cap | Shares the existing 40-projectile global cap; oldest freed if exceeded |
| Shield | Boss projectiles are absorbed by an active player Shield (one hit) |
| Death | All boss projectiles stop/clear on boss death and on player death |

---

## 6. Boss HUD

- Top-center horizontal bar, visible **only while a boss is alive**.
- Contents: `BOSS` label, current HP / max HP, thin bar that drains left→right.
- Hide on boss death and on player death.
- Queued boss: bar stays hidden during the 2.0 s grace period, appears when the next boss spawns.
- **Difficulty remains hidden** — never show difficulty, milestone number, or boss count.
- HUD must not overlap existing health / score / XP / power-up indicators.

---

## 7. Rewards and drops

| Reward | Requirement |
|--------|-------------|
| Score | **500** per boss kill |
| XP | **250**, delivered as **one orb** (one-orb-per-enemy rule preserved) |
| Power-ups | Boss drops **all four** types: Shield, Health, Double Score, Speed Boost |
| Drop placement | All four power-ups plus the XP orb spawn at the boss death position, fanned out in a small ring (~60 px radius, 5 evenly spaced points) so all are collectible |
| Existing same-type power-up | If that type is already active in the world, the old one is removed and replaced by the boss drop |
| Exactly-once guard | Boss death awards score, XP, and power-ups exactly once; no duplicate award from a second damage/death signal |
| Double Score | Applies to the boss 500 score like any other kill score |

No power-up random roll is performed for the boss — the four boss drops are guaranteed.

---

## 8. Spawner during boss encounter

- Normal enemy spawn cadence is **halved** (≈50% rate → interval × 2.0) while a boss is alive.
- Enemy weights, difficulty scaling, active cap, and Swarm group rules stay unchanged.
- Normal cadence resumes immediately when the boss dies (or when the encounter ends).
- The boss does not count toward the normal 25/45 active enemy cap.
- During the 2.0 s queued-boss grace period, normal cadence returns to full.

---

## 9. Edge cases

| Case | Expected |
|------|----------|
| Player dies during boss | Boss stops, radial and charge stop, boss projectiles cleared, HUD hides, no post-mortem score/XP/drops, run stays dead |
| Boss dies during level-up UI | Death resolves, rewards queue safely, level-up pause is not broken, game does not unpause incorrectly |
| Boss and normal enemy die same frame | Both award their own rewards; no cross-contamination |
| Queue has more than one milestone | Spawn one at a time, 2.0 s grace between fights, in milestone order |
| Boss milestone crossed exactly on a difficulty step boundary | Trigger once only — no duplicate spawn |
| Run restarts | Boss, queue, HUD state cleared |
| Boss off-screen | Still pursues; radial attack gated to on-screen only (no off-screen bullet spam) |

---

## 10. Data-driven config and scene structure

Required new files (names indicative, keep the existing project conventions):

- `resources/enemies/BossData.tres` — extends the existing enemy data resource with boss fields (or a dedicated `BossData.gd` resource script if cleaner): HP, speed, contact damage, score, XP, sprite, scale, charge speed/duration/telegraph/cycle, radial count/damage/speed/interval.
- `Scenes/enemies/Boss.tscn` — reuses `EnemyBase` health/death/collision wiring, Layer 4, `enemyBlack5.png` at 2.2 scale, scene-declared collision shape.
- `scripts/enemies/Boss.gd` — behavior only (pursuit, charge state machine, radial fire, HUD signal).
- Boss HUD lives inside `Scenes/ui/GameplayHUD.tscn` / `scripts/ui/GameplayHUD.gd`, driven by signals from the boss/encounter manager.
- Encounter tracking (active boss, queue, grace timer, spawn gating) belongs in a manager — either `DifficultyManager` milestone callback + `World.gd` spawn wiring, or a small dedicated `BossEncounterManager`. Prefer the smallest addition that keeps responsibilities clear.

No hardcoded balance numbers in `Boss.gd`; everything comes from the resource.

---

## 11. Task breakdown

- **M8-01** — `BossData` resource, `Boss.tscn`, `Boss.gd` skeleton on `EnemyBase`; Layer 4, non-green `enemyBlack5` sprite at 2.2 scale, death signal wiring, no behavior yet.
- **M8-02** — Encounter manager: Diff-5 milestones, single-active-boss rule, queue + 2.0 s grace + milestone-based HP, new-run reset.
- **M8-03** — Boss behavior: entry, 70 px/s pursuit, 0.8 s telegraph → 400 px/s / 0.6 s charge, ~4 s cycle, obstacle collision without phasing.
- **M8-04** — Radial attack: 12 projectiles / 10 dmg / 180 px/s / every 4 s, meteor blocking, 40-projectile cap, clear on death.
- **M8-05** — Boss HUD bar (label, current/max HP, show/hide rules); difficulty stays hidden.
- **M8-06** — Rewards and spawner changes: 500 score, 250 XP in one orb, all four power-ups in a ring, exactly-once guard, normal spawn cadence ×2 interval during boss.
- **M8-07** — Automated TestM8 (~20 behavioral tests), M1–M7 regression runs, real-main run to Diff 5, documentation sync.
- **M8-08** — User visual playtest acceptance (COMPLETE — passed 2026-11-18).

---

## 12. Test plan (TestM8, behavioral, ~20 tests)

1. Boss does not spawn before Diff 5 (180 s)
2. Boss spawns at Diff 5
3. Only one boss active at a time
4. First boss HP is exactly 1,500
5. Later boss HP follows `1500 × (1 + 0.10 × (milestone − 5))`
6. Boss pursues at 70 px/s
7. Charge telegraph lasts 0.8 s, then dash at 400 px/s for 0.6 s
8. Charge direction is locked at telegraph start (does not home)
9. Radial fires 12 projectiles evenly spaced every 4 s
10. Radial projectiles deal 10 damage and expire on lifetime/range
11. Radial projectiles are blocked by meteors
12. Boss contact deals 30 damage (scaled per milestone difficulty)
13. Boss HUD appears on spawn and hides on death
14. Difficulty remains absent from the HUD during a boss fight
15. Boss awards 500 score and 250 XP exactly once
16. Boss drops all four power-up types plus one XP orb
17. Normal spawn interval doubles during the boss fight and restores after
18. Milestone crossed during a live boss is queued; queued boss spawns after the 2.0 s grace
19. Player death stops boss, clears projectiles, hides HUD, awards nothing
20. Level-up pause freezes boss, charge, and radial timers

Regressions: M1–M7 all pass (100%). TestM7 20/20 must stay green.

---

## 13. Real-main verification

- Run `Scenes/main/Main.tscn` through `run_game.bat`.
- Minimum one sustained run reaching **Diff 5 (3:00)** to demonstrate a boss spawn, boss HUD, charge, radial pattern, and boss kill with rewards.
- If achievable, one run reaching a second milestone (Diff 10 at 6:45) to demonstrate HP scaling and/or queue behavior.
- Capture: duration, kills, score, level reached, bosses spawned/killed, observed behavior list, and verbatim exit lines (including any teardown warnings such as `ObjectDB instances were leaked at exit` / `resources still in use at exit` — do not report these as zero errors).
- Headless/CLI output is process evidence only; visual acceptance is M8-08.

---

## 14. Documentation updates

- `docs/PROCESS_STATUS.md`: M8-01 through M8-08 rows
- `docs/PROJECT_STATUS.md`: v1.0.0, M8 feature section
- `GAME_PROJECT_MASTER_CONTEXT.md`: §4.39 Boss System status, Milestone 8 status block
- `docs/ARCHITECTURE.md`: Boss scene/behavior, encounter manager, radial projectiles, HUD signal
- `docs/GAME_DESIGN.md`: boss stats table, rewards, spawn-rate-during-boss, queue rule
- `docs/TESTING.md`: TestM8 matrix
- `docs/CHANGELOG.md`: v1.0.0 entry

---

## 15. Report requirements (one consolidated report)

Must include:

- Changed files list (new + modified)
- Balance/architecture choices actually implemented (boss HP formula, queue handling, drop ring, spawn gating)
- Test matrix with counts and repetitions
- Real-main evidence with verbatim exit lines
- Observed vs pending items
- Deleted-files manifest or "none"
- No scope creep into Milestone 9

Do not mark Milestone 8 COMPLETE. Implementation + automated verification + real-main evidence can be reported as ready; M8-08 user playtest remains the only acceptance gate.

---

## 16. Definition of done

- M8-01 through M8-07 complete with behavioral evidence
- TestM8 passes and M1–M7 regressions stay at 100%
- Real `Main.tscn` run demonstrates boss spawn at Diff 5, HUD, charge, radial, kill, and rewards
- Docs synchronized; no M9 work started
- M8-08 user visual playtest passes
- Only then mark Milestone 8 COMPLETE

Antigravity: implement M8-01 through M8-07 per this spec, run TestM8 plus the M1–M7 regressions and the real-main run, then submit one consolidated report. Do not start Milestone 9. Codex monitors the report only.
