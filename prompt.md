# Milestone 10 Prompt — Mobile + Polish (Authoritative Implementation Spec)

Project root: `D:\godot\Godot_v4.7.2-stable_win64.exe\Projects\space-shooter`
Status: **COMPLETE 2026-11-27 - M10-01..M10-12 and Rework R1-R3 verified; user playtest passed**
Implementation and verification owner: Antigravity
Report monitor: Codex (report-only)
Acceptance gate: user playtest
Review draft with rationale: `M10_PLAN.md`

Milestone 9 is COMPLETE (M9-R1 through M9-R6 verified; user closure 2026-11-19). Milestone 10 is the final planned milestone. Do not start Milestone 11 (none exists).

---

## 0. Preserved invariants (must not change)

| Area | Rule |
|---|---|
| Combat | Automatic firing; nearest visible target by default, player-click focus override, meteor LOS blocking, FACE-01 idle return upward |
| Progression | Player level vs ability level separation; abilities 1–7; Basic converted on first pick; Tab cycling; Combined at both 7 |
| Difficulty | Hidden on every screen and every new UI element; never printed |
| Lifecycle | Single canonical `Scenes/main/Main.tscn`; menu/pause/death/game-over/settings/high-score flows unchanged |
| Data | Balance values remain in `.tres` resources; no hardcoded gameplay values |
| Colors | Player ship green; enemies never green |
| Save | `user://save.json` atomic, corrupt-safe; existing keys preserved |

---

## 1. Music assets (already sourced — do not re-download)

| File | Track | Author | License |
|---|---|---|---|
| `assets/audio/music/menu_theme.ogg` | Deep Space Array | Tozan | CC0 |
| `assets/audio/music/gameplay_theme.ogg` | Space Music: Out There | kripken | CC0 |

Source/license manifest: `assets/audio/music/LICENSE.txt`. CC0 requires no attribution; keep the manifest.

---

## 2. M10-01 — Virtual joystick + input abstraction

- New touch controls `CanvasLayer` with a left-bottom joystick: base ~140 px, knob ~60 px, deadzone 0.15, input clamped to radius, visible only when a touchscreen is available or `--touch-demo` is passed.
- Multi-touch: movement finger tracked independently from UI/pause taps; release → zero vector.
- Drive the existing `Player.input_override` / `_use_input_override` path. **No duplicate movement implementation.**
- Desktop keyboard/arrow input unchanged; touch and keyboard never fight (touch only overrides while active).
- Joystick respects safe-area insets and never overlaps HUD/pause controls.

**Acceptance:** keyboard movement identical to M9; joystick produces the same normalized vector; releasing stops movement; `--touch-demo` shows controls on a desktop window without a touchscreen.

---

## 3. M10-02 — Touch pause and touch-safe UI

- On-screen pause button (≥48×48 px) on touch devices, top-right safe area, using the existing pause state. ESC remains desktop pause.
- All interactive overlays (main menu, pause, upgrade cards, game over, settings, high score) have ≥44×44 px targets, clear pressed states, and work without hover.
- Upgrade selection, death precedence, and pause blocking rules stay exactly as M9.

**Acceptance:** a touch-only session can start, move, pause, resume, pick upgrades, restart, endgame, and quit.

---

## 4. M10-03 — Responsive UI, scaling, safe areas

- Audit and fix every overlay/HUD at 1280×720, 1920×1080, 2560×1080, 19.5:9, 4:3, and 960×540.
- No clipped text, overlapping cards, or unreachable buttons; minimum readable font sizes; upgrade cards adapt (wrap/scale).
- Apply display safe-area insets on touch devices (notches); HUD stays clear of joystick and pause controls.
- Keep `canvas_items` + `expand`; gameplay world scale/world units and camera behavior unchanged.

**Acceptance:** screenshot matrix at each aspect ratio; keyboard and touch layouts both usable; no gameplay-space changes.

---

## 5. M10-04 — AudioManager, Music bus, music volume

- Add `Music` bus routed to Master in `default_bus_layout.tres`.
- `AudioManager` autoload (registered in `project.godot`):
  - `play_music(track_path, fade_seconds)`, `stop_music(fade_seconds)`, state-driven selection.
  - `MAIN_MENU` / `HIGH_SCORE` / `SETTINGS`-from-menu → `menu_theme.ogg`.
  - `PLAYING` / `PAUSED` / `DEATH_BEAT` / `GAME_OVER_*` → `gameplay_theme.ogg`; pause does not restart the track.
  - Endgame/back-to-menu switches back to menu theme with a short crossfade (≤0.6 s).
  - Loop both tracks seamlessly (Godot OGG loop import).
