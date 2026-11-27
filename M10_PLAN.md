# Milestone 10 Plan - Mobile + Polish

Project: Space Shooter (Godot 4.7.2)
Status: **COMPLETE 2026-11-27 - M10-01..M10-12 and Rework R1-R3 verified; user playtest passed**
Implementation owner: Antigravity
Report monitor: Codex (report-only)
Final acceptance: user visual/interactive playtest

This is the archived planning record for Milestone 10. The authoritative, still-current requirements live in `prompt.md`.

---

## 1. Goal

Finish the game as a shippable desktop build with touch/mobile-ready controls and a cohesive presentation layer, without changing any Milestone 0–9 rule.

Milestone 10 covers the items already reserved for it in the project docs:

- touch joystick + mobile pause
- responsive UI and screen scaling
- particles, hit effects, screen shake, neon polish
- music + expanded SFX
- object pooling where measurement justifies it
- balance tuning and optimization

---

## 2. Preserved invariants (must not change)

| Area | Rule |
|---|---|
| Combat | Automatic nearest-target firing, meteor LOS blocking, FACE-01 idle return upward |
| Progression | Player level vs ability level separation; abilities 1–7; Basic converted on first pick; Tab cycling; Combined at 7/7 |
| Difficulty | Hidden on every screen; 45s steps; boss every 5 steps |
| Lifecycle | `Main.tscn` single canonical scene; menu/pause/death/game-over/settings/high-score flows |
| Data | Balance values stay in `.tres` resources |
| Player color | Player ship green; enemies non-green |
| Difficulty display | Never shown, including new touch/VFX UI |

No new enemies, bosses, weapons, or progression mechanics.

---

## 3. Task breakdown

### Phase A — Platform & input

**M10-01 — Virtual joystick + input abstraction**
- New touch controls scene (left-bottom joystick: base ~140 px, knob ~60 px, deadzone 0.15, clamped radius).
- Multi-touch: movement finger tracked independently from UI taps; release → zero vector.
- Feeds the existing `Player.input_override` / `_use_input_override` path; **no duplicate movement logic**.
- Visible only when a touchscreen is available or when launched with a touch-demo flag.
- Acceptance: keyboard movement unchanged; joystick produces normalized input identical to WASD/arrows; releasing stops movement.

**M10-02 — Touch pause and touch-safe UI**
- On-screen pause button (≥48×48 px, top-right safe area) using the existing pause state.
- All interactive overlays (menu, pause, upgrade cards, game-over, settings, high score) use ≥44×44 px targets and work with touch (no hover dependency).
- ESC remains desktop pause; upgrade/death precedence unchanged.
- Acceptance: a touch-only session can start, move, pause, pick upgrades, restart, and quit.

**M10-03 — Responsive UI, scaling, safe areas**
- Audit and fix every overlay/HUD at 1280×720, 1920×1080, 2560×1080, 19.5:9, 4:3, and 960×540.
- Font minimums, card wrapping/scaling, no clipped text or unreachable buttons.
- Apply display safe-area insets on touch devices (notches); HUD stays clear of the joystick/pause cluster.
- Keep `canvas_items` + `expand`; gameplay world scale/world units unchanged.
- Acceptance: screenshot matrix per aspect ratio, no clipping; keyboard and touch layouts both usable.

### Phase B — Audio

**M10-04 — AudioManager, Music bus, music volume**
- `AudioManager` autoload: `play_music(track, fade)`, `stop_music`, menu vs gameplay track switching, pause behavior.
- Add `Music` bus routed to Master; extend `user://save.json` with `music_volume` (default 0.8) and migrate existing saves.
- Settings overlay gains a Music slider; Master/SFX behavior unchanged.
- **Asset dependency:** the repository contains no music files. A track must be supplied (see Decisions).
- Acceptance: music loops without clicks, volume persists, Master affects all buses, SFX unaffected by Music.

**M10-05 — SFX expansion**
- Map the existing pack to all game events: weapon fire variants, enemy death by type (pitch variants), player hit/death, shield up/down/break, power-up pickup, level-up, upgrade select, boss telegraph/charge/radial/death, UI hover/click, game over, new high score.
- Voice cap + per-sound cooldown to prevent stacking; world sounds positional, UI sounds non-positional; all on SFX bus.
- Acceptance: every listed event is audible, no clipping/spam, SFX slider controls all of it.

