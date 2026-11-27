---
name: run-game
description: Validates and runs the Space Shooter Godot project main scene, monitoring output for runtime errors.
---

# Run Game Workflow

Use this workflow to validate and launch the real main game scene.

## Steps

1. **Validate Project**:
   Run headless check to verify no syntax or resource loading errors:
   ```powershell
   cmd.exe /c run_game.bat --headless --check-only
   ```

2. **Launch Main Game**:
   - Normal execution: `cmd.exe /c run_game.bat`
   - Debug execution with logs: `cmd.exe /c debug_game.bat`
   - Debug with collisions: `cmd.exe /c debug_game_collisions.bat`
   - Compatibility renderer: `cmd.exe /c run_game_compatibility.bat`

3. **Monitor Console**:
   Inspect stdout and stderr for any Godot warnings (`push_warning`) or script errors (`push_error`).

4. **Termination**:
   Close the game window or terminate the background process when finished.