- Extend `user://save.json`:
  - `music_volume` default `0.8`, clamped 0–1.
  - Older saves without the key load the default (migration must not fail or rewrite records).
- Settings overlay gains a Music slider between Master and SFX (or Master/Music/SFX order), with % label and immediate application.
- Master affects all buses; Music and SFX sliders are independent.

**Acceptance:** menu/gameplay themes switch correctly; loop has no audible click; Music volume persists across restart; old save files load; Master mute/mix still works.

---

## 6. M10-05 — SFX expansion

Use only the existing pack (no new external SFX). Map and pitch-vary:

| Event | Sound |
|---|---|
| Player basic/rapid/spread fire | laser variants (rate-limited) |
| Player hit / death / shield up / shield break | shieldDown, shieldUp, lose |
| Enemy death (Chaser / Swarm / Shooter / Tank) | twoTone/zap with pitch variants |
| Shooter fire | laser2 |
| Boss telegraph / charge / radial / death | zap/twoTone pitched low + laser |
| Power-up pickup | twoTone |
| Level-up / upgrade chosen | twoTone + pitch |
| UI hover / click / back | short zap/twoTone, quiet |
| Game over / new high score | lose / twoTone |

- All SFX on the `SFX` bus; world sounds positional (`AudioStreamPlayer2D`), UI sounds non-positional.
- Voice cap and per-sound cooldown prevent stacking/clipping.
- No sound on hidden difficulty or any difficulty-revealing UI.

**Acceptance:** every listed event is audible; no clipping or machine-gun overlap; SFX slider controls all of it; muted SFX leaves Music intact.

---

## 7. M10-06 — Impact, explosion, and thruster particles

- One-shot particle scenes: muzzle flash, projectile impact spark, enemy death burst (faction-tinted, never green), boss death burst, power-up pickup, XP orb sparkle.
- Reuse/pool one-shot emitters and free them automatically; cap concurrent particles.
- Effects must not obscure boss telegraphs or projectiles.

**Acceptance:** correct effects on correct events; stable performance; enemies never green; telegraph readability preserved.

---

## 8. M10-07 — Screen shake and hit feedback

- Trauma-based camera shake: offset ≤8 px, rotation ≤0.5°, decay ~1.2/s.
- Triggers: player hit (medium), enemy death (light), meteor hit (light), boss charge/radial (medium), boss death (strong).
- Camera only — player collider, physics, and all CanvasLayer UI must not move.
- Persisted `reduced_motion` setting (default `false`): when on, shake amplitude and particle density are substantially reduced (accessibility), saved in `save.json` and exposed in Settings.

**Acceptance:** shake visible but not excessive; toggling Reduced Motion changes effects immediately and persists; collisions and aiming are unaffected.

---

## 9. M10-08 — Neon polish

- 2D glow/bloom on lasers, engines, explosions, pickups; layered parallax starfield; subtle vignette; engine trail.
- Readability first: player green, enemies distinct, projectiles and boss telegraphs legible.
- Stay within the performance budget agreed in M10-09; provide a quality fallback if glow is costly.

**Acceptance:** before/after captures at 1080p; no hidden-difficulty leakage; no FPS regression beyond the measured budget.

---

## 10. M10-09 — Performance measurement and targeted pooling

- Measure first: 90 s real-main runs (desktop 1080p + `--touch-demo`), recording FPS, frame-time spikes, node counts, and allocation hotspots.
- Pool only where measurements justify it (candidates: player/enemy projectiles, XP orbs, one-shot particle emitters). Document the threshold that triggered each pool.
- Fix measured per-frame hotspots (group queries, allocations, per-frame node creation) without behavior changes.

**Acceptance:** before/after table with numbers and method; 60 FPS target on the test machine; no gameplay regressions; no speculative rewrites.

---

## 11. M10-10 — Balance tuning (data-only)

- Gather 3–5 autoplay runs plus user runs; evaluate XP curve, enemy HP/speed, spawn cadence/caps, boss HP, power-up drop rates, ability scaling.
- Change values only in `.tres`; small, evidence-backed deltas; no mechanic redesign.
- Keep all M6/M9 rules (ability levels, conversion, +5% stacks, Combined 0.6).

