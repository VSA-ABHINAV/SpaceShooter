# M7 Prompt — Antigravity Implementation (Difficulty + Power-ups)

Project root: `D:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter`
Authoritative spec: This `prompt.md` overrides all previous M7 drafts.

Status: COMPLETE - user visual playtest (M7-08) passed 2026-11-18 (M7-01 through M7-07 complete; Milestone 8 COMPLETE with user sign-off 2026-11-18; Milestone 9 authorized for implementation via prompt.md, not started)
Implementation and verification owner: Antigravity
Report monitor: Codex (report-only; does not inspect implementation files or rerun tests)
Final acceptance: user visual playtest (M7-08)

Milestone 6 is COMPLETE with user sign-off (2026-11-18). Preserve all M6 and M5 systems unchanged.

---

## 1. Preserved invariants (do not change)

- Player level and ability level are separate (M6 rework). Player level grows via XP; ability levels grow by stacking cards (max 7).
- Base stats scale 2.5% compounding per player level (attack, max HP, move speed).
- Basic Laser has no ability level; removed permanently once Rapid/Spread chosen.
- Rapid/Spread unlock at player level 5+; Combined at both ability level 7 with 50% attack reduction.
- XP thresholds 20/30/44/59/77/95 with overflow and multi-level queue.
- XP orb: one per enemy death, single-collection guard, far despawn >2400 px, 120 s lifetime.
- LOS combat rule and FACE-01 idle facing.
- Death precedence: all fire/projectiles stop, run stays dead, no post-mortem XP/upgrades.
- Collision layers: World 1, Player 2, Enemies 4, PlayerProjectiles 8, EnemyProjectiles 16, PowerUps 32.
- Chaser/Swarm/Shooter/Tank base stats unchanged (M6 values).
- Spawner cadence 1.2 s, 140° upper arc, 25 active cap, 2400 px despawn (M6 baseline).

---

## 2. Hidden DifficultyManager

| Item | Requirement |
|------|-------------|
| Visibility | **Strictly hidden** — no HUD element, no text, no indicator of any kind |
| Player understanding | Player infers difficulty through Score only (score rises faster as enemies spawn faster and scale up) |
| Internal name | `DifficultyManager` |
| Progression | Every **45 seconds** of survival time: Difficulty 1 → 2 → 3 → 4 → 5 → … |
| Timing | `00:00 → Diff 1`, `00:45 → Diff 2`, `01:30 → Diff 3`, `02:15 → Diff 4`, `03:00 → Diff 5`, … |
| Persistence | Resets on new run; does not persist across deaths |
| Scaling timer | Survival time only (paused during level-up upgrade selection) |

---

## 3. Enemy scaling (per difficulty level)

Multipliers apply to each enemy type's M6 base stats:

| Stat | Difficulty 1 | Scaling per difficulty step |
|------|-------------|------------------------------|
| HP multiplier | 1.00 | ×(1 + 0.10 × (diff - 1)) |
| Speed multiplier | 1.00 | ×(1 + 0.05 × (diff - 1)) |
| Contact damage multiplier | 1.00 | ×(1 + 0.05 × (diff - 1)) |

Example at Difficulty 5: HP ×1.40, Speed ×1.20, Damage ×1.20.

Apply to Chaser, Swarm, Shooter, and Tank using their M6 base values as Difficulty 1 baseline.

---

## 4. Spawn scaling

| Item | Difficulty 1 | Scaling per difficulty step |
|------|-------------|------------------------------|
| Spawn cadence | 1.2 s | ×(1 - 0.08 × (diff - 1)), **min 0.60 s** |
| Active cap | 25 | +5 per difficulty (max 45) |
| Swarm group size | 3 + floor((player_level - 1) / 5), cap 10 | +1 per 2 difficulty levels (separate from player-level scaling) |

Cadence never goes below 0.60 s. Active cap shared across all enemy types.

---

## 5. Enemy weight changes over time

| Difficulty | Chaser | Swarm | Shooter | Tank |
|-----------|--------|-------|---------|------|
| 1 | 30 | 45 | 20 | 5 |
| 2 | 25 | 45 | 22 | 8 |
| 3 | 20 | 45 | 25 | 10 |
| 4 | 15 | 45 | 30 | 10 |
| 5+ | 10 | 45 | 35 | 10 |

Weights always sum to 100. Tank stays rare (max 10). Swarm stays at 45 across all difficulties.

---

## 6. Power-up system

| Power-up | Effect | Duration | Visual |
|----------|--------|----------|--------|
| Shield | Absorbs one hit (contact + projectile) | 10 s | Blue aura |
| Health pickup | Heals 25 HP (clamped to max) | Instant | Green cross |
| Double Score | ×2 kill score and survival score | 15 s | Gold orb |
| Speed Boost | +30% move speed | 10 s | Cyan trail |

### Drop mechanics

| Enemy type | Base drop rate | Bonus |
|-----------|---------------|-------|
| Any enemy | 8% | — |
| Tank | 8% × 1.30 = 10.4% | Health 30% more likely |
| Chaser | 8% × 1.30 = 10.4% | Speed 30% more likely |
| Shooter | 8% × 1.30 = 10.4% | Speed 30% more likely |
| Swarm (each unit in group) | 8% × 1.30 = 10.4% | Shield 30% more likely |