### Phase C — Visual effects

**M10-06 — Impact, explosion, and thruster particles**
- One-shot particle scenes: muzzle flash, projectile impact spark, enemy death burst (faction-colored, enemies never green), boss death, power-up pickup, XP orb sparkle.
- Reuse/pool one-shot emitters, cap concurrent particles, free automatically.
- Acceptance: effects fire on the correct events at stable 60 FPS; boss telegraph remains readable.

**M10-07 — Screen shake and hit feedback**
- Trauma-based camera shake (offset ≤8 px, rotation ≤0.5°, decay ~1.2/s), triggered by player hit, enemy death (light), boss charge/radial (medium), boss death (strong), meteor hit (light).
- Camera-only: player collider, collision shapes, and UI never move.
- Optional persisted "Reduced Motion" toggle if approved (see Decisions).
- Acceptance: shake is visible but not nauseating; toggle (if included) persists; no gameplay/collision impact.

**M10-08 — Neon polish**
- Environment glow/bloom on lasers, engines, and explosions; layered parallax starfield; subtle vignette; engine trail.
- Readability first: player green, enemies distinct, boss telegraph and projectiles remain legible.
- Acceptance: before/after capture at 1080p; no FPS regression beyond the agreed budget; hidden difficulty still hidden.

### Phase D — Performance & balance

**M10-09 — Performance measurement and targeted pooling**
- Measure first: 90s real-main runs (desktop 1080p + touch demo) recording FPS, frame-time spikes, node counts, allocations.
- Pool only where measurements justify it (candidates: player/enemy projectiles, XP orbs, one-shot particles); document thresholds.
- Fix any measured per-frame hotspot (group queries, allocations) without behavior change.
- Acceptance: before/after table; 60 FPS target on the test machine; no gameplay regressions.

**M10-10 — Balance tuning (data-only)**
- Gather 3–5 autoplay runs plus user runs; tune XP curve, enemy HP/speed, spawn cadence/caps, boss HP, drop rates, ability scaling **only** with evidence.
- All changes in `.tres`; no mechanic redesign.
- Acceptance: before/after value table with rationale; full regression suite; user playtest sign-off.

**M10-11 — Cross-platform readiness**
- No platform-specific APIs, Windows paths, registry access, or desktop-only assumptions in gameplay.
- Keyboard+mouse, touch, windowed/fullscreen, resizable window, and all listed aspect ratios work from the same build.
- Audio is OGG (web/mobile-compatible); input actions remain remappable-friendly.
- Document the export matrix (Windows/Linux/macOS/Web/Android) and prerequisites (export templates, Android SDK, web compatibility renderer). No store packages and no global renderer change for web.
- Acceptance: project runs on Windows desktop with keyboard/mouse and touch emulation; no platform-specific branches; export prerequisites documented.

### Phase E — Verification & closure

**M10-12 — Test suite, real-main runs, docs, cleanup**
- New `TestM10` covering: joystick input injection, touch pause, music volume persistence + save migration, SFX bus routing, VFX event spawning/caps, shake isolation, responsive anchor checks where testable.
- Full TestM1–M10 regressions; real `Main.tscn` runs: desktop lifecycle, touch session, boss fight, upgrade screens, game over.
- Documentation sync (`GAME_DESIGN`, `ARCHITECTURE`, `TESTING`, `CHANGELOG`, `PROJECT_STATUS`, `PROCESS_STATUS`, `GAME_PROJECT_MASTER_CONTEXT`).
- Deleted-files manifest; no M11 work (M10 is the final planned milestone).
- Acceptance: report with counts/repetitions, verbatim exit lines, and user playtest.

---

## 4. Order and dependencies

```text
M10-01 -> M10-02 -> M10-03
                 \-> M10-04/M10-05 (audio)
                 \-> M10-06 -> M10-07 -> M10-08 (visuals)
M10-03 + M10-08 -> M10-09 (performance)
M10-09 -> M10-10 (balance, needs stable performance)
M10-01..M10-10 -> M10-11 -> M10-12 (verification + user playtest)
```

