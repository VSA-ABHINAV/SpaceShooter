# DEVELOPMENT_PLAN.md

## Milestones Overview

| Milestone | Objective |
|-----------|-----------|
| **0** | Project Foundation – set up project, docs, minimal scene, basic managers. |
| **1** | Player Prototype – movement, collision, health, basic input. |
| **2** | Infinite World – chunk generation, loading/unloading. |
| **3** | Chaser enemy + Basic Laser weapon. |
| **4** | Enemy spawning + Score system. |
| **5** | XP gain and Upgrade selection UI. |
| **6** | Full V1 combat (multiple weapons, auto‑targeting). |
| **7** | Difficulty scaling + Power‑ups. |
| **8** | Boss implementation. |
| **9** | Complete run lifecycle (run‑end, stats, restart). |
| **10**| Mobile support & polish. |

## Detailed Milestone Descriptions

### Milestone 0 – Project Foundation
- **Goal**: Clean, runnable Godot project with required folder layout, docs, minimal startup scene, and stub managers.
- **Dependencies**: None.
- **Required Systems**: Docs, folder structure, `GameManager` Autoload, placeholder world scene, input map (WASD + arrows + pause).
- **Acceptance Criteria**:
  - Project opens in Godot Editor without errors.
  - Startup scene (`Main.tscn`) loads and shows a colored background.
  - `GameManager` prints a debug message on `_ready`.
  - All required documentation files exist.
  - `PROCESS_STATUS.md` tracks each task.

### Milestone 1 – Player Prototype
- **Goal**: Implement `Player` scene with movement, collision, health component, and invulnerability timer.
- **Dependencies**: Milestone 0.
- **Required Systems**: `Player` node, `InputController`, `HealthComponent`.
- **Acceptance Criteria**:
  - Player moves with WASD/arrow keys.
  - Collides with obstacles, takes damage, respects invulnerability.
  - Health UI updates (stub).

*(Further milestones omitted for brevity – see specification.)*