**Acceptance:** before/after value table with rationale; full regressions; user playtest signs off on feel.

---

## 12. M10-11 — Cross-platform readiness

- No platform-specific APIs, Windows paths, registry access, or desktop-only assumptions in gameplay.
- Keyboard+mouse, touch, windowed/fullscreen, resizable window, and all listed aspect ratios work from the same build.
- Audio is OGG (web/mobile-compatible). Input actions remain remappable-friendly.
- Document the export matrix (Windows/Linux/macOS/Web/Android) and any prerequisites (export templates, Android SDK, web compatibility renderer). Do **not** ship store packages in M10; do not change the renderer globally just for web.

**Acceptance:** project runs on Windows desktop with keyboard/mouse and with touch emulation; code contains no platform-specific branch; export prerequisites documented in `docs/ARCHITECTURE.md`.

---

## 13. M10-12 — Tests, real-main runs, docs, cleanup, user playtest

- Add `Scenes/tests/TestM10.tscn` / `TestM10.gd` covering:
  1. Joystick vector injection and release-to-zero
  2. Touch pause path
  3. Music bus routing + `music_volume` persistence + old-save migration
  4. Music theme switching by lifecycle state
  5. SFX bus routing/voice cap (no stacking)
  6. Particle spawn caps and enemy color rule
  7. Screen shake camera-only isolation + Reduced Motion toggle
  8. Responsive anchor sanity where testable
- Full regressions: TestM1–TestM10 at 100%, minimum 3 consecutive runs for TestM10.
- Real `Main.tscn` runs: desktop lifecycle, touch session, upgrade screen, boss fight, game over, restart; capture verbatim exit lines.
- Docs: `GAME_DESIGN.md`, `ARCHITECTURE.md`, `TESTING.md`, `CHANGELOG.md`, `PROJECT_STATUS.md`, `PROCESS_STATUS.md`, `GAME_PROJECT_MASTER_CONTEXT.md`, `M10_PLAN.md` (if any deviation).
- Deleted-files manifest or "none".
- No M11 work.

---

## 14. Report requirements

- Changed-files list
- Music/AudioManager implementation and save-migration evidence
- Touch joystick/touch-pause evidence (input values, screenshots)
- Responsive matrix evidence
- VFX/shake/reduced-motion evidence
- Performance before/after table
- Balance before/after table (if changed)
- Test matrix with counts and repetitions
- Real-main evidence with verbatim exit lines
- Deleted-files manifest
- Confirmation that difficulty stays hidden and M1–M9 rules are unchanged

---

## 15. Definition of done

M10-01 through M10-12 and rework R1–R3 verified, full M1-M10 regressions green, real-main desktop + touch runs recorded, docs synchronized, and the user's playtest passes. Milestone 10 - and the planned milestone roadmap - then closes.

---

## 16. M10 Rework R1–R3 (user findings, 2026-11-20)

M10 implementation is complete but **not signed off**. These three changes are required before the final playtest. They are part of Milestone 10; no M11 is created.

### R1 — Pause guarantee during ability selection (verify + fix if broken)

**Requirement:** when the upgrade selection overlay opens, the gameplay world must be frozen; it resumes only after the last queued ability is chosen. The overlay is an opaque/translucent UI in front of a clearly stopped game.

- Enforce `get_tree().paused = true` when presentation starts and `false` only after the final queued choice resolves (existing `ProgressionManager` behavior).
- While selection is open: enemies, spawners, difficulty timer, player, projectiles, power-ups, XP orbs, and **world VFX** must not advance. Music and UI audio may continue; UI input must work.
- Death precedence still wins: if the player dies while the overlay is open, it dismisses, unpauses, and blocks post-mortem upgrades.
- `--autoplay` / scripted demos may auto-select, but a normal run must wait indefinitely.
- Acceptance: a run with 2 queued level-ups stays paused through both cards, unpauses only after the second choice, and no enemy/projectile position changes while the overlay is visible. Screenshot/video evidence or frame-state print.

**Current-code note:** `ProgressionManager._present_next_upgrade()` already sets `get_tree().paused = true` and `_resolve` keeps it paused for queued choices. If the user observed motion, the likely cause is autoloads set to `PROCESS_MODE_ALWAYS` (VFXManager/particles, AudioManager, TouchControls, HUD). Audio/HUD must keep running; **world VFX must honor the pause** so the background reads as frozen. Add regression coverage for both.

### R2 — Attack buff card