Audio and VFX can proceed in parallel after the input/UI foundation.

---

## 5. Out of scope

- New enemies, bosses, weapons, abilities, or difficulty rules
- Progression/economy redesign (player-level vs ability-level stays)
- Online leaderboards, accounts, cloud saves, monetization
- Localization
- Gamepad support
- Store publishing, signing, and mobile store assets
- Music/SFX asset creation beyond the existing pack (music must be supplied)

---

## 6. Risks

| Risk | Mitigation |
|---|---|
| No music asset in repo | Track supplied by user, or ship with music disabled (decision required) |
| Android export toolchain absent (`export_templates/` empty, no `export_presets.cfg`) | Treat "mobile" as touch controls + responsive UI verified in window/touch emulation; add Android preset only if templates are installed |
| Particle glow hurts performance | Measurement gate in M10-09; caps and low-end fallback |
| Balance tuning changes feel | Data-driven, small deltas, user playtest gate |
| Screen shake accessibility | Reduced-motion toggle (if approved) |
| Touch and desktop layouts diverging | Single input path, shared UI scenes, aspect-ratio matrix |

---

## 7. Decisions (resolved 2026-11-19)

1. **Music — resolved: source CC0 tracks.**
   Sourced and added:
   - `assets/audio/music/menu_theme.ogg` — "Deep Space Array" by Tozan (CC0, OpenGameArt)
   - `assets/audio/music/gameplay_theme.ogg` — "Space Music: Out There" by kripken (CC0, OpenGameArt)
   - License/source manifest: `assets/audio/music/LICENSE.txt`
   No attribution is required under CC0; credits are recorded anyway.
2. **Mobile/platform target — resolved: touch + responsive, platform-agnostic.**
   Touch controls and responsive UI are verified via touch emulation and resized windows. The project must avoid platform-specific APIs and remain playable with keyboard/mouse, touch, windowed/fullscreen, and any aspect ratio. Export presets/APKs/store builds are not required (export templates are absent); export readiness is documented, not shipped.
3. **Reduced Motion — resolved: include it.**
   A persisted `reduced_motion` setting (default off) scales screen shake and particle density.
4. **Balance authority — resolved: evidence-based tuning allowed.**
   Data-only changes in `.tres`, small deltas, before/after table in the report, user playtest remains the acceptance gate.

---

## 7.1 Platform reach (added per user: "playable in any platform")

- Single code path for desktop and touch; no Windows-only APIs, registry, or file paths.
- Music/SFX in OGG Vorbis (supported on Windows/Linux/macOS/Android/iOS/Web).
- UI scales from 960×540 through 4K and unusual aspect ratios; safe-area handling for notches.
- Window mode/fullscreen handled by the existing settings; no hardcoded screen positions.
- Gameplay does not depend on mouse hover, right-click, keyboard-only shortcuts, or precise pixel targets.
- Export matrix documented (Windows/Linux/macOS/Web/Android) as "ready once templates/SDK installed"; no store packaging in M10.

---

## 8. Definition of done

- M10-01 through M10-12 verified with TestM10 + full M1–M10 regressions.
- Real `Main.tscn` desktop and touch runs pass.
- Audio, VFX, shake, and responsive layouts demonstrated with evidence.
- Performance before/after documented; pooling only where justified.
- Docs synchronized; no M11 scope.
- User playtest signs off; then Milestone 10 and the v1.x milestone plan are complete.

---

## 9. Post-review rework (2026-11-20)

The user review raised three findings, now authoritative in `prompt.md` §16:

- **R1 — Pause guarantee:** the ability-selection overlay must freeze gameplay and world VFX until the last queued choice; music/UI may continue. Existing `ProgressionManager` already pauses the tree; this rework verifies it and makes world VFX honor the pause.
- **R2 — Attack buff card:** "Weapon Overclock", +5% attack damage per stack, max 5, additive, applied after all existing formulas to every weapon mode, reset to 0 on a new run.
- **R3 — Focus targeting:** click/tap an enemy to focus all weapons; automatic nearest targeting returns when it dies; clicking another enemy retargets; empty click clears; meteor LOS still blocks; reticle is display-only.

M10 remains open until R1–R3 and the final user playtest pass.
