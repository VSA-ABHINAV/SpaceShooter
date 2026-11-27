@echo off
:: ============================================================================
:: Space Shooter - Debug Main Game + Collisions
:: Launches the project's configured main scene with debugging and collision shapes visible
:: ============================================================================

call "%~dp0run_game.bat" -d --debug-collisions %*