Interpretation: When an eligible enemy dies, roll for its bonus power-up type first. If the bonus roll fails, fall back to the general 8% table across all four types.

### Power-up behavior

- Area2D on Layer 6 (PowerUps), mask 2 (Player), container `Entities/Collectibles`
- Single-collection guard per power-up (like XP orbs)
- Despawn after **12 seconds** if uncollected (changed from 10s)
- Despawn when player >2400 px away
- Only one of each type active at a time; re-picking up same type refreshes duration
- Shield is consumed on first hit (contact or projectile), then removed
- Health, Double Score, Speed Boost expire by timer
- Picking up Shield while already shielded: refreshes timer only (no second hit absorption)

---

## 7. Shield mechanics (detail)

- Player starts each run with no shield
- Shield absorbs **one hit** regardless of source (contact damage from any enemy, or projectile from Shooter)
- On hit: shield breaks, damage negated, shield visual disappears, `sfx_shieldDown.ogg` plays
- If no shield: normal damage processing applies
- Shield does not stack; picking up Shield while already shielded refreshes the 10 s timer

---

## 8. HUD additions

| Element | Display |
|---------|---------|
| Difficulty | **Hidden — no HUD element** |
| Shield | Small shield icon + timer when active |
| Double Score | "2× SCORE" text + timer when active |
| Speed Boost | Speed icon + timer when active |
| Health pickup | No HUD needed (instant effect) |

---

## 9. Death interaction

- All active power-up timers stop on death
- Shield removed on death
- Power-up drops stop after death (spawner paused)
- Death precedence unchanged

---

## 10. Task breakdown

- **M7-01**: Implement `DifficultyManager` — 45s steps, hidden, survival-time based, resets on new run
- **M7-02**: Enemy stat scaling — HP/speed/damage multipliers per difficulty applied to all four types
- **M7-03**: Spawn scaling — cadence decrease (min 0.60s), active cap increase, Swarm group size increase per difficulty
- **M7-04**: Dynamic enemy weights — Chaser 30 / Swarm 45 / Shooter 20 / Tank 5 at Diff 1, shifting per table
- **M7-05**: Power-up system — Shield, Health, Double Score, Speed Boost; Layer 6; single-collection; 12s despawn; >2400px despawn
- **M7-06**: Drop mechanics — 8% base, enemy-type bonuses (Tank Health, Chaser/Swarm/Shooter Speed, Swarm Shield), all ×1.30
- **M7-07**: Shield logic — one-hit absorption for contact + projectile, break on hit, no stack, timer refresh; HUD elements for Shield/Double Score/Speed Boost; death interaction
- **M7-08**: User playtest acceptance (COMPLETE — passed 2026-11-18)

---

## 11. Test plan (TestM7, behavioral)

Target ~20 tests:

1. DifficultyManager increments every 45 s survival time
2. Difficulty hidden from HUD (no UI element)
3. Chaser HP scales ×1.10 at Diff 2 vs Diff 1
4. Enemy speed scales ×1.05 per difficulty step
5. Contact damage scales ×1.05 per difficulty step
6. Spawn cadence decreases with difficulty, floored at 0.60 s
7. Active cap increases +5 per difficulty (max 45)
8. Swarm group size +1 per 2 difficulty levels
9. Enemy weights follow table (Chaser 30 / Swarm 45 / Shooter 20 / Tank 5 at Diff 1)
10. Shield pickup absorbs one contact hit, then breaks
11. Shield absorbs one projectile hit, then breaks
12. Shield does not stack (refresh timer only)
13. Health pickup heals 25 HP clamped to max
14. Double Score doubles kill + survival score for 15 s
15. Speed Boost +30% move speed for 10 s
16. Power-up despawns after 12 s if uncollected
17. Power-up despawns when player >2400 px away
18. Single-collection guard per power-up
19. Difficulty resets on new run
20. Death stops power-up timers and removes shield

Regressions: M1–M6 all pass (100%).

---

## 12. Documentation updates

- `docs/PROCESS_STATUS.md`: M7-01 through M7-08 rows
- `docs/PROJECT_STATUS.md`: v0.9.0, M7 feature section
- `GAME_PROJECT_MASTER_CONTEXT.md`: §4.33 Hidden Difficulty, Milestone 7 status
- `docs/ARCHITECTURE.md`: DifficultyManager, power-up system, drop mechanics
- `docs/GAME_DESIGN.md`: difficulty table, power-up table, drop rates
- `docs/TESTING.md`: TestM7 matrix
- `docs/CHANGELOG.md`: v0.9.0 entry

---

## 13. Definition of done

- M7-01 through M7-07 complete with behavioral evidence; TestM7 and M1–M6 regressions pass
- Real `Main.tscn` run demonstrates difficulty scaling, all four power-ups, shield break, weight shifts
- Docs synchronized; no scope creep into M8
- M7-08 user playtest passes
- Only then mark Milestone 7 COMPLETE

---

Antigravity: implement M7-01 through M7-07 per this spec, then submit one consolidated report. Do not start Milestone 8. Codex monitors the report only.