Add a new repeatable attack-damage upgrade to the normal pool.

| Item | Requirement |
|---|---|
| Track | `attack_power_level`, 0-based, max **5** stacks |
| Card | Title **"Weapon Overclock"**; description "+5% attack damage."; tag `LV x/5` (ability level only) |
| Effect | `attack_multiplier = 1.0 + 0.05 × attack_power_level` applied **after** all existing formulas (table damage × ability-stack 1.05^(lvl−1) × player-level 1.025^(player−1) × Combined 0.6) |
| Scope | All weapon damage: Basic Laser, Rapid Laser, Spread Shot, and both Combined components |
| Stacking | Additive per stack (5/10/15/20/25%), not compounding; separate from the R3 weapon-stack bonus |
| Pool | Offered whenever `attack_power_level < 5`; leaves the pool at 5/5 |
| Reset | 0 at run start, restart, and new run |
| Display | Card tag only; no player level on the overlay. Optional HUD `ATK +x%` is allowed but not required |
| Data | Max stacks and 5% step in data (`UpgradeData`/constants), not scattered magic numbers |

Acceptance: 5 picks reach `LV 5/5` (+25%); a 6th card is not offered; damage math matches at least levels 1, 3, and 5; works in Basic, Rapid, Spread, and Combined; reset restores 0.

### R3 — Click/tap focus targeting

Add player-directed target focus on top of the existing nearest-target logic.

**Selection**
- Left-click (desktop) or tap (touch) on an enemy selects it as the focus target.
- Pick radius is forgiving (~40 px around the enemy body); the closest valid enemy to the click wins.
- Clicks/taps over UI (HUD, pause, upgrade cards, menus, joystick area) are ignored.
- Clicking another enemy switches focus. Clicking empty world space clears focus back to automatic nearest-target.
- An out-of-range enemy may still be focused; weapons wait until it is in range.

**Behavior**
- While the focus target is alive: every active weapon mode fires at it (Basic, Rapid, Spread, and both Combined components), subject to that weapon's own range and meteor LOS. Focus never bypasses meteor blocking.
- If the focus target is temporarily blocked by a meteor or out of range, weapons **hold fire** and the reticle dims; they do not silently switch to another enemy.
- When the focus target dies, focus clears and attacks automatically switch to the nearest visible enemy (existing default).
- Focus persists across pause and upgrade selection. It clears on death, run restart, or new run.
- FACE-01 still returns the ship upward when there is no valid target; while focused and engaged, the ship faces the focus target.

**Visual**
- One reticle around the focus target (white/cyan brackets, no green), visible through the world but not through UI; dimmed when blocked/out of range; immediately gone on death.
- Reticle is display-only: no collider, no gameplay effect, no difficulty information.

**Architecture**
- `WeaponController` owns `focus_target` and exposes `set_focus_target(enemy)`, `clear_focus_target()`, `get_focus_target()`; weapons consult it before nearest-target selection.
- Input handling lives in one place (world/controller `_unhandled_input`), not duplicated per weapon. Touch taps must not conflict with the joystick (multi-touch aware).
- No static/global target state that can leak across runs.

Acceptance: click an enemy → all weapons converge on it; it dies → nearest is targeted automatically; click another enemy anytime → focus switches; click empty space → automatic targeting; UI/joystick taps never change focus; meteor-blocked focus holds fire; new run starts with no focus.

---

## 17. Rework tests and report additions

Update `TestM10` (or add `TestM11` under the M10 rework label) plus affected M5/M6 tests:

1. Upgrade presentation pauses the tree; two queued choices keep it paused; resume only after the last.
2. World VFX do not advance during selection (or are explicitly frozen); music/UI remain functional.
3. `Weapon Overclock` appears, stacks 1→5, reaches +25%, leaves the pool, resets to 0.
4. Damage formula matches R2 reference values in every weapon mode.
5. Click selects focus; all modes target it; reticle exists.
6. Focus death switches to nearest; click retargets; empty click clears; UI click ignored.
7. Focus + meteor LOS: blocked focus holds fire, does not switch.
8. Focus resets on death/new run; touch tap path works.
9. Full M1–M10 regressions remain 100%; real `Main.tscn` desktop + touch runs include a focused-target fight and an upgrade pause.

Report additions: changed files, R1 pause evidence, R2 card/values evidence, R3 targeting behavior evidence, test matrix with repetitions, real-main exit lines, deleted-files manifest or "none".
