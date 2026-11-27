# Space Shooter - Agent Operational Guidelines

## Runtime Verification Target
For this Godot project, the default runtime verification target is the configured project main scene (`Scenes/main/Main.tscn`).

When testing completed gameplay or milestone integration:
1. Always launch the project through the repository's standard `Run Main Game` / Godot project command (e.g. `run_game.bat` or `<godot> --path .`).
2. Do not substitute temporary test scenes or isolated component test scenes for integration verification.
3. Dedicated test scenes (such as `Scenes/tests/TestM1.tscn` or `Scenes/tests/TestM2.tscn`) may be used for automated/pure logic/component testing, but final milestone runtime verification must include the real main scene.
4. For debugging or collision visualization, use `debug_game.bat` (`-d`) or `debug_game_collisions.bat` (`-d --debug-collisions`).
